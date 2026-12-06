// Showcase for GitHub / LinkedIn:
//   store/raw/N.png        clean phone screenshots (framed later by store_assets_test.dart)
//
//   flutter test tool/showcase_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:badel/data/demo_repository.dart';
import 'package:badel/data/geo.dart';
import 'package:badel/main.dart';
import 'package:badel/models/models.dart';
import 'package:badel/screens/chat_screen.dart';
import 'package:badel/screens/home_shell.dart';
import 'package:badel/settings.dart';
import 'package:badel/theme.dart';
import 'package:badel/widgets/app_icons.dart';
import 'package:badel/widgets/ui.dart';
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
const _size = Size(1080, 2160); // 360 x 720 at 3x
var _frame = 0;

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
  final ph = Directory('$pub/hosted/pub.dev').listSync().whereType<Directory>().lastWhere((d) => d.path.contains('phosphor_flutter-'));
  await _font('packages/phosphor_flutter/PhosphorFill', '${ph.path}/lib/fonts/Phosphor-Fill.ttf');
  await _font('packages/phosphor_flutter/PhosphorRegular', '${ph.path}/lib/fonts/Phosphor.ttf');
  if (File(r'C:\Windows\Fonts\seguiemj.ttf').existsSync()) await _font('EmojiFallback', r'C:\Windows\Fonts\seguiemj.ttf');
}

Future<void> _save(WidgetTester tester, String path) async {
  await tester.runAsync(() async {
    final boundary = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 3);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path)
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

/// Records [n] video frames, 1/30 s apart.
Future<void> _rec(WidgetTester tester, int n, {Future<void> Function(int i)? each}) async {
  for (var i = 0; i < n; i++) {
    if (each != null) await each(i);
    await tester.pump(const Duration(milliseconds: 33));
    await _save(tester, 'build/frames/${(_frame++).toString().padLeft(4, '0')}.png');
  }
}

/// Lets demo data load (real time) and animations finish (fake time).
Future<void> _settle(WidgetTester tester, [int rounds = 8]) async {
  for (var i = 0; i < rounds; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
    await tester.pump(const Duration(milliseconds: 250));
  }
}

Future<(AppSettings, _ShowcaseRepo)> _setup(WidgetTester tester) async {
  tester.view.physicalSize = _size;
  tester.view.devicePixelRatio = 3;
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({'seen_onboarding': true});
  final prefs = await SharedPreferences.getInstance();
  final settings = AppSettings(prefs, initialLanguage: 'ar', initialCountry: 'JO');
  await tester.runAsync(Geo.init);
  final repo = _ShowcaseRepo();
  await tester.runAsync(() => repo.signUp(name: 'عبود', email: 'me@badel.app', password: '123456', city: '250092'));
  final now = DateTime.now();
  const people = [
    Profile(id: 'u1', name: 'سارة أحمد', city: '250439'),
    Profile(id: 'u2', name: 'عمر خالد', city: '250092'),
    Profile(id: 'u3', name: 'لينا محمود', city: '248944'),
    Profile(id: 'u4', name: 'يوسف علي', city: '443122'),
  ];
  Item item(int i, String owner, String title, String cat, String cond, String city, String wants, String desc) => Item(
    id: 's$i', ownerId: owner, title: title, description: desc, category: cat, condition: cond, city: city,
    wants: wants, images: const [], createdAt: now.subtract(Duration(minutes: 7 + i * 41)), country: 'JO',
  );
  // ignore: invalid_use_of_visible_for_testing_member
  repo.debugSeed(people: people, items: [
    item(1, 'u1', 'آيفون 13 برو 256 جيجا', 'phones', 'like_new', '250439', 'سامسونج S23 أو لابتوب', 'البطارية 89%، مع الكرتونة والشاحن الأصلي.'),
    item(2, 'u2', 'بلايستيشن 5 مع يدّين', 'games', 'good', '250092', 'آيفون أو لابتوب', 'شغال 100% ومعه 3 ألعاب.'),
    item(3, 'u3', 'دراجة جبلية 26 إنش', 'bikes', 'good', '248944', 'سكوتر كهربائي', 'جنط ألمنيوم و21 سرعة.'),
    item(4, 'u4', 'كاميرا كانون EOS M50', 'cameras', 'like_new', '443122', 'آيباد', 'مع عدسة 15-45 وشنطة.'),
    item(5, 'u1', 'مجموعة روايات عربية', 'books', 'like_new', '250439', 'كتب إنجليزية', '12 رواية بحالة ممتازة.'),
    item(6, 'u2', 'كنباية 3 مقاعد رمادي', 'furniture', 'good', '250092', 'طاولة سفرة', 'قماش نظيف بدون أي عيوب.'),
    item(7, 'u3', 'جيتار كلاسيك ياماها', 'music', 'used', '248944', 'كيبورد موسيقي', 'مع غطاء وأوتار جديدة.'),
    item(8, 'u4', 'مكيف سبليت 1 طن', 'appliances', 'good', '443122', 'غسالة أوتوماتيك', 'موفّر للكهرباء، استعمال سنة.'),
  ]);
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

void main() {
  setUpAll(_loadFonts);

  testWidgets('screenshots', (tester) async {
    final (settings, repo) = await _setup(tester);
    await tester.pumpWidget(_app(settings, repo, const HomeShell()));
    await _settle(tester);
    await _save(tester, 'store/raw/1.png'); // home

    // Post screen.
    await tester.tap(find.byIcon(Icons.add_rounded).last);
    await _settle(tester);
    await _save(tester, 'store/raw/2.png');
    Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
    await _settle(tester);

    // Chat.
    final items = (await tester.runAsync(() => repo.items(const ItemFilter())))!;
    final c = (await tester.runAsync(() => repo.openConversation(items[1])))!;
    await tester.runAsync(() => repo.send(c.id, 'مرحبا! البلايستيشن لسا متوفر؟'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1800)));
    await tester.runAsync(() => repo.send(c.id, 'عندي آيفون 12 بحالة ممتازة، بناسبك؟'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1800)));
    final chats = (await tester.runAsync(repo.conversations))!;
    await tester.pumpWidget(_app(settings, repo, ChatScreen(conversation: chats.first)));
    await _settle(tester);
    await _save(tester, 'store/raw/3.png');

    // Home scrolled to the items grid.
    await tester.pumpWidget(_app(settings, repo, const HomeShell()));
    await _settle(tester);
    await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -560));
    await _settle(tester);
    await _save(tester, 'store/raw/4.png');

    // An item page.
    await tester.tap(find.byType(ItemCard).first);
    await _settle(tester, 10);
    await _save(tester, 'store/raw/5.png');
    await tester.drag(find.byType(CustomScrollView).last, const Offset(0, -620));
    await _settle(tester);
    await _save(tester, 'store/raw/7.png');
    Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
    await _settle(tester);

    // Profile.
    await tester.tap(find.byIcon(AppIcons.profile).last);
    await _settle(tester, 10);
    await _save(tester, 'store/raw/6.png');
  });
}
