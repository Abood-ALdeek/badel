// Renders the main screens (demo data) to PNG files in build/shots/, so the
// design can be checked without a phone or emulator.
//
//   flutter test tool/screenshots_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:badel/data/demo_repository.dart';
import 'package:badel/main.dart';
import 'package:badel/models/models.dart';
import 'package:badel/screens/auth_screen.dart';
import 'package:badel/screens/chat_screen.dart';
import 'package:badel/screens/home_shell.dart';
import 'package:badel/screens/item_screen.dart';
import 'package:badel/screens/onboarding_screen.dart';
import 'package:badel/screens/post_item_screen.dart';
import 'package:badel/settings.dart';
import 'package:badel/theme.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:badel/data/geo.dart';
import 'package:badel/screens/verify_code_screen.dart';
import 'package:badel/screens/avatar_crop_screen.dart';
import 'package:badel/widgets/app_icons.dart';

Future<void> _loadFonts() async {
  final cairo = FontLoader('Cairo');
  for (final w in [400, 500, 600, 700, 800, 900]) {
    cairo.addFont(Future.value(ByteData.sublistView(File('assets/fonts/Cairo-$w.ttf').readAsBytesSync())));
  }
  await cairo.load();
  final sdk = Platform.environment['FLUTTER_ROOT'] ?? r'C:\Users\abood\flutter';
  final icons = FontLoader('MaterialIcons')
    ..addFont(Future.value(ByteData.sublistView(
        File('$sdk/bin/cache/artifacts/material_fonts/materialicons-regular.otf').readAsBytesSync())));
  await icons.load();
  // Phosphor icons (categories, bottom bar) from the pub cache.
  final pub = Platform.environment['PUB_CACHE'] ?? '${Platform.environment['LOCALAPPDATA']}/Pub/Cache';
  final ph = Directory('$pub/hosted/pub.dev').listSync().whereType<Directory>().lastWhere((d) => d.path.contains('phosphor_flutter-'));
  for (final (family, file) in [('PhosphorFill', 'Phosphor-Fill.ttf'), ('PhosphorRegular', 'Phosphor.ttf')]) {
    final loader = FontLoader('packages/phosphor_flutter/$family')
      ..addFont(Future.value(ByteData.sublistView(File('${ph.path}/lib/fonts/$file').readAsBytesSync())));
    await loader.load();
  }
}

final _key = GlobalKey();

Future<void> _shot(WidgetTester tester, String name) async {
  await tester.runAsync(() async {
    final boundary = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File('build/shots/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<(AppSettings, DemoRepository)> _setup(WidgetTester tester, {String lang = 'ar', bool signIn = true}) async {
  tester.view.physicalSize = const Size(720, 1560);
  tester.view.devicePixelRatio = 2;
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({'seen_onboarding': true});
  final prefs = await SharedPreferences.getInstance();
  final settings = AppSettings(prefs, initialLanguage: lang, initialCountry: 'JO');
  await tester.runAsync(() async {
    await Geo.init();
    await Geo.cities('JO');
  });
  final repo = DemoRepository();
  if (signIn) {
    await tester.runAsync(() => repo.signUp(name: 'عبود الديك', email: 'abood@badel.app', password: '123456', city: 'zarqa'));
    await tester.runAsync(() => repo.updateProfile(bio: 'بحب التكنولوجيا والكتب'));
    // A tall sample photo, to check it shows whole (not cropped).
    final photo = await tester.runAsync(_samplePhoto);
    await tester.runAsync(() => repo.saveItem(
          title: 'بلايستيشن 4 مع يدّتين', description: 'نظيف وشغال 100%', category: 'games', condition: 'good',
          city: 'zarqa', wants: 'لابتوب أو آيباد', keepImages: const [], newPhotos: [NewPhoto(photo!, 'png'), NewPhoto(photo, 'png')],
        ));
    await tester.runAsync(() => repo.saveItem(
          title: 'يد تحكم إكس بوكس', description: '', category: 'games', condition: 'like_new',
          city: 'zarqa', wants: 'ألعاب PS4', keepImages: const [], newPhotos: const [],
        ));
  }
  return (settings, repo);
}

Widget _app(AppSettings settings, DemoRepository repo, Widget home) => RepaintBoundary(
      key: _key,
      child: AppScope(
        settings: settings,
        repo: repo,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: settings.locale,
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: buildTheme(),
          home: home,
        ),
      ),
    );

/// Lets the demo data load and the entrance animations finish.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
    await tester.pump(const Duration(milliseconds: 250));
  }
}

void main() {
  setUpAll(_loadFonts);

  for (final lang in ['ar', 'en']) {
    testWidgets('home $lang', (tester) async {
      final (settings, repo) = await _setup(tester, lang: lang);
      await tester.pumpWidget(_app(settings, repo, const HomeShell()));
      await _settle(tester);
      await _shot(tester, '01_home_$lang');
      await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -520));
      await _settle(tester);
      await _shot(tester, '02_home_scrolled_$lang');
    });
  }

  testWidgets('onboarding', (tester) async {
    final (settings, repo) = await _setup(tester, signIn: false);
    await tester.pumpWidget(_app(settings, repo, const OnboardingScreen()));
    await _settle(tester);
    await _shot(tester, '00_onboarding');
  });

  testWidgets('auth', (tester) async {
    final (settings, repo) = await _setup(tester, signIn: false);
    await tester.pumpWidget(_app(settings, repo, const AuthScreen(startWithSignup: true)));
    await _settle(tester);
    await _shot(tester, '03_signup');
  });

  testWidgets('avatar crop', (tester) async {
    final (settings, repo) = await _setup(tester, signIn: false);
    final photo = await tester.runAsync(_samplePhoto);
    await tester.pumpWidget(_app(settings, repo, AvatarCropScreen(bytes: Uint8List.fromList(photo!))));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await _settle(tester);
    await _shot(tester, '09b_avatar_crop');
  });

  testWidgets('exit dialog', (tester) async {
    final (settings, repo) = await _setup(tester);
    await tester.pumpWidget(_app(settings, repo, const HomeShell()));
    await _settle(tester);
    // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
    await tester.binding.handlePopRoute();
    await _settle(tester);
    await _shot(tester, '10_exit');
  });

  testWidgets('verify code', (tester) async {
    final (settings, repo) = await _setup(tester, signIn: false);
    await tester.pumpWidget(_app(settings, repo, const VerifyCodeScreen(email: 'name@example.com')));
    await _settle(tester);
    await tester.enterText(find.byType(TextField), '482');
    await _settle(tester);
    await _shot(tester, '03b_verify');
  });

  testWidgets('item', (tester) async {
    final (settings, repo) = await _setup(tester);
    final item = (await tester.runAsync(() => repo.items(const ItemFilter())))!.last;
    await tester.pumpWidget(_app(settings, repo, ItemScreen(item: item)));
    await _settle(tester);
    await _shot(tester, '04_item');
    await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -500));
    await _settle(tester);
    await _shot(tester, '05_item_scrolled');
  });

  testWidgets('post', (tester) async {
    final (settings, repo) = await _setup(tester);
    await tester.pumpWidget(_app(settings, repo, const PostItemScreen()));
    await _settle(tester);
    await _shot(tester, '06_post');
  });

  testWidgets('chats and chat', (tester) async {
    final (settings, repo) = await _setup(tester);
    await tester.pumpWidget(_app(settings, repo, const HomeShell()));
    await _settle(tester);
    final other = Item(
      id: 'x1', ownerId: 'sara', title: 'مجموعة روايات عربية', description: '', category: 'books',
      condition: 'like_new', city: 'amman', wants: 'كتب إنجليزية', images: const [], createdAt: DateTime.now(),
    );
    final c = (await tester.runAsync(() => repo.openConversation(other)))!;
    await tester.runAsync(() => repo.send(c.id, 'مرحبا، الروايات لسا متوفرة؟'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1800)));
    await tester.runAsync(() => repo.send(c.id, 'عندي 5 كتب تطوير ذات بالإنجليزي، بتناسبك؟'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1800)));
    final chats = (await tester.runAsync(repo.conversations))!;
    await tester.tap(find.byIcon(AppIcons.chats).last);
    await _settle(tester);
    await _shot(tester, '07_chats');
    await tester.pumpWidget(_app(settings, repo, ChatScreen(conversation: chats.first)));
    await _settle(tester);
    await _shot(tester, '08_chat');
  });

  testWidgets('profile', (tester) async {
    final (settings, repo) = await _setup(tester);
    await tester.pumpWidget(_app(settings, repo, const HomeShell()));
    await _settle(tester);
    await tester.tap(find.byIcon(AppIcons.profile).last);
    await _settle(tester);
    await _shot(tester, '09_profile');
  });
}

/// 600x1000 portrait picture: purple top, pink bottom, white frame.
Future<List<int>> _samplePhoto() async {
  final rec = ui.PictureRecorder();
  final c = Canvas(rec);
  const size = Size(600, 1000);
  c.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFFFFFFF));
  c.drawRect(const Rect.fromLTWH(20, 20, 560, 480), Paint()..color = const Color(0xFF5B3DF5));
  c.drawRect(const Rect.fromLTWH(20, 500, 560, 480), Paint()..color = const Color(0xFFF0479B));
  final img = await rec.endRecording().toImage(600, 1000);
  final data = await img.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}
