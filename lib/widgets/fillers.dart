import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/catalog.dart';
import '../l10n/strings.dart';
import '../theme.dart';
import 'app_icons.dart';
import 'layout.dart';
import 'motion.dart';
import 'ui.dart';

/// Category tiles drifting on a coloured header. Decoration only.
class FloatingIcons extends StatefulWidget {
  const FloatingIcons({super.key, this.width = 250, this.height = 130}) : _tiles = _group;

  /// Around a photo in the middle, for phone profile headers.
  const FloatingIcons.around({super.key, required this.width, this.height = 170}) : _tiles = _around;

  /// A few small ones in a row, for the phone home header.
  const FloatingIcons.row({super.key, this.width = 96, this.height = 38}) : _tiles = _row;

  final double width;
  final double height;
  final List<(String, double, double, double, double)> _tiles;

  // Category, position (0..1 of the free space), size, tilt.
  static const _group = [
    ('phones', 0.02, 0.10, 54.0, -0.16),
    ('games', 0.36, 0.72, 58.0, 0.12),
    ('bikes', 0.52, 0.00, 46.0, 0.10),
    ('cameras', 0.98, 0.20, 56.0, 0.18),
    ('books', 0.00, 1.00, 42.0, 0.14),
    ('music', 0.82, 1.00, 44.0, -0.12),
  ];
  static const _around = [
    ('phones', 0.05, 0.30, 44.0, -0.16),
    ('books', 0.17, 0.92, 36.0, 0.14),
    ('games', 0.95, 0.26, 46.0, 0.14),
    ('bikes', 0.82, 0.92, 36.0, -0.12),
  ];
  static const _row = [
    ('phones', 0.00, 0.50, 26.0, -0.16),
    ('games', 0.50, 0.10, 30.0, 0.12),
    ('music', 1.00, 0.70, 26.0, 0.16),
  ];

  @override
  State<FloatingIcons> createState() => _FloatingIconsState();
}

class _FloatingIconsState extends State<FloatingIcons> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 9))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: IgnorePointer(
      child: SizedBox(
        width: widget.width,
        height: widget.height,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => Stack(
            clipBehavior: Clip.none,
            children: [
              for (final (i, (id, x, y, size, tilt)) in widget._tiles.indexed)
                Positioned(
                  left: x * (widget.width - size),
                  top: y * (widget.height - size) + 7 * math.sin(2 * math.pi * (_c.value + i / 6)),
                  child: Transform.rotate(
                    angle: tilt + 0.06 * math.sin(2 * math.pi * (_c.value + i / 4)),
                    child: Container(
                      width: size,
                      height: size,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(size * 0.32),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
                      ),
                      child: Icon(categoryById(id).icon, color: Colors.white, size: size * 0.5),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Two things trading places, over and over.
class _TradingPair extends StatefulWidget {
  const _TradingPair({required this.a, required this.b, required this.delay});

  final Category a;
  final Category b;

  /// Part of the cycle to start at, so cards don't all move together.
  final double delay;

  @override
  State<_TradingPair> createState() => _TradingPairState();
}

class _TradingPairState extends State<_TradingPair> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 7))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 112,
    height: 74,
    child: AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final v = (_c.value + widget.delay) % 1;
        // Swap, rest, swap back, rest.
        final t = v < 0.5
            ? Curves.easeInOutCubic.transform((v / 0.14).clamp(0.0, 1.0))
            : 1 - Curves.easeInOutCubic.transform(((v - 0.5) / 0.14).clamp(0.0, 1.0));
        final arc = 13 * math.sin(math.pi * t);
        return Stack(
          children: [
            PositionedDirectional(start: 62 * t, top: 13 - arc, child: _bubble(widget.a)),
            PositionedDirectional(start: 62 * (1 - t), top: 13 + arc, child: _bubble(widget.b)),
          ],
        );
      },
    ),
  );

  Widget _bubble(Category c) => CategoryBubble(icon: c.icon, color: c.color, selected: true, size: 48);
}

/// Ideas for what to swap, shown while there are only a few items.
class SwapIdeas extends StatelessWidget {
  const SwapIdeas({super.key, required this.onPost});

  final VoidCallback onPost;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final ideas = [
      ('phones', 'computers', s.ideaPhone),
      ('books', 'games', s.ideaBooks),
      ('bikes', 'sports', s.ideaBike),
      ('furniture', 'appliances', s.ideaSofa),
      ('cameras', 'tablets', s.ideaCamera),
      ('music', 'watches', s.ideaGuitar),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 30, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.ideasTitle, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
          Text(s.ideasBody, style: const TextStyle(color: AppColors.muted, fontSize: 13.5)),
          const SizedBox(height: 14),
          GridView(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 420,
              mainAxisExtent: 98,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
            ),
            children: [
              // Phones show one under the other, so fewer.
              for (final (i, (a, b, text)) in ideas.take(isWide(context) ? 6 : 4).indexed)
                AppearIn(
                  index: i,
                  child: Pressable(
                    onTap: onPost,
                    child: Container(
                      padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 14, 0),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Color.alphaBlend(categoryById(a).color.withValues(alpha: 0.13), Colors.white),
                            Color.alphaBlend(categoryById(b).color.withValues(alpha: 0.13), Colors.white),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Row(
                        children: [
                          _TradingPair(a: categoryById(a), b: categoryById(b), delay: i / 6),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              text,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Last tile of a short grid: an invitation to add something.
class AddTile extends StatelessWidget {
  const AddTile({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.mint.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.primaryLight.withValues(alpha: 0.55), width: 1.6),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Floating(
              distance: 7,
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  gradient: AppColors.actionGradient,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: softShadow(AppColors.primary, 2),
                ),
                child: const Icon(Icons.add_rounded, color: Colors.white, size: 36),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              s.addTileTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
            ),
            const SizedBox(height: 4),
            Text(
              s.addTileBody,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted, fontSize: 13, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}

/// Short reminder about meeting safely.
class SafetyCard extends StatelessWidget {
  const SafetyCard({super.key});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.accent.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Floating(distance: 4, child: Icon(AppIcons.shield, color: AppColors.warmInk, size: 28)),
          const SizedBox(height: 8),
          Text(
            s.safetyTip,
            style: const TextStyle(color: AppColors.warmInk, fontWeight: FontWeight.w700, fontSize: 13, height: 1.55),
          ),
        ],
      ),
    );
  }
}
