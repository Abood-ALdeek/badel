import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// Online backend settings, read from keys.json (bundled with the app).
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

  static Future<AppConfig> load() async {
    try {
      final json = jsonDecode(await rootBundle.loadString('keys.json')) as Map<String, dynamic>;
      return current = AppConfig(
        supabaseUrl: (json['SUPABASE_URL'] as String? ?? '').trim(),
        supabaseAnonKey: (json['SUPABASE_ANON_KEY'] as String? ?? '').trim(),
      );
    } catch (_) {
      return const AppConfig();
    }
  }
}
