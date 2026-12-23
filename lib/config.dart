import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

/// Online backend settings, read from keys.json (bundled with the app).
/// The server address can be overridden by server.json on GitHub.
/// Empty values = demo mode with sample data on the phone.
class AppConfig {
  const AppConfig({this.supabaseUrl = '', this.supabaseAnonKey = ''});

  final String supabaseUrl;
  final String supabaseAnonKey;

  bool get online => supabaseUrl.startsWith('https://') && supabaseAnonKey.isNotEmpty;

  /// The settings the app started with.
  static AppConfig current = const AppConfig();

  /// A page on the Badel web server, e.g. 'privacy.html'.
  static String pageUrl(String page) {
    final base = current.supabaseUrl;
    return '${base.endsWith('/') ? base.substring(0, base.length - 1) : base}/$page';
  }

  /// Photo links saved earlier may point to an older server address; always
  /// load them from the current one.
  static String photoUrl(String url) {
    const marker = '/storage/v1/object/public/';
    final i = url.indexOf(marker);
    final base = current.supabaseUrl;
    if (i < 0 || base.isEmpty) return url;
    return base.endsWith('/') ? '${base.substring(0, base.length - 1)}${url.substring(i)}' : '$base${url.substring(i)}';
  }

  /// Public file holding the current server address. The server's address can
  /// change; updating this file fixes every installed app without a new build.
  static const remoteConfigUrl = 'https://raw.githubusercontent.com/Abood-ALdeek/badel/main/server.json';
  static const _savedUrlKey = 'server_url';

  static Future<AppConfig> load() async {
    try {
      final json = jsonDecode(await rootBundle.loadString('keys.json')) as Map<String, dynamic>;
      final key = (json['SUPABASE_ANON_KEY'] as String? ?? '').trim();
      var url = (json['SUPABASE_URL'] as String? ?? '').trim();
      if (url.isNotEmpty && key.isNotEmpty) {
        // Newest address first, then the last one that worked, then the built-in one.
        final prefs = await SharedPreferences.getInstance();
        final remote = await _fetchServerUrl();
        if (remote != null) {
          await prefs.setString(_savedUrlKey, remote);
          url = remote;
        } else {
          url = prefs.getString(_savedUrlKey) ?? url;
        }
      }
      return current = AppConfig(supabaseUrl: url, supabaseAnonKey: key);
    } catch (_) {
      return const AppConfig();
    }
  }

  static Future<String?> _fetchServerUrl() async {
    // The web app is replaced on the server at any time, so its built-in
    // address is always current (and dart:io doesn't work in browsers).
    if (kIsWeb) return null;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
    try {
      final req = await client.getUrl(Uri.parse('$remoteConfigUrl?t=${DateTime.now().millisecondsSinceEpoch}'));
      final res = await req.close().timeout(const Duration(seconds: 5));
      if (res.statusCode != 200) return null;
      final body = await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 5));
      final url = ((jsonDecode(body) as Map<String, dynamic>)['SUPABASE_URL'] as String? ?? '').trim();
      return url.startsWith('https://') ? url : null;
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }
}
