import 'dart:ui' show PlatformDispatcher, PointerDeviceKind;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';
import 'data/demo_repository.dart';
import 'data/geo.dart';
import 'data/repository.dart';
import 'data/supabase_repository.dart';
import 'screens/splash_screen.dart';
import 'settings.dart';
import 'theme.dart';
import 'widgets/wide_frame.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(darkBars);
  final (prefs, config, _) = await (SharedPreferences.getInstance(), AppConfig.load(), Geo.init()).wait;
  final deviceLang = PlatformDispatcher.instance.locale.languageCode;
  final settings = AppSettings(
    prefs,
    initialLanguage: AppSettings.savedLanguage(prefs) ?? (deviceLang == 'ar' ? 'ar' : 'en'),
    initialCountry: AppSettings.savedCountry(prefs) ?? _deviceCountry(),
  );
  await Geo.cities(settings.country);

  Repository repo;
  if (config.online) {
    await Supabase.initialize(url: config.supabaseUrl, publishableKey: config.supabaseAnonKey);
    repo = SupabaseRepository(Supabase.instance.client);
  } else {
    repo = DemoRepository(prefs: prefs, photoDir: await getApplicationDocumentsDirectory());
  }
  repo.country = settings.country;
  await repo.init();
  _linkCountry(settings, repo);
  runApp(BadelApp(settings: settings, repo: repo));
}

/// The phone's region (from its language settings, no location needed).
String _deviceCountry() {
  for (final l in PlatformDispatcher.instance.locales) {
    final cc = l.countryCode;
    if (cc != null && Geo.has(cc)) return cc.toUpperCase();
  }
  return 'JO';
}

/// Keeps the feed, the city names and the account on the chosen country.
void _linkCountry(AppSettings settings, Repository repo) {
  Future<void> apply() async {
    await Geo.cities(settings.country);
    repo.country = settings.country;
    final me = repo.me;
    if (me != null && me.country != settings.country) {
      try {
        await repo.updateProfile(country: settings.country);
      } catch (_) {}
    }
  }

  // Logging in moves the app to the account's country.
  String? lastUser = repo.me?.id;
  void onRepo() {
    final me = repo.me;
    if (me?.id == lastUser) return;
    lastUser = me?.id;
    if (me == null) return;
    if (me.country.isNotEmpty && Geo.has(me.country)) {
      settings.setCountry(me.country);
    } else {
      apply();
    }
  }

  settings.addListener(apply);
  repo.addListener(onRepo);
}

/// Settings and data shared by all screens.
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.settings, required this.repo, required super.child});

  final AppSettings settings;
  final Repository repo;

  static AppScope of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!;

  @override
  bool updateShouldNotify(AppScope old) => false;
}

extension AppScopeX on BuildContext {
  Repository get repo => AppScope.of(this).repo;
  AppSettings get settings => AppScope.of(this).settings;
}

class BadelApp extends StatelessWidget {
  const BadelApp({super.key, required this.settings, required this.repo});

  final AppSettings settings;
  final Repository repo;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      settings: settings,
      repo: repo,
      child: ListenableBuilder(
        listenable: settings,
        builder: (context, _) => MaterialApp(
          debugShowCheckedModeBanner: false,
          title: settings.arabic ? 'بدّل' : 'Badel',
          locale: settings.locale,
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: buildTheme(),
          scrollBehavior: const _AppScrollBehavior(),
          // Keep huge system font sizes from breaking buttons and cards.
          builder: (context, child) {
            final mq = MediaQuery.of(context);
            return MediaQuery(
              data: mq.copyWith(textScaler: mq.textScaler.clamp(maxScaleFactor: 1.15)),
              child: WideFrame(child: child!),
            );
          },
          home: const SplashScreen(),
        ),
      ),
    );
  }
}

/// Lets a mouse drag lists and photo pages, like a finger does.
class _AppScrollBehavior extends MaterialScrollBehavior {
  const _AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {...super.dragDevices, PointerDeviceKind.mouse};
}
