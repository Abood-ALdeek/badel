import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Shrinks a little while pressed and springs back, with a light tap
/// vibration. Wrap any tappable card or tile with it.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap, this.scale = 0.96, this.haptic = true});

  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  final bool haptic;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  bool _hover = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) => MouseRegion(
    // Only a mouse triggers this: a small lift and the hand cursor.
    cursor: widget.onTap == null ? MouseCursor.defer : SystemMouseCursors.click,
    onEnter: widget.onTap == null ? null : (_) => setState(() => _hover = true),
    onExit: (_) {
      if (_hover) setState(() => _hover = false);
    },
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null ? null : (_) => _set(true),
      onTapCancel: () => _set(false),
      onTapUp: (_) => _set(false),
      onTap: widget.onTap == null
          ? null
          : () {
              if (widget.haptic) HapticFeedback.selectionClick();
              widget.onTap!();
            },
      child: AnimatedScale(
        scale: _down ? widget.scale : (_hover ? 1.02 : 1),
        duration: Duration(milliseconds: _down ? 90 : 260),
        curve: _down || _hover ? Curves.easeOut : Curves.elasticOut,
        child: widget.child,
      ),
    ),
  );
}

/// Scales and fades a widget in once, after an optional [delay].
class PopIn extends StatefulWidget {
  const PopIn({super.key, required this.child, this.delay = Duration.zero, this.from = 0.6});

  final Widget child;
  final Duration delay;
  final double from;

  @override
  State<PopIn> createState() => _PopInState();
}

class _PopInState extends State<PopIn> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 650));

  @override
  void initState() {
    super.initState();
    Future.delayed(widget.delay, () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scale = CurvedAnimation(parent: _c, curve: Curves.elasticOut);
    final fade = CurvedAnimation(parent: _c, curve: const Interval(0, 0.4));
    return FadeTransition(
      opacity: fade,
      child: AnimatedBuilder(
        animation: scale,
        builder: (context, child) =>
            Transform.scale(scale: widget.from + (1 - widget.from) * scale.value, child: child),
        child: widget.child,
      ),
    );
  }
}

/// Gently bobs up and down forever (for empty-state art and logos).
class Floating extends StatefulWidget {
  const Floating({super.key, required this.child, this.distance = 8, this.period = const Duration(seconds: 3)});

  final Widget child;
  final double distance;
  final Duration period;

  @override
  State<Floating> createState() => _FloatingState();
}

class _FloatingState extends State<Floating> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: widget.period)..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, child) =>
        Transform.translate(offset: Offset(0, -widget.distance * Curves.easeInOut.transform(_c.value)), child: child),
    child: widget.child,
  );
}

/// Turns its child slowly and endlessly.
class Spin extends StatefulWidget {
  const Spin({super.key, required this.child, this.period = const Duration(seconds: 30)});

  final Widget child;
  final Duration period;

  @override
  State<Spin> createState() => _SpinState();
}

class _SpinState extends State<Spin> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: widget.period)..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RotationTransition(turns: _c, child: widget.child);
}

/// Slowly drifting soft circles, used behind gradient headers.
class DriftingBlobs extends StatefulWidget {
  const DriftingBlobs({super.key, this.color = Colors.white});

  final Color color;

  @override
  State<DriftingBlobs> createState() => _DriftingBlobsState();
}

class _DriftingBlobsState extends State<DriftingBlobs> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 14))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => CustomPaint(painter: _BlobPainter(_c.value, widget.color)),
      ),
    ),
  );
}

class _BlobPainter extends CustomPainter {
  _BlobPainter(this.t, this.color);

  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final a = t * 2 * math.pi;
    void blob(double cx, double cy, double r, double dx, double dy, double phase, double alpha) {
      final c = Offset(size.width * cx + math.cos(a + phase) * dx, size.height * cy + math.sin(a + phase) * dy);
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: alpha),
              color.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }

    blob(0.15, 0.2, size.width * 0.45, 30, 18, 0, 0.16);
    blob(0.9, 0.35, size.width * 0.38, 24, 30, 2.1, 0.13);
    blob(0.55, 1.0, size.width * 0.5, 36, 14, 4.2, 0.10);
    // A warm glow so the violet doesn't feel cold.
    final warm = Offset(size.width * (0.8 + 0.05 * math.sin(a)), size.height * (0.9 + 0.05 * math.cos(a)));
    canvas.drawCircle(
      warm,
      size.width * 0.35,
      Paint()
        ..shader = RadialGradient(
          colors: [AppColors.coral.withValues(alpha: 0.22), AppColors.coral.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: warm, radius: size.width * 0.35)),
    );
  }

  @override
  bool shouldRepaint(_BlobPainter old) => old.t != t;
}

/// A light band that sweeps across its child every few seconds.
class Shine extends StatefulWidget {
  const Shine({super.key, required this.child, this.borderRadius = 18, this.enabled = true});

  final Widget child;
  final double borderRadius;
  final bool enabled;

  @override
  State<Shine> createState() => _ShineState();
}

class _ShineState extends State<Shine> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200));

  @override
  void initState() {
    super.initState();
    if (widget.enabled) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(widget.borderRadius),
              child: AnimatedBuilder(
                animation: _c,
                builder: (context, _) {
                  // Sweep during the first 35% of the cycle, then rest.
                  final p = (_c.value / 0.35).clamp(0.0, 1.0);
                  if (p >= 1) return const SizedBox.shrink();
                  return FractionalTranslation(
                    translation: Offset(-1.2 + 2.4 * p, 0),
                    child: Transform.rotate(
                      angle: 0.35,
                      child: Container(
                        width: 60,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.white.withValues(alpha: 0),
                              Colors.white.withValues(alpha: 0.28),
                              Colors.white.withValues(alpha: 0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Number that counts up to [value] when it appears or changes.
class CountUp extends StatelessWidget {
  const CountUp({super.key, required this.value, this.style});

  final int value;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: value.toDouble()),
    duration: const Duration(milliseconds: 900),
    curve: Curves.easeOutCubic,
    builder: (context, v, _) => Text('${v.round()}', style: style),
  );
}

/// Full-screen celebration: confetti rain and a big check with [message].
Future<void> celebrate(BuildContext context, String message) async {
  HapticFeedback.mediumImpact();
  final overlay = Overlay.of(context, rootOverlay: true);
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _Celebration(message: message, onDone: () => entry.remove()),
  );
  overlay.insert(entry);
}

class _Celebration extends StatefulWidget {
  const _Celebration({required this.message, required this.onDone});

  final String message;
  final VoidCallback onDone;

  @override
  State<_Celebration> createState() => _CelebrationState();
}

class _CelebrationState extends State<_Celebration> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2300))
    ..forward().whenComplete(widget.onDone);
  final _pieces = List.generate(70, (i) => _Confetti(math.Random(i * 7919)));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value;
        final fadeOut = t > 0.8 ? (1 - (t - 0.8) / 0.2) : 1.0;
        final pop = Curves.elasticOut.transform((t / 0.45).clamp(0.0, 1.0));
        return Opacity(
          opacity: fadeOut.clamp(0.0, 1.0),
          child: Stack(
            children: [
              Positioned.fill(
                child: ColoredBox(color: Colors.black.withValues(alpha: 0.25 * math.min(1, t * 5))),
              ),
              Positioned.fill(child: CustomPaint(painter: _ConfettiPainter(_pieces, t))),
              Center(
                child: Transform.scale(
                  scale: pop,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(30, 26, 30, 22),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: softShadow(AppColors.primaryDark, 3),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 84,
                          height: 84,
                          decoration: const BoxDecoration(gradient: AppColors.actionGradient, shape: BoxShape.circle),
                          child: const Icon(Icons.check_rounded, color: Colors.white, size: 52),
                        ),
                        const SizedBox(height: 14),
                        Material(
                          type: MaterialType.transparency,
                          child: Text(
                            widget.message,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: AppColors.ink),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

class _Confetti {
  _Confetti(math.Random r)
    : x = r.nextDouble(),
      delay = r.nextDouble() * 0.25,
      speed = 0.7 + r.nextDouble() * 0.6,
      drift = (r.nextDouble() - 0.5) * 0.25,
      spin = (r.nextDouble() - 0.5) * 14,
      size = 6 + r.nextDouble() * 7,
      round = r.nextBool(),
      color = _colors[r.nextInt(_colors.length)];

  static const _colors = [
    AppColors.primary,
    AppColors.primaryLight,
    AppColors.accent,
    AppColors.coral,
    Color(0xFF7DD3FC),
    Color(0xFF22C3A6),
  ];

  final double x, delay, speed, drift, spin, size;
  final bool round;
  final Color color;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.pieces, this.t);

  final List<_Confetti> pieces;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in pieces) {
      final local = ((t - p.delay) / (1 - p.delay)).clamp(0.0, 1.0);
      if (local <= 0) continue;
      final y = -20 + (size.height + 40) * local * p.speed;
      final x = size.width * (p.x + p.drift * local) + math.sin(local * 12 + p.x * 10) * 12;
      final paint = Paint()..color = p.color;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.spin * local);
      if (p.round) {
        canvas.drawCircle(Offset.zero, p.size / 2, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.5),
            const Radius.circular(2),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}

/// Small burst of dots around a point (used when you save an item).
class Burst extends StatelessWidget {
  const Burst({super.key, required this.progress, required this.color, this.size = 48});

  final double progress;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: CustomPaint(size: Size.square(size), painter: _BurstPainter(progress, color)),
  );
}

class _BurstPainter extends CustomPainter {
  _BurstPainter(this.p, this.color);

  final double p;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (p <= 0 || p >= 1) return;
    final c = size.center(Offset.zero);
    final ring = Paint()
      ..color = color.withValues(alpha: (1 - p) * 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5 * (1 - p);
    canvas.drawCircle(c, size.width * 0.25 + size.width * 0.3 * p, ring);
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      final d = size.width * (0.25 + 0.35 * Curves.easeOut.transform(p));
      canvas.drawCircle(
        c + Offset(math.cos(a), math.sin(a)) * d,
        2.6 * (1 - p),
        Paint()..color = (i.isEven ? color : AppColors.accent).withValues(alpha: 1 - p),
      );
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.p != p;
}
