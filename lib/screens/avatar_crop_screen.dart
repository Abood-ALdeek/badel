import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../theme.dart';
import '../widgets/ui.dart';

/// Lets the person fit their profile picture in the circle: the whole photo
/// shows first (nothing cut off), and they can pinch to zoom and drag to
/// choose the part they want. Pops with a square JPEG.
class AvatarCropScreen extends StatefulWidget {
  const AvatarCropScreen({super.key, required this.bytes});

  final Uint8List bytes;

  /// Size of the saved picture in pixels.
  static const outputSize = 640.0;

  @override
  State<AvatarCropScreen> createState() => _AvatarCropScreenState();
}

class _AvatarCropScreenState extends State<AvatarCropScreen> {
  final _frame = GlobalKey();
  final _view = TransformationController();
  bool _busy = false;
  double _aspect = 1; // width / height of the photo
  double _side = 0;

  @override
  void initState() {
    super.initState();
    ui
        .instantiateImageCodec(widget.bytes)
        .then((codec) async {
          final img = (await codec.getNextFrame()).image;
          if (!mounted) return;
          _aspect = img.width / img.height;
          img.dispose();
          _fit();
        })
        .catchError((_) {});
  }

  /// Start with the whole photo inside the circle (corners included).
  void _fit() {
    if (_side == 0) return;
    // Photo size inside the square (BoxFit.contain), as a share of the side.
    final w = _aspect >= 1 ? 1.0 : _aspect;
    final h = _aspect >= 1 ? 1 / _aspect : 1.0;
    final scale = math.min(1.0, 0.5 / math.sqrt(w * w / 4 + h * h / 4));
    final shift = _side * (1 - scale) / 2;
    _view.value = Matrix4.identity()
      ..translateByDouble(shift, shift, 0, 1)
      ..scaleByDouble(scale, scale, 1, 1);
  }

  @override
  void dispose() {
    _view.dispose();
    super.dispose();
  }

  Future<void> _done(double side) async {
    setState(() => _busy = true);
    try {
      final boundary = _frame.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: AvatarCropScreen.outputSize / side);
      final png = (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
      final jpg = await FlutterImageCompress.compressWithList(png, quality: 88, format: CompressFormat.jpeg);
      if (mounted) Navigator.of(context).pop(jpg.isEmpty ? png : jpg);
    } catch (_) {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      backgroundColor: const Color(0xFF0F0B24),
      appBar: AppBar(
        systemOverlayStyle: lightBars,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: Text(s.adjustPhoto, style: const TextStyle(color: Colors.white)),
        actions: [IconButton(tooltip: s.reset, onPressed: _fit, icon: const Icon(Icons.fit_screen_rounded))],
      ),
      body: LayoutBuilder(
        builder: (context, box) {
          final side = (box.maxWidth - 48).clamp(200.0, 420.0);
          if (side != _side) {
            _side = side;
            WidgetsBinding.instance.addPostFrameCallback((_) => _fit());
          }
          return Column(
            children: [
              const Spacer(),
              Center(
                child: SizedBox.square(
                  dimension: side,
                  child: Stack(
                    children: [
                      // What gets saved: the square under the circle.
                      RepaintBoundary(
                        key: _frame,
                        child: ClipRect(
                          child: ColoredBox(
                            color: Colors.white,
                            child: InteractiveViewer(
                              transformationController: _view,
                              minScale: 0.3,
                              maxScale: 6,
                              boundaryMargin: EdgeInsets.all(side),
                              child: SizedBox.square(
                                dimension: side,
                                child: Image.memory(widget.bytes, fit: BoxFit.contain),
                              ),
                            ),
                          ),
                        ),
                      ),
                      // Dim the corners outside the circle; doesn't catch touches.
                      IgnorePointer(
                        child: CustomPaint(size: Size.square(side), painter: _CircleMask()),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.pinch_rounded, color: Colors.white70, size: 20),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        s.adjustHint,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white70, height: 1.5),
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Padding(
                padding: EdgeInsets.fromLTRB(24, 0, 24, 16 + MediaQuery.paddingOf(context).bottom),
                child: GradientButton(
                  label: s.usePhoto,
                  icon: Icons.check_rounded,
                  loading: _busy,
                  onPressed: () => _done(side),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CircleMask extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final circle = Path()..addOval(rect.deflate(2));
    final outside = Path.combine(PathOperation.difference, Path()..addRect(rect), circle);
    canvas.drawPath(outside, Paint()..color = Colors.black.withValues(alpha: 0.55));
    canvas.drawPath(
      circle,
      Paint()
        ..color = AppColors.primaryLight
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_CircleMask old) => false;
}
