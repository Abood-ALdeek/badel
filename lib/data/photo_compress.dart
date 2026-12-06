import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';

import '../models/models.dart';

/// Shrinks only heavy photos before upload. Normal photos are uploaded exactly
/// as they are; big camera shots (often 4-12 MB) become a few hundred KB.
///
/// A photo counts as heavy above [heavyBytes] (or if it's HEIC, which most
/// phones and browsers can't show). Heavy ones become JPEG, stay upright, and
/// step down in size and quality until they fit the target.
class PhotoCompress {
  PhotoCompress._();

  static const heavyBytes = 1536 * 1024; // 1.5 MB

  /// Item photos: heavy ones go down to about 1600 px / 500 KB.
  static Future<NewPhoto> item(Uint8List bytes, String ext) =>
      _shrink(bytes, ext, side: 1600, targetBytes: 500 * 1024, heavy: heavyBytes);

  /// Profile pictures are shown small, so anything over 500 KB is shrunk.
  static Future<NewPhoto> avatar(Uint8List bytes, String ext) =>
      _shrink(bytes, ext, side: 600, targetBytes: 150 * 1024, heavy: 500 * 1024);

  static Future<NewPhoto> _shrink(
    Uint8List bytes,
    String ext, {
    required int side,
    required int targetBytes,
    required int heavy,
  }) async {
    ext = ext.toLowerCase() == 'jpeg' ? 'jpg' : ext.toLowerCase();
    // Normal size: upload the original untouched.
    if (bytes.length <= heavy && ext != 'heic' && ext != 'heif') return NewPhoto(bytes, ext);
    Uint8List best = bytes;
    var size = side;
    for (final quality in const [80, 70, 60, 50]) {
      try {
        final out = await FlutterImageCompress.compressWithList(
          bytes,
          minWidth: size,
          minHeight: size,
          quality: quality,
          format: CompressFormat.jpeg,
          autoCorrectionAngle: true,
          keepExif: false,
        );
        if (out.isNotEmpty && out.length < best.length) best = out;
        if (best.length <= targetBytes) break;
      } catch (_) {
        break; // Unknown format: upload what we have.
      }
      size = (size * 0.85).round();
    }
    return NewPhoto(best, _isJpeg(best) ? 'jpg' : _guessExt(best, ext));
  }

  static bool _isJpeg(Uint8List b) => b.length > 2 && b[0] == 0xFF && b[1] == 0xD8;

  static String _guessExt(Uint8List b, String fallback) {
    if (b.length > 4 && b[0] == 0x89 && b[1] == 0x50) return 'png';
    if (b.length > 12 && b[8] == 0x57 && b[9] == 0x45) return 'webp';
    return fallback;
  }
}
