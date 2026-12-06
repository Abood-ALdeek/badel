// Frames for the full Badel walkthrough video (GitHub / LinkedIn).
//
//   flutter test tool/video_test.dart      -> build/video/<section>/NNNN.png + stage images
//   python tool/make_video.py              -> store/badel-demo.mp4
//
// Every section records the real app (demo data, real animations) at 30 fps.
// The stage images (gradient background with a caption, phone bezel, intro and
// outro cards) are drawn here too, so the video uses the app's own fonts.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:badel/data/demo_repository.dart';
import 'package:badel/data/geo.dart';
import 'package:badel/data/repository.dart';
import 'package:badel/main.dart';
import 'package:badel/models/models.dart';
import 'package:badel/screens/auth_screen.dart';
import 'package:badel/screens/chat_screen.dart';
import 'package:badel/screens/home_shell.dart';
import 'package:badel/screens/onboarding_screen.dart';
import 'package:badel/screens/verify_code_screen.dart';
import 'package:badel/settings.dart';
import 'package:badel/theme.dart';
import 'package:badel/widgets/app_icons.dart';
import 'package:badel/widgets/app_logo.dart';
import 'package:badel/widgets/motion.dart';
import 'package:badel/widgets/ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _ShowcaseRepo extends DemoRepository {
  @override
  bool get isDemo => false;
}

final _key = GlobalKey();
const _appSize = Size(1080, 2160); // phone screen: 360 x 720 at 3x
String _section = '';
var _frame = 0;
final _captions = <Map<String, String>>[];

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

Future<void> _savePng(WidgetTester tester, String path, {double ratio = 3}) async {
  await tester.runAsync(() async {
    final boundary = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: ratio);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path)
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void _start(String name, String ar, String en) {
  _section = name;
  _frame = 0;
  final dir = Directory('build/video/$name');
  if (dir.existsSync()) dir.deleteSync(recursive: true);
  _captions.add({'name': name, 'ar': ar, 'en': en});
}

/// Records [n] frames 1/30 s apart. [each] runs before each frame; [real]
/// lets that much real time pass too (for demo delays like chat replies).
Future<void> _rec(WidgetTester tester, int n, {Future<void> Function(int i)? each, int real = 0}) async {
  for (var i = 0; i < n; i++) {
    if (each != null) await each(i);
    if (real > 0) await tester.runAsync(() => Future<void>.delayed(Duration(milliseconds: real)));
    await tester.pump(const Duration(milliseconds: 33));
    await _savePng(tester, 'build/video/$_section/${(_frame++).toString().padLeft(4, '0')}.png');
  }
}

Future<void> _settle(WidgetTester tester, [int rounds = 8]) async {
  for (var i = 0; i < rounds; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
    await tester.pump(const Duration(milliseconds: 250));
  }
}

/// Smooth scroll step: moves the list under [f] by [dy] (negative = down the page).
Future<void> _scroll(WidgetTester tester, Finder f, double dy) async {
  final pos = tester
      .state<ScrollableState>(find.descendant(of: f.first, matching: find.byType(Scrollable), matchRoot: true).first)
      .position;
  pos.jumpTo((pos.pixels - dy).clamp(pos.minScrollExtent, pos.maxScrollExtent));
}

Future<void> _real(WidgetTester tester, int ms) =>
    tester.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));

/// A product-style picture: soft gradient, glow, and a big icon.
Future<List<int>> _photo(IconData icon, Color a, Color b, {double turn = 0}) async {
  const w = 900.0, h = 1100.0;
  final rec = ui.PictureRecorder();
  final c = Canvas(rec);
  c.drawRect(
    const Rect.fromLTWH(0, 0, w, h),
    Paint()..shader = ui.Gradient.linear(Offset.zero, const Offset(w, h), [a, b]),
  );
  c.drawCircle(const Offset(w * 0.7, h * 0.25), 320, Paint()..color = Colors.white.withValues(alpha: 0.18));
  c.drawCircle(const Offset(w * 0.2, h * 0.85), 260, Paint()..color = Colors.white.withValues(alpha: 0.10));
  c.drawOval(Rect.fromCenter(center: const Offset(w / 2, h * 0.78), width: 520, height: 70),
      Paint()..color = Colors.black.withValues(alpha: 0.18)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 24));
  final tp = TextPainter(
    text: TextSpan(
      text: String.fromCharCode(icon.codePoint),
      style: TextStyle(fontFamily: 'packages/phosphor_flutter/PhosphorFill', fontSize: 520, color: Colors.white,
          shadows: [Shadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 40, offset: const Offset(0, 20))]),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  c.save();
  c.translate(w / 2, h * 0.47);
  c.rotate(turn);
  tp.paint(c, Offset(-tp.width / 2, -tp.height / 2));
  c.restore();
  final img = await rec.endRecording().toImage(w.toInt(), h.toInt());
  return (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
}

Future<(AppSettings, _ShowcaseRepo)> _setup(WidgetTester tester, {bool signIn = true, bool onboarding = false}) async {
  tester.view.physicalSize = _appSize;
  tester.view.devicePixelRatio = 3;
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({'seen_onboarding': !onboarding});
  final prefs = await SharedPreferences.getInstance();
  final settings = AppSettings(prefs, initialLanguage: 'ar', initialCountry: 'JO');
  await tester.runAsync(Geo.init);
  final repo = _ShowcaseRepo();
  if (signIn) {
    await tester.runAsync(() => repo.signUp(name: 'عبود', email: 'me@badel.app', password: '123456', city: '250092'));
  }
  final now = DateTime.now();
  const people = [
    Profile(id: 'u1', name: 'سارة أحمد', city: '250439'),
    Profile(id: 'u2', name: 'عمر خالد', city: '250092'),
    Profile(id: 'u3', name: 'لينا محمود', city: '248944'),
    Profile(id: 'u4', name: 'يوسف علي', city: '443122'),
  ];
  final phone = (await tester.runAsync(() async => [
        MemoryPhotos.put(await _photo(AppIcons.phones, const Color(0xFF4529D9), const Color(0xFFB44CF0))),
        MemoryPhotos.put(await _photo(AppIcons.phones, const Color(0xFF0EA5E9), const Color(0xFF6366F1), turn: -0.25)),
        MemoryPhotos.put(await _photo(AppIcons.phones, const Color(0xFFDB2777), const Color(0xFFF59E0B), turn: 0.2)),
      ]))!;
  final ps = (await tester.runAsync(() async => [
        MemoryPhotos.put(await _photo(AppIcons.games, const Color(0xFF1D4ED8), const Color(0xFF7C3AED))),
      ]))!;
  final bike = (await tester.runAsync(() async => [
        MemoryPhotos.put(await _photo(AppIcons.bikes, const Color(0xFF059669), const Color(0xFF84CC16))),
      ]))!;
  Item item(int i, String owner, String title, String cat, String cond, String city, String wants, String desc,
          [List<String> images = const []]) =>
      Item(
        id: 's$i', ownerId: owner, title: title, description: desc, category: cat, condition: cond, city: city,
        wants: wants, images: images, createdAt: now.subtract(Duration(minutes: 7 + i * 41)), country: 'JO',
      );
  // ignore: invalid_use_of_visible_for_testing_member
  repo.debugSeed(people: people, items: [
    item(1, 'u1', 'آيفون 13 برو 256 جيجا', 'phones', 'like_new', '250439', 'سامسونج S23 أو لابتوب',
        'البطارية 89%، مع الكرتونة والشاحن الأصلي. ولا خدش.', phone),
    item(2, 'u2', 'بلايستيشن 5 مع يدّين', 'games', 'good', '250092', 'آيفون أو لابتوب', 'شغال 100% ومعه 3 ألعاب.', ps),
    item(3, 'u3', 'دراجة جبلية 26 إنش', 'bikes', 'good', '248944', 'سكوتر كهربائي', 'جنط ألمنيوم و21 سرعة.', bike),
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

/// Types [text] into [field] one character per frame.
Future<void> _type(WidgetTester tester, Finder field, String text, {int perChar = 1}) async {
  final chars = text.characters.toList();
  await _rec(tester, chars.length * perChar, each: (i) async {
    if (i % perChar == 0) await tester.enterText(field, chars.take(i ~/ perChar + 1).join());
  });
}

// ---------------------------------------------------------------- stage art

const _stageW = 1080.0, _stageH = 1920.0;
const _screen = Rect.fromLTWH(160, 360, 760, 1520);

Future<void> _renderStage(WidgetTester tester, Widget child, String path) async {
  tester.view.physicalSize = const Size(_stageW, _stageH);
  tester.view.devicePixelRatio = 1;
  await tester.pumpWidget(
    RepaintBoundary(
      key: _key,
      child: Directionality(textDirection: TextDirection.rtl, child: SizedBox(width: _stageW, height: _stageH, child: child)),
    ),
  );
  await tester.pump();
  await _savePng(tester, path, ratio: 1);
}

const _title = TextStyle(fontFamily: 'Cairo', color: Colors.white, fontWeight: FontWeight.w900);
const _sub = TextStyle(fontFamily: 'Cairo', color: Color(0xDDFFFFFF), fontWeight: FontWeight.w600);

Widget _gradient({required Widget child}) => DecoratedBox(
  decoration: const BoxDecoration(gradient: AppColors.brandGradient),
  child: Stack(
    children: [
      Positioned(
        right: -120,
        top: -80,
        child: Container(width: 420, height: 420, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.06))),
      ),
      Positioned(
        left: -140,
        bottom: -120,
        child: Container(width: 520, height: 520, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.05))),
      ),
      Positioned.fill(child: child),
    ],
  ),
);

Widget _captionStage(String ar, String en, int step, int total) => _gradient(
  child: Column(
    children: [
      const SizedBox(height: 70),
      Text(ar, textAlign: TextAlign.center, style: _title.copyWith(fontSize: 64, height: 1.25)),
      const SizedBox(height: 4),
      Text(en, textAlign: TextAlign.center, textDirection: TextDirection.ltr, style: _sub.copyWith(fontSize: 36)),
      const SizedBox(height: 20),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < total; i++)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 5),
              width: i == step ? 44 : 12,
              height: 12,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: i == step ? 1 : 0.35),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
        ],
      ),
    ],
  ),
);

class _BezelPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final inner = RRect.fromRectAndRadius(_screen, const Radius.circular(58));
    final outer = RRect.fromRectAndRadius(_screen.inflate(16), const Radius.circular(74));
    canvas.drawRRect(outer.shift(const Offset(0, 24)),
        Paint()..color = Colors.black.withValues(alpha: 0.35)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 40));
    canvas.drawDRRect(outer, inner, Paint()..color = const Color(0xFF15102E));
    // Square corners of the screen picture hide under the bezel.
    final corners = Path()
      ..addRect(_screen)
      ..addRRect(inner)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(corners, Paint()..color = const Color(0xFF15102E));
  }

  @override
  bool shouldRepaint(_BezelPainter old) => false;
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('1 welcome', (tester) async {
    _start('01_welcome', 'بدّل بدل ما تشتري', 'Swap instead of buying');
    final (settings, repo) = await _setup(tester, signIn: false, onboarding: true);
    await tester.pumpWidget(_app(settings, repo, const OnboardingScreen()));
    await _rec(tester, 40);
    for (var p = 0; p < 2; p++) {
      await tester.tap(find.text('التالي'));
      await _rec(tester, 45);
    }
  });

  testWidgets('2 account', (tester) async {
    _start('02_account', 'حساب جديد بدقيقة', 'Sign up with a 6-digit email code');
    final (settings, repo) = await _setup(tester, signIn: false);
    await tester.pumpWidget(_app(settings, repo, const AuthScreen(startWithSignup: true)));
    await _rec(tester, 15);
    final fields = find.byType(TextFormField);
    await _type(tester, fields.at(0), 'سارة أحمد');
    await _type(tester, fields.at(1), 'sara@mail.com');
    await _rec(tester, 10);
    await tester.pumpWidget(_app(settings, repo, const VerifyCodeScreen(email: 'sara@mail.com')));
    await _rec(tester, 25);
    await _type(tester, find.byType(TextField), '48291', perChar: 5);
    await _rec(tester, 15);
  });

  testWidgets('3 categories', (tester) async {
    _start('03_categories', '33 قسم لكل شي ببيتك', '33 categories, from phones to cars');
    final (settings, repo) = await _setup(tester);
    await tester.pumpWidget(_app(settings, repo, const HomeShell()));
    await _settle(tester);
    await tester.pumpWidget(Container());
    await tester.pumpWidget(_app(settings, repo, const HomeShell()));
    await _real(tester, 500);
    await _rec(tester, 45);
    await tester.tap(find.textContaining('عرض الكل'));
    await _rec(tester, 45);
    await tester.tap(find.text('دراجات وسكوترات').last);
    await _real(tester, 450);
    await _rec(tester, 35);
  });

  testWidgets('4 country', (tester) async {
    _start('04_country', 'كل بلد إله سوق لحاله', 'Each country has its own marketplace');
    final (settings, repo) = await _setup(tester);
    await tester.pumpWidget(_app(settings, repo, const HomeShell()));
    await _settle(tester);
    await _rec(tester, 10);
    await tester.tap(find.text('الأردن').first);
    await _rec(tester, 25);
    final list = find.byType(ListView).last;
    await _rec(tester, 25, each: (i) async => _scroll(tester, list, -26));
    await _rec(tester, 15);
    Navigator.of(tester.element(list)).pop();
    await _rec(tester, 15);
    await tester.tap(find.byIcon(AppIcons.filters));
    await _rec(tester, 40);
    Navigator.of(tester.element(find.text('الفلاتر').last)).pop();
    await _rec(tester, 12);
  });

  testWidgets('5 item', (tester) async {
    _start('05_item', 'صور كاملة وتفاصيل واضحة', 'Full photos, zoom and clear details');
    final (settings, repo) = await _setup(tester);
    await tester.pumpWidget(_app(settings, repo, const HomeShell()));
    await _settle(tester);
    final feed = find.byType(CustomScrollView).first;
    await _rec(tester, 16, each: (i) async => _scroll(tester, feed, -20));
    await _rec(tester, 10);
    // Tap the photo of the first card (its top part, clear of the tab bar).
    final iphone = find.ancestor(of: find.text('آيفون 13 برو 256 جيجا'), matching: find.byType(ItemCard));
    await tester.tapAt(tester.getTopLeft(iphone.first) + const Offset(80, 70));
    await _real(tester, 300);
    await _rec(tester, 40);
    // Switch photos with the thumbnails.
    final page = find.byType(CustomScrollView).last;
    final thumbs = find.descendant(of: page, matching: find.byType(Pressable));
    await tester.tap(thumbs.at(1), warnIfMissed: false);
    await _rec(tester, 22);
    await tester.tap(thumbs.at(2), warnIfMissed: false);
    await _rec(tester, 22);
    // Full-screen viewer: double-tap to zoom, then swipe down to close.
    await tester.tapAt(const Offset(180, 220));
    await _real(tester, 200);
    await _rec(tester, 22);
    await tester.tapAt(const Offset(180, 330));
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tapAt(const Offset(180, 330));
    await _rec(tester, 30);
    await tester.tapAt(const Offset(180, 330));
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tapAt(const Offset(180, 330));
    await _rec(tester, 18);
    Navigator.of(tester.element(find.byType(PageView).last)).pop();
    await _rec(tester, 20);
    // Details further down.
    final page2 = find.byType(CustomScrollView).last;
    await _rec(tester, 24, each: (i) async => _scroll(tester, page2, -26));
    await _rec(tester, 25);
  });

  testWidgets('6 chat', (tester) async {
    _start('06_chat', 'احكي مع صاحب الغرض واتفقوا', 'Chat with the owner and agree on a swap');
    final (settings, repo) = await _setup(tester);
    final items = (await tester.runAsync(() => repo.items(const ItemFilter())))!;
    final c = (await tester.runAsync(() => repo.openConversation(items.first)))!;
    await tester.pumpWidget(_app(settings, repo, ChatScreen(conversation: c)));
    await _settle(tester, 4);
    await _rec(tester, 12);
    final box = find.byType(TextField).last;
    await _type(tester, box, 'مرحبا! الآيفون لسا متوفر؟');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await _rec(tester, 60, real: 40); // the owner answers
    await _type(tester, box, 'عندي سامسونج S22، بنفع؟');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await _rec(tester, 60, real: 40);
  });

  testWidgets('7 post', (tester) async {
    _start('07_post', 'انشر غرضك بثواني', 'Post an item in seconds');
    final (settings, repo) = await _setup(tester);
    await tester.pumpWidget(_app(settings, repo, const HomeShell()));
    await _settle(tester);
    await tester.tap(find.byIcon(Icons.add_rounded).last);
    await _real(tester, 300);
    await _rec(tester, 25);
    await _type(tester, find.byType(TextFormField).first, 'لابتوب ديل XPS 13');
    final form = find.byType(Scrollable).last;
    await _rec(tester, 22, each: (i) async => _scroll(tester, form, -30));
    final laptop = find.text('كمبيوتر ولابتوب');
    if (laptop.evaluate().isNotEmpty) await tester.tap(laptop.last, warnIfMissed: false);
    await _rec(tester, 30);
    await _rec(tester, 18, each: (i) async => _scroll(tester, form, -30));
    await _rec(tester, 20);
  });

  testWidgets('8 profile', (tester) async {
    _start('08_profile', 'حسابك وأمانك', 'Your profile, report and block');
    final (settings, repo) = await _setup(tester);
    await tester.pumpWidget(_app(settings, repo, const HomeShell()));
    await _settle(tester);
    await tester.tap(find.byIcon(AppIcons.saved).last);
    await _rec(tester, 25);
    await tester.tap(find.byIcon(AppIcons.profile).last);
    await _real(tester, 300);
    await _rec(tester, 45);
    final page = find.byType(CustomScrollView).last;
    await _rec(tester, 22, each: (i) async => _scroll(tester, page, -34));
    await _rec(tester, 25);
  });

  testWidgets('stage art', (tester) async {
    for (var i = 0; i < _captions.length; i++) {
      final c = _captions[i];
      await _renderStage(tester, _captionStage(c['ar']!, c['en']!, i, _captions.length), 'build/video/${c['name']}.bg.png');
    }
    await _renderStage(tester, CustomPaint(painter: _BezelPainter()), 'build/video/bezel.png');
    await _renderStage(
      tester,
      _gradient(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox.square(dimension: 300, child: AppLogo(size: 300)),
            const SizedBox(height: 50),
            Text('بدّل · Badel', style: _title.copyWith(fontSize: 96)),
            Text('بدّل اللي عندك باللي بتحتاجه', style: _title.copyWith(fontSize: 52, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text('Swap what you have for what you need', textDirection: TextDirection.ltr, style: _sub.copyWith(fontSize: 40)),
          ],
        ),
      ),
      'build/video/intro.png',
    );
    await _renderStage(
      tester,
      _gradient(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox.square(dimension: 200, child: AppLogo(size: 200)),
            const SizedBox(height: 40),
            Text('Badel · بدّل', style: _title.copyWith(fontSize: 80)),
            const SizedBox(height: 26),
            for (final line in const [
              'Flutter · Dart',
              'Supabase (self-hosted on Docker)',
              'PostgreSQL · Row Level Security · Realtime',
              'Arabic & English · 246 countries',
            ])
              Text(line, textDirection: TextDirection.ltr, style: _sub.copyWith(fontSize: 40, height: 1.6)),
            const SizedBox(height: 40),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 16),
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(40)),
              child: Text('github.com/Abood-ALdeek/badel', textDirection: TextDirection.ltr, style: _title.copyWith(fontSize: 40)),
            ),
          ],
        ),
      ),
      'build/video/outro.png',
    );
    File('build/video/sections.json').writeAsStringSync(jsonEncode(_captions));
  });
}
