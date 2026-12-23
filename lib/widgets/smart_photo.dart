import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// Finds black bars saved inside a photo (screenshots often have them) and
/// returns the part without them. [rgba] is [w] x [h] pixels; the result is
/// in parts of the photo, 0..1.
Rect findPhotoArea(Uint8List rgba, int w, int h) {
  const whole = Rect.fromLTWH(0, 0, 1, 1);
  bool black(int x, int y) {
    final i = (y * w + x) * 4;
    return math.max(rgba[i], math.max(rgba[i + 1], rgba[i + 2])) < 24;
  }

  bool blackRow(int y) {
    var other = 0;
    for (var x = 0; x < w; x++) {
      if (!black(x, y) && ++other > w * 0.02) return false;
    }
    return true;
  }

  var top = 0, bottom = h;
  while (top < h && blackRow(top)) {
    top++;
  }
  if (top == h) return whole;
  while (blackRow(bottom - 1)) {
    bottom--;
  }
  bool blackColumn(int x) {
    var other = 0;
    for (var y = top; y < bottom; y++) {
      if (!black(x, y) && ++other > (bottom - top) * 0.02) return false;
    }
    return true;
  }

  var left = 0, right = w;
  while (left < w && blackColumn(left)) {
    left++;
  }
  if (left == w) return whole;
  while (blackColumn(right - 1)) {
    right--;
  }
  // Mostly black: a dark photo, not a photo with bars.
  if (right - left < w * 0.25 || bottom - top < h * 0.25) return whole;
  // One more pixel, for the blurry edge between bar and photo.
  if (top > 0) top++;
  if (left > 0) left++;
  if (bottom < h) bottom--;
  if (right < w) right--;
  return Rect.fromLTRB(left / w, top / h, right / w, bottom / h);
}

/// Shows a photo without black bars. It fills the frame when that cuts off no
/// more than [maxCrop] of it; otherwise the whole photo sits on a soft,
/// blurred copy of itself.
class SmartPhoto extends StatefulWidget {
  const SmartPhoto({
    super.key,
    required this.id,
    required this.image,
    required this.placeholder,
    this.maxCrop = 1,
    this.padding = EdgeInsets.zero,
    this.onShape,
  });

  /// Names the photo, so its bars are only looked for once.
  final String id;
  final ImageProvider image;

  /// Shown when the photo can't be loaded.
  final Widget placeholder;
  final double maxCrop;

  /// Room kept around the photo when it does not fill the frame.
  final EdgeInsets padding;

  /// Told the photo's width / height once it is known.
  final ValueChanged<double>? onShape;

  @override
  State<SmartPhoto> createState() => _SmartPhotoState();
}

class _SmartPhotoState extends State<SmartPhoto> {
  static final _areas = <String, Rect>{};

  ImageStream? _stream;
  late final _listener = ImageStreamListener(_onImage, onError: (_, _) => _onError());
  ImageInfo? _info;
  Rect? _area;
  bool _failed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(SmartPhoto old) {
    super.didUpdateWidget(old);
    if (old.id != widget.id) {
      _area = null;
      _failed = false;
      _info?.dispose();
      _info = null;
      _resolve();
    }
  }

  void _resolve() {
    final stream = widget.image.resolve(createLocalImageConfiguration(context));
    if (stream.key == _stream?.key) return;
    _stream?.removeListener(_listener);
    _stream = stream..addListener(_listener);
  }

  void _onError() {
    if (mounted) setState(() => _failed = true);
  }

  Future<void> _onImage(ImageInfo info, bool sync) async {
    _info?.dispose();
    _info = info;
    final id = widget.id;
    var area = _areas[id];
    if (area == null) {
      final copy = info.image.clone();
      area = await _measure(copy);
      copy.dispose();
      if (_areas.length > 500) _areas.clear();
      _areas[id] = area;
    }
    if (!mounted || id != widget.id || _info == null) return;
    setState(() => _area = area);
    final image = _info!.image;
    final shape = (area.width * image.width) / (area.height * image.height);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onShape?.call(shape);
    });
  }

  static Future<Rect> _measure(ui.Image image) async {
    try {
      final scale = math.min(1.0, 320 / math.max(image.width, image.height));
      final w = math.max(1, (image.width * scale).round()), h = math.max(1, (image.height * scale).round());
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
        Paint()..filterQuality = FilterQuality.medium,
      );
      final picture = recorder.endRecording();
      final small = await picture.toImage(w, h);
      picture.dispose();
      final data = await small.toByteData();
      small.dispose();
      if (data != null) return findPhotoArea(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes), w, h);
    } catch (_) {
      // Can't read the pixels: show the photo as it is.
    }
    return const Rect.fromLTWH(0, 0, 1, 1);
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _info?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) return widget.placeholder;
    final image = _info?.image;
    final area = _area;
    final ready = image != null && area != null;
    return AnimatedOpacity(
      opacity: ready ? 1 : 0,
      duration: const Duration(milliseconds: 300),
      child: !ready
          ? const SizedBox.expand()
          : LayoutBuilder(builder: (context, box) => _photo(image, area, box.biggest)),
    );
  }

  Widget _photo(ui.Image image, Rect area, Size frame) {
    final from = Rect.fromLTWH(
      area.left * image.width,
      area.top * image.height,
      area.width * image.width,
      area.height * image.height,
    );
    final a = from.width / from.height, b = frame.width / frame.height;
    final lost = 1 - math.min(a, b) / math.max(a, b);
    Widget paint(BoxFit fit) => CustomPaint(size: Size.infinite, painter: _PhotoPainter(image, from, fit));
    if (lost <= widget.maxCrop) return paint(BoxFit.cover);
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRect(
          child: ImageFiltered(
            imageFilter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: Transform.scale(scale: 1.25, child: paint(BoxFit.cover)),
          ),
        ),
        ColoredBox(color: Colors.white.withValues(alpha: 0.35)),
        Padding(padding: widget.padding, child: paint(BoxFit.contain)),
      ],
    );
  }
}

class _PhotoPainter extends CustomPainter {
  const _PhotoPainter(this.image, this.from, this.fit);

  final ui.Image image;
  final Rect from;
  final BoxFit fit;

  @override
  void paint(Canvas canvas, Size size) {
    final sizes = applyBoxFit(fit, from.size, size);
    canvas.drawImageRect(
      image,
      Alignment.center.inscribe(sizes.source, from),
      Alignment.center.inscribe(sizes.destination, Offset.zero & size),
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(_PhotoPainter old) => old.image != image || old.from != from || old.fit != fit;
}
