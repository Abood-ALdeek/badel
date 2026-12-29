// Screenshots of every screen at computer, tablet and phone sizes; fails if
// anything overflows. Saved to build/wide/.
//
//   flutter test tool/wide_screens_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:badel/data/demo_repository.dart';
import 'package:badel/data/geo.dart';
import 'package:badel/data/repository.dart';
import 'package:badel/main.dart';
import 'package:badel/models/models.dart';
import 'package:badel/screens/chat_screen.dart';
import 'package:badel/screens/auth_screen.dart';
import 'package:badel/screens/edit_profile_screen.dart';
import 'package:badel/screens/home_shell.dart';
import 'package:badel/screens/item_screen.dart';
import 'package:badel/screens/onboarding_screen.dart';
import 'package:badel/screens/post_item_screen.dart';
import 'package:badel/screens/user_screen.dart';
import 'package:badel/screens/new_password_screen.dart';
import 'package:badel/screens/verify_code_screen.dart';
import 'package:badel/settings.dart';
import 'package:badel/theme.dart';
import 'package:badel/widgets/app_icons.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Same app, without the "demo mode" banner.
class _ShowcaseRepo extends DemoRepository {
  @override
  bool get isDemo => false;
}

final _key = GlobalKey();
var _lang = 'ar';
var _size = const Size(1440, 900);

Future<void> _font(String family, String path) async {
  final f = FontLoader(family)..addFont(Future.value(ByteData.sublistView(File(path).readAsBytesSync())));
  await f.load();
}

Future<void> _loadFonts() async {
  final cairo = FontLoader('Cairo');
  for (final w in [400, 500, 600, 700, 800, 900]) {
    cairo.addFont(Future.value(ByteData.sublistView(File('assets/fonts/Cairo-$w.ttf').readAsBytesSync())));
  }
  await cairo.load();
  final sdk = Platform.environment['FLUTTER_ROOT'] ?? r'C:\Users\abood\flutter';
  await _font('MaterialIcons', '$sdk/bin/cache/artifacts/material_fonts/materialicons-regular.otf');
  final pub = Platform.environment['PUB_CACHE'] ?? '${Platform.environment['LOCALAPPDATA']}/Pub/Cache';
  final ph = Directory('$pub/hosted/pub.dev')
      .listSync()
      .whereType<Directory>()
      .lastWhere((d) => d.path.contains('phosphor_flutter-'));
  await _font('packages/phosphor_flutter/PhosphorFill', '${ph.path}/lib/fonts/Phosphor-Fill.ttf');
  await _font('packages/phosphor_flutter/PhosphorRegular', '${ph.path}/lib/fonts/Phosphor.ttf');
  if (File(r'C:\Windows\Fonts\seguiemj.ttf').existsSync())
    await _font('EmojiFallback', r'C:\Windows\Fonts\seguiemj.ttf');
}

Future<void> _save(WidgetTester tester, String path) async {
  await tester.runAsync(() async {
    final boundary = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path)
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

/// Lets demo data load (real time) and animations finish (fake time).
Future<void> _settle(WidgetTester tester, [int rounds = 8]) async {
  for (var i = 0; i < rounds; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
    await tester.pump(const Duration(milliseconds: 250));
  }
}

Future<(AppSettings, _ShowcaseRepo)> _setup(WidgetTester tester, {bool seed = true}) async {
  tester.view.physicalSize = _size;
  tester.view.devicePixelRatio = 1;
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({'seen_onboarding': true});
  final prefs = await SharedPreferences.getInstance();
  final settings = AppSettings(prefs, initialLanguage: _lang, initialCountry: 'JO');
  await tester.runAsync(Geo.init);
  final repo = _ShowcaseRepo();
  await tester.runAsync(() => repo.signUp(name: 'عبود', email: 'me@badel.app', password: '123456', city: '250092'));
  if (!seed) return (settings, repo);
  final now = DateTime.now();
  const people = [
    Profile(id: 'u1', name: 'سارة أحمد', city: '250439'),
    Profile(id: 'u2', name: 'عمر خالد', city: '250092'),
    Profile(id: 'u3', name: 'لينا محمود', city: '248944'),
    Profile(id: 'u4', name: 'يوسف علي', city: '443122'),
  ];
  final pictures = (await tester.runAsync(
    () async => {
      1: [
        await _picture(800, 800, const Color(0xFFF1F1F4), bars: 320),
        await _picture(900, 1200, const Color(0xFFFFE3D8)),
        await _picture(1200, 700, const Color(0xFFD9F2EA)),
      ],
      2: [await _picture(900, 1200, const Color(0xFFFFE3D8))],
      3: [await _picture(1600, 700, const Color(0xFFD9F2EA))],
    },
  ))!;
  Item item(int i, String owner, String title, String cat, String cond, String city, String wants, String desc) => Item(
    id: 's$i',
    ownerId: owner,
    title: title,
    description: desc,
    category: cat,
    condition: cond,
    city: city,
    wants: wants,
    images: pictures[i] ?? const [],
    createdAt: now.subtract(Duration(minutes: 7 + i * 41)),
    country: 'JO',
  );
  // ignore: invalid_use_of_visible_for_testing_member
  repo.debugSeed(
    people: people,
    items: [
      item(
        1,
        'u1',
        'آيفون 13 برو 256 جيجا',
        'phones',
        'like_new',
        '250439',
        'سامسونج S23 أو لابتوب',
        'البطارية 89%، مع الكرتونة والشاحن الأصلي.',
      ),
      item(2, 'u2', 'بلايستيشن 5 مع يدّين', 'games', 'good', '250092', 'آيفون أو لابتوب', 'شغال 100% ومعه 3 ألعاب.'),
      item(3, 'u3', 'دراجة جبلية 26 إنش', 'bikes', 'good', '248944', 'سكوتر كهربائي', 'جنط ألمنيوم و21 سرعة.'),
      item(4, 'u4', 'كاميرا كانون EOS M50', 'cameras', 'like_new', '443122', 'آيباد', 'مع عدسة 15-45 وشنطة.'),
      item(5, 'u1', 'مجموعة روايات عربية', 'books', 'like_new', '250439', 'كتب إنجليزية', '12 رواية بحالة ممتازة.'),
      item(6, 'u2', 'كنباية 3 مقاعد رمادي', 'furniture', 'good', '250092', 'طاولة سفرة', 'قماش نظيف بدون أي عيوب.'),
      item(7, 'u3', 'جيتار كلاسيك ياماها', 'music', 'used', '248944', 'كيبورد موسيقي', 'مع غطاء وأوتار جديدة.'),
      item(
        8,
        'u4',
        'مكيف سبليت 1 طن',
        'appliances',
        'good',
        '443122',
        'غسالة أوتوماتيك',
        'موفّر للكهرباء، استعمال سنة.',
      ),
    ],
  );
  return (settings, repo);
}

/// A made-up product photo of the given shape, with black bars if asked.
Future<String> _picture(double w, double h, Color back, {double bars = 0}) async {
  final r = ui.PictureRecorder();
  final canvas = Canvas(r);
  final all = Size(w, h + bars * 2);
  canvas.drawRect(Offset.zero & all, Paint()..color = Colors.black);
  canvas.drawRect(Rect.fromLTWH(0, bars, w, h), Paint()..color = back);
  final thing = Rect.fromCenter(center: Offset(w / 2, bars + h / 2), width: w * 0.8, height: h * 0.7);
  canvas.drawRRect(RRect.fromRectAndRadius(thing, const Radius.circular(60)), Paint()..color = const Color(0xFF6D5BD0));
  canvas.drawCircle(thing.center, thing.shortestSide / 4, Paint()..color = Colors.white);
  final image = await r.endRecording().toImage(all.width.round(), all.height.round());
  return MemoryPhotos.put((await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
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

void main() {
  setUpAll(_loadFonts);

  for (final (name, size, lang) in [
    ('desk', const Size(1440, 900), 'ar'),
    ('small', const Size(960, 640), 'en'),
    ('tab', const Size(800, 1024), 'ar'),
    ('phone', const Size(360, 720), 'ar'),
  ]) {
    testWidgets(name, (tester) async {
      _size = size;
      _lang = lang;
      final (settings, repo) = await _setup(tester);
      final items = (await tester.runAsync(() => repo.items(const ItemFilter())))!;
      final chat = (await tester.runAsync(() => repo.openConversation(items[1])))!;
      await tester.runAsync(() => repo.send(chat.id, 'مرحبا! البلايستيشن لسا متوفر؟'));
      await tester.runAsync(() => repo.toggleFavorite(items[0]));
      final conversation = (await tester.runAsync(repo.conversations))!.first;
      Future<void> shot(String screen, Widget home) async {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(_app(settings, repo, home));
        await _settle(tester);
        await _save(tester, 'build/wide/$name-$screen.png');
      }

      await shot('home', const HomeShell());
      expect(find.text('!'), findsNothing);
      await tester.tap(find.text(lang == 'ar' ? 'نسائي' : 'Women').first);
      await _settle(tester);
      expect(find.text('!'), findsOneWidget);
      await _save(tester, 'build/wide/$name-filtered.png');
      for (final (icon, screen) in [
        (AppIcons.saved, 'saved'),
        (AppIcons.chats, 'chats'),
        (AppIcons.profile, 'profile'),
      ]) {
        await tester.tap(find.byIcon(icon).last);
        await _settle(tester);
        await _save(tester, 'build/wide/$name-$screen.png');
      }
      if (size.width >= 900) {
        await tester.tap(find.byIcon(AppIcons.chats).last);
        await _settle(tester);
        await tester.tap(find.text('عمر خالد').first);
        await _settle(tester);
        await _save(tester, 'build/wide/$name-chats2.png');
      }
      {
        final (_, empty) = await _setup(tester, seed: false);
        for (final (icon, screen) in [
          (AppIcons.homeOn, 'home0'),
          (AppIcons.saved, 'saved0'),
          (AppIcons.chats, 'chats0'),
        ]) {
          await tester.pumpWidget(const SizedBox());
          await tester.pumpWidget(_app(settings, empty, const HomeShell()));
          await _settle(tester);
          if (screen != 'home0') await tester.tap(find.byIcon(icon).last);
          await _settle(tester);
          if (screen == 'home0') await tester.drag(find.byType(CustomScrollView).last, const Offset(0, -420));
          await _settle(tester);
          await _save(tester, 'build/wide/$name-$screen.png');
        }
      }
      await shot('item', ItemScreen(item: items[0]));
      await shot('item2', ItemScreen(item: items[1]));
      await shot('item3', ItemScreen(item: items[2]));
      await tester.tapAt(Offset(size.width * 0.3, 200));
      await _settle(tester);
      await _save(tester, 'build/wide/$name-viewer.png');
      await shot('user', const UserScreen(userId: 'u1'));
      await shot('post', const PostItemScreen());
      await shot('chat', ChatScreen(conversation: conversation));
      await shot('auth', const AuthScreen());
      await shot('code', const VerifyCodeScreen(email: 'name@example.com', reset: true));
      await shot('newpass', const NewPasswordScreen());
      await shot('edit', const EditProfileScreen());
      await tester.runAsync(
        () => repo.saveItem(
          title: 'بلايستيشن 4',
          description: 'مع يدّين',
          category: 'games',
          condition: 'good',
          city: '250092',
          wants: 'آيباد',
          keepImages: const [],
          newPhotos: const [],
        ),
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_app(settings, repo, const HomeShell()));
      await _settle(tester);
      await tester.tap(find.byIcon(AppIcons.profile).last);
      await _settle(tester);
      await _save(tester, 'build/wide/$name-profile2.png');
      await shot('intro', const OnboardingScreen());
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });
  }
}
