import 'dart:typed_data';
import 'dart:ui';

import 'package:badel/widgets/smart_photo.dart';
import 'package:flutter_test/flutter_test.dart';

Uint8List _pixels(int w, int h, bool Function(int x, int y) bright) {
  final p = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = (y * w + x) * 4;
      p.fillRange(i, i + 3, bright(x, y) ? 220 : 5);
      p[i + 3] = 255;
    }
  }
  return p;
}

void main() {
  test('bars above and below are left out', () {
    final r = findPhotoArea(_pixels(100, 200, (_, y) => y >= 50 && y < 150), 100, 200);
    expect(r.top, closeTo(0.25, 0.01));
    expect(r.bottom, closeTo(0.75, 0.01));
    expect((r.left, r.right), (0, 1));
  });
  test('bars on the sides are left out', () {
    final r = findPhotoArea(_pixels(200, 100, (x, _) => x >= 40 && x < 160), 200, 100);
    expect(r.left, closeTo(0.2, 0.01));
    expect(r.right, closeTo(0.8, 0.01));
  });
  test('normal, black and mostly dark photos stay whole', () {
    for (final f in [(int x, int y) => true, (int x, int y) => false, (int x, int y) => x < 10 && y < 10]) {
      expect(findPhotoArea(_pixels(100, 100, f), 100, 100), const Rect.fromLTWH(0, 0, 1, 1));
    }
  });
}
