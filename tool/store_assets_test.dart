// Renders Google Play store images into store/:
//   icon-512.png            app icon, 512 x 512
//   feature-graphic.png     banner, 1024 x 500
//   shot-N.png              each phone screenshot from store/raw/ framed on a
//                           1080 x 1920 brand background with a caption
//
//   flutter test tool/store_assets_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:badel/theme.dart';
import 'package:badel/widgets/app_logo.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final _key = GlobalKey();

Future<void> _fonts() async {
  final cairo = FontLoader('Cairo');
  for (final w in [400, 600, 700, 800, 900]) {
    cairo.addFont(Future.value(ByteData.sublistView(File('assets/fonts/Cairo-$w.ttf').readAsBytesSync())));
  }
  await cairo.load();
}

Future<void> _capture(WidgetTester tester, Size size, Widget child, String path) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.rtl,
      child: RepaintBoundary(
        key: _key,
        child: SizedBox.fromSize(size: size, child: child),
      ),
    ),
  );
  await tester.pump();
  await tester.runAsync(() async {
    // Give decoded images a moment.
    await Future<void>.delayed(const Duration(milliseconds: 400));
  });
  await tester.pump();
  await tester.runAsync(() async {
    final boundary = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path)
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

const _captions = [
  ('بدّل اللي عندك باللي بتحتاجه', 'Swap what you have for what you need'),
  ('انشر غرضك بثواني', 'Post in seconds'),
  ('احكي مع صاحب الغرض واتفقوا', 'Chat and agree on the swap'),
  ('كل بلد إله سوق لحاله', 'A marketplace for your country'),
  ('صور كاملة وتفاصيل واضحة', 'Full photos, clear details'),
  ('حسابك وأغراضك بمكان واحد', 'Your profile and items in one place'),
  ('آمن: إبلاغ وحظر', 'Safe: report and block'),
];

void main() {
  setUpAll(_fonts);

  testWidgets('icon 512', (tester) async {
    await _capture(
      tester,
      const Size(512, 512),
      CustomPaint(painter: const LogoPainter(background: LogoBackground.square)),
      'store/icon-512.png',
    );
  });

  testWidgets('feature graphic', (tester) async {
    await _capture(
      tester,
      const Size(1024, 500),
      DecoratedBox(
        decoration: const BoxDecoration(gradient: AppColors.brandGradient),
        child: Stack(
          children: [
            Positioned(
              left: -60,
              bottom: -90,
              child: Opacity(
                opacity: 0.12,
                child: SizedBox.square(
                  dimension: 360,
                  child: CustomPaint(painter: const LogoPainter(background: LogoBackground.none)),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 70),
              child: Row(
                children: [
                  const SizedBox.square(dimension: 200, child: AppLogo(size: 200)),
                  const SizedBox(width: 44),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'بدّل · Badel',
                          style: TextStyle(fontFamily: 'Cairo', color: Colors.white, fontSize: 64, fontWeight: FontWeight.w900, height: 1.2),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'بدّل اللي عندك باللي بتحتاجه',
                          style: TextStyle(fontFamily: 'Cairo', color: Colors.white, fontSize: 32, fontWeight: FontWeight.w700),
                        ),
                        Text(
                          'Swap what you have for what you need',
                          textDirection: TextDirection.ltr,
                          style: TextStyle(fontFamily: 'Cairo', color: Color(0xDDFFFFFF), fontSize: 24, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      'store/feature-graphic.png',
    );
  });

  testWidgets('framed screenshots', (tester) async {
    final raw = Directory('store/raw');
    if (!raw.existsSync()) return;
    final files = raw.listSync().whereType<File>().where((f) => RegExp(r'\.(png|jpe?g)$', caseSensitive: false).hasMatch(f.path)).toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    for (var i = 0; i < files.length && i < 8; i++) {
      final (ar, en) = _captions[i % _captions.length];
      final bytes = files[i].readAsBytesSync();
      await _capture(
        tester,
        const Size(1080, 1920),
        DecoratedBox(
          decoration: const BoxDecoration(gradient: AppColors.brandGradient),
          child: Column(
            children: [
              const SizedBox(height: 90),
              Text(ar, textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Cairo', color: Colors.white, fontSize: 64, fontWeight: FontWeight.w900, height: 1.3)),
              Text(en, textAlign: TextAlign.center, textDirection: TextDirection.ltr, style: const TextStyle(fontFamily: 'Cairo', color: Color(0xDDFFFFFF), fontSize: 38, fontWeight: FontWeight.w600)),
              const SizedBox(height: 60),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 120),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF15102E),
                      borderRadius: BorderRadius.circular(64),
                      boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 60, offset: Offset(0, 30))],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(52),
                      child: Image.memory(bytes, fit: BoxFit.cover, alignment: Alignment.topCenter),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 0),
            ],
          ),
        ),
        'store/shot-${i + 1}.png',
      );
    }
  });

  testWidgets('readme cover', (tester) async {
    final shots = [for (final n in [4, 1, 3]) File('store/shot-$n.png')];
    if (shots.any((f) => !f.existsSync())) return;
    await _capture(
      tester,
      const Size(1800, 1100),
      DecoratedBox(
        decoration: const BoxDecoration(color: Color(0xFFF6F4FC)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < 3; i++)
              Padding(
                padding: EdgeInsets.only(top: i == 1 ? 0 : 90, left: 18, right: 18),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(40),
                  child: Image.memory(shots[i].readAsBytesSync(), width: i == 1 ? 560 : 500),
                ),
              ),
          ],
        ),
      ),
      'store/cover.png',
    );
  });
}
