// Renders the in-code logo (lib/widgets/app_logo.dart) to PNG files used by
// flutter_launcher_icons and flutter_native_splash.
//
//   flutter test tool/render_icons_test.dart
//   dart run flutter_launcher_icons
//   dart run flutter_native_splash:create
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:badel/widgets/app_logo.dart';

Future<void> _render(String path, int size, LogoPainter painter) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  painter.paint(canvas, ui.Size.square(size.toDouble()));
  final image = await recorder.endRecording().toImage(size, size);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes!.buffer.asUint8List());
}

void main() {
  test('render logo PNGs', () async {
    // Full icon (iOS and older Android): square background, no transparency.
    await _render('assets/icon/icon.png', 1024, const LogoPainter(background: LogoBackground.square));
    // Android adaptive icon foreground: arrows only, inside the safe zone.
    await _render('assets/icon/icon_foreground.png', 1024,
        const LogoPainter(background: LogoBackground.none, scale: 0.62));
    // Splash image: arrows on transparent background.
    await _render('assets/icon/splash.png', 768, const LogoPainter(background: LogoBackground.none, scale: 0.8));
    // Rounded version for the Android 12+ splash icon.
    await _render('assets/icon/splash_android12.png', 1152,
        const LogoPainter(background: LogoBackground.none, scale: 0.55));
  });
}
