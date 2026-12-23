import 'dart:ui' as ui;
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart';

import 'package:material_ui/material_ui.dart';

import '../data/catalog.dart';
import '../data/repository.dart';
import '../l10n/strings.dart';
import '../main.dart';
import '../screens/auth_screen.dart';
import '../models/models.dart';
import '../theme.dart';
import 'motion.dart';
import '../config.dart';
import 'app_icons.dart';
import 'layout.dart';
import 'fillers.dart';

/// Shows a photo from a URL, from memory (demo mode), or the category art
/// when there is no photo.
class ItemPhoto extends StatelessWidget {
  const ItemPhoto({
    super.key,
    required this.source,
    required this.category,
    this.fit = BoxFit.cover,
    this.iconSize = 46,
    this.full = false,
    this.fullPadding = EdgeInsets.zero,
  });

  final String source;
  final String category;
  final BoxFit fit;
  final double iconSize;

  /// Show the whole photo (nothing cut off), on a blurred, zoomed copy of
  /// itself so the frame never looks empty.
  final bool full;

  /// Room kept around the whole photo when [full] (e.g. under overlapping bars).
  final EdgeInsets fullPadding;

  @override
  Widget build(BuildContext context) {
    final art = CategoryArt(category: categoryById(category), iconSize: iconSize);
    if (source.isEmpty) return art;
    if (full) {
      return Stack(
        fit: StackFit.expand,
        children: [
          ClipRect(
            child: ImageFiltered(
              imageFilter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
              child: Transform.scale(
                scale: 1.25,
                child: ItemPhoto(source: source, category: category, iconSize: iconSize),
              ),
            ),
          ),
          ColoredBox(color: Colors.black.withValues(alpha: 0.18)),
          Padding(
            padding: fullPadding,
            child: ItemPhoto(source: source, category: category, iconSize: iconSize, fit: BoxFit.contain),
          ),
        ],
      );
    }
    if (source.startsWith('mem:')) {
      final bytes = MemoryPhotos.get(source);
      return bytes == null ? art : Image.memory(bytes, fit: fit, gaplessPlayback: true);
    }
    if (source.startsWith('file:')) {
      return Image.file(File(source.substring(5)), fit: fit, gaplessPlayback: true, errorBuilder: (_, _, _) => art);
    }
    return Image.network(
      AppConfig.photoUrl(source),
      fit: fit,
      gaplessPlayback: true,
      frameBuilder: (context, child, frame, sync) => sync
          ? child
          : AnimatedOpacity(opacity: frame == null ? 0 : 1, duration: const Duration(milliseconds: 300), child: child),
      loadingBuilder: (context, child, progress) => progress == null
          ? child
          : ColoredBox(color: categoryById(category).color.withValues(alpha: 0.08), child: child),
      errorBuilder: (_, _, _) => art,
    );
  }
}

/// Round-cornered category icon. Idle: soft tint of the category colour.
/// Chosen: full gradient, white icon, glow, and a springy pop.
class CategoryBubble extends StatelessWidget {
  const CategoryBubble({super.key, required this.icon, required this.color, required this.selected, this.size = 62});

  final IconData icon;
  final Color color;
  final bool selected;
  final double size;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    key: ValueKey(selected),
    tween: Tween(begin: selected ? 0.82 : 1.0, end: 1.0),
    duration: const Duration(milliseconds: 520),
    curve: Curves.elasticOut,
    builder: (context, v, child) => Transform.scale(scale: v, child: child),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: selected
            ? LinearGradient(
                colors: [Color.lerp(color, Colors.black, 0.06)!, Color.lerp(color, Colors.white, 0.28)!],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : LinearGradient(
                colors: [color.withValues(alpha: 0.10), color.withValues(alpha: 0.17)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
        borderRadius: BorderRadius.circular(size * 0.34),
        border: Border.all(color: color.withValues(alpha: selected ? 0 : 0.14)),
        boxShadow: selected ? softShadow(color, 2.8) : null,
      ),
      child: Icon(icon, color: selected ? Colors.white : color, size: size * 0.46),
    ),
  );
}

/// Soft gradient tile with the category icon, used when an item has no photo.
class CategoryArt extends StatelessWidget {
  const CategoryArt({super.key, required this.category, this.iconSize = 46});

  final Category category;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final c = category.color;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [c.withValues(alpha: 0.16), c.withValues(alpha: 0.32)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          PositionedDirectional(
            end: -iconSize * 0.4,
            bottom: -iconSize * 0.4,
            child: Icon(category.icon, size: iconSize * 2.2, color: c.withValues(alpha: 0.10)),
          ),
          Center(
            child: Icon(category.icon, size: iconSize, color: c.withValues(alpha: 0.85)),
          ),
        ],
      ),
    );
  }
}

/// Round profile picture with initials as a fallback.
class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.profile, this.size = 44, this.ring = false});

  final Profile? profile;
  final double size;
  final bool ring;

  static const _palette = [
    Color(0xFF5B3DF5),
    Color(0xFF0EA5E9),
    Color(0xFFEC4899),
    Color(0xFFD946EF),
    Color(0xFF0EA5E9),
    Color(0xFF8B5CF6),
  ];

  @override
  Widget build(BuildContext context) {
    final p = profile;
    final color = _palette[(p?.id.hashCode ?? 0).abs() % _palette.length];
    Widget child;
    final url = p?.avatarUrl ?? '';
    if (url.isNotEmpty) {
      child = url.startsWith('mem:')
          ? (MemoryPhotos.get(url) != null ? Image.memory(MemoryPhotos.get(url)!, fit: BoxFit.cover) : const SizedBox())
          : url.startsWith('file:')
          ? Image.file(File(url.substring(5)), fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox())
          : Image.network(AppConfig.photoUrl(url), fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox());
    } else {
      child = Center(
        child: Text(
          p?.initials ?? '?',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: size * 0.36, height: 1.1),
        ),
      );
    }
    return Container(
      width: size,
      height: size,
      padding: ring ? EdgeInsets.all(size * 0.04) : null,
      decoration: ring ? const BoxDecoration(color: Colors.white, shape: BoxShape.circle) : null,
      child: ClipOval(
        child: DecoratedBox(
          decoration: BoxDecoration(gradient: LinearGradient(colors: [color, Color.lerp(color, Colors.white, 0.25)!])),
          child: SizedBox.expand(child: child),
        ),
      ),
    );
  }
}

/// Small coloured label for the item's condition.
class ConditionBadge extends StatelessWidget {
  const ConditionBadge({super.key, required this.condition, this.solid = false});

  final String condition;
  final bool solid;

  @override
  Widget build(BuildContext context) {
    final c = conditionById(condition);
    final ar = S.of(context).ar;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: solid ? Colors.white.withValues(alpha: 0.94) : c.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: c.color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            c.label(ar),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: solid ? AppColors.ink : c.color,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

/// Heart button that saves an item (asks to log in when needed). Pops and
/// bursts when you save.
class FavoriteButton extends StatefulWidget {
  const FavoriteButton({super.key, required this.item, this.size = 34});

  final Item item;
  final double size;

  @override
  State<FavoriteButton> createState() => _FavoriteButtonState();
}

class _FavoriteButtonState extends State<FavoriteButton> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 650));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _tap() async {
    final repo = context.repo;
    if (!await requireLogin(context)) return;
    final willSave = !repo.isFavorite(widget.item.id);
    if (willSave) {
      HapticFeedback.lightImpact();
      _c.forward(from: 0);
    }
    try {
      await repo.toggleFavorite(widget.item);
    } on AppException catch (e) {
      if (mounted) showSnack(context, S.of(context).error(e.code));
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final size = widget.size;
    return ListenableBuilder(
      listenable: repo,
      builder: (context, _) {
        final on = repo.isFavorite(widget.item.id);
        return SizedBox.square(
          dimension: size,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              AnimatedBuilder(
                animation: _c,
                builder: (context, _) => OverflowBox(
                  maxWidth: size * 2.2,
                  maxHeight: size * 2.2,
                  child: Burst(progress: _c.value, color: AppColors.coral, size: size * 2.2),
                ),
              ),
              Material(
                color: Colors.white.withValues(alpha: 0.94),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: _tap,
                  child: SizedBox.square(
                    dimension: size,
                    child: AnimatedBuilder(
                      animation: _c,
                      builder: (context, child) {
                        final t = _c.value;
                        // Quick swell then settle.
                        final scale = t == 0 ? 1.0 : 1 + 0.45 * math.sin(math.pi * (t / 0.5).clamp(0.0, 1.0));
                        return Transform.scale(scale: scale, child: child);
                      },
                      child: Icon(
                        on ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                        size: size * 0.55,
                        color: on ? AppColors.coral : AppColors.ink,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Grid card for an item in the feed: inset rounded photo with a soft shade,
/// category chip and photo count, then a two-line title and a "wants" pill.
class ItemCard extends StatelessWidget {
  const ItemCard({super.key, required this.item, required this.onTap, this.showFavorite = true});

  final Item item;
  final VoidCallback onTap;
  final bool showFavorite;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final cat = categoryById(item.category);
    return Pressable(
      onTap: onTap,
      scale: 0.95,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.line.withValues(alpha: 0.7)),
          boxShadow: softShadow(AppColors.primaryDark, 0.8),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(19),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ItemPhoto(source: item.cover, category: item.category, full: true),
                        // Soft shade so the chips stay readable on any photo.
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              stops: const [0, 0.3, 0.6, 1],
                              colors: [
                                Colors.black.withValues(alpha: 0.18),
                                Colors.transparent,
                                Colors.transparent,
                                Colors.black.withValues(alpha: 0.5),
                              ],
                            ),
                          ),
                        ),
                        PositionedDirectional(
                          bottom: 8,
                          start: 8,
                          end: 8,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.92),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(cat.icon, size: 13, color: cat.color),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: AlignmentDirectional.centerStart,
                                          child: Text(
                                            cat.label(s.ar),
                                            maxLines: 1,
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w800,
                                              color: cat.color,
                                              height: 1.2,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (item.images.length > 1) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.45),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(AppIcons.photos, size: 12, color: Colors.white),
                                      const SizedBox(width: 3),
                                      Text(
                                        '${item.images.length}',
                                        style: const TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                          height: 1.2,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (item.exchanged)
                          Container(
                            color: Colors.black.withValues(alpha: 0.45),
                            alignment: Alignment.center,
                            child: _Pill(text: s.exchanged, icon: Icons.check_circle_rounded, color: AppColors.success),
                          ),
                        PositionedDirectional(
                          top: 8,
                          start: 8,
                          child: ConditionBadge(condition: item.condition, solid: true),
                        ),
                        if (showFavorite && !item.exchanged)
                          PositionedDirectional(top: 6, end: 6, child: FavoriteButton(item: item)),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(11, 9, 11, 11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 38,
                      child: Text(
                        item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, height: 1.4),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                      decoration: BoxDecoration(color: AppColors.mint, borderRadius: BorderRadius.circular(10)),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(gradient: AppColors.actionGradient, shape: BoxShape.circle),
                            child: const Icon(AppIcons.swap, size: 12, color: Colors.white),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              item.wants,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.primaryDark,
                                fontWeight: FontWeight.w800,
                                height: 1.25,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        const Icon(AppIcons.pin, size: 13, color: AppColors.primaryLight),
                        const SizedBox(width: 2),
                        Expanded(
                          child: Text(
                            cityLabel(item.city, s.ar),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11, color: AppColors.muted, height: 1.2),
                          ),
                        ),
                        const Icon(AppIcons.clock, size: 12, color: AppColors.navIdle),
                        const SizedBox(width: 3),
                        Text(
                          s.timeAgo(item.createdAt),
                          style: const TextStyle(fontSize: 11, color: AppColors.muted, height: 1.2),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.icon, required this.color});

  final String text;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 5),
        Text(
          text,
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: color),
        ),
      ],
    ),
  );
}

/// Grid of items with the standard spacing.
/// With [onAdd] the grid ends in a tile that opens the post form.
SliverGrid itemGrid(List<Item> items, void Function(Item) onTap, {bool showFavorite = true, VoidCallback? onAdd}) =>
    SliverGrid(
      gridDelegate: const ItemGridDelegate(),
      delegate: SliverChildBuilderDelegate(
        (context, i) => AppearIn(
          index: i,
          child: i == items.length
              ? AddTile(onTap: onAdd!)
              : ItemCard(item: items[i], onTap: () => onTap(items[i]), showFavorite: showFavorite),
        ),
        childCount: items.length + (onAdd == null ? 0 : 1),
      ),
    );

/// Loading placeholder grid with a soft shimmer.
class ShimmerGrid extends StatelessWidget {
  const ShimmerGrid({super.key, this.count = 6});

  final int count;

  @override
  Widget build(BuildContext context) => SliverGrid(
    gridDelegate: const ItemGridDelegate(),
    delegate: SliverChildBuilderDelegate((_, _) => const Shimmer(radius: 22), childCount: count),
  );
}

class Shimmer extends StatefulWidget {
  const Shimmer({super.key, this.radius = 16, this.height});

  final double radius;
  final double? height;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, _) => Container(
      height: widget.height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(widget.radius),
        gradient: LinearGradient(
          begin: Alignment(-1 + 3 * _c.value - 1, 0),
          end: Alignment(1 + 3 * _c.value - 1, 0),
          colors: const [Color(0xFFECE9F7), Color(0xFFF9F8FE), Color(0xFFECE9F7)],
        ),
      ),
    ),
  );
}

/// Fades and slides a list/grid child in, staggered by [index].
class AppearIn extends StatelessWidget {
  const AppearIn({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: Duration(milliseconds: 380 + (index % 8) * 55),
    curve: Curves.easeOutCubic,
    builder: (context, t, child) => Opacity(
      opacity: t,
      child: Transform.translate(offset: Offset(0, 18 * (1 - t)), child: child),
    ),
    child: child,
  );
}

/// Big friendly message for empty lists and errors.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.action,
    this.onAction,
    this.color = AppColors.primary,
  });

  final IconData icon;
  final String title;
  final String body;
  final String? action;
  final VoidCallback? onAction;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        PopIn(
          child: Floating(
            child: SizedBox(
              width: 130,
              height: 130,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 130,
                    height: 130,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(colors: [color.withValues(alpha: 0.16), color.withValues(alpha: 0.0)]),
                    ),
                  ),
                  Container(
                    width: 92,
                    height: 92,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(30),
                      gradient: LinearGradient(
                        colors: [color, Color.lerp(color, Colors.white, 0.35)!],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: softShadow(color, 2.5),
                    ),
                    child: Icon(icon, size: 46, color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          body,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14, color: AppColors.muted, height: 1.6),
        ),
        if (action != null) ...[
          const SizedBox(height: 22),
          GradientButton(label: action!, onPressed: onAction, expand: false),
        ],
      ],
    ),
  );
}

/// Main call-to-action button with the brand gradient.
class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.expand = true,
    this.gradient = AppColors.actionGradient,
    this.shine = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool expand;
  final Gradient gradient;
  final bool shine;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    return Pressable(
      onTap: enabled ? onPressed : null,
      scale: 0.97,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: onPressed == null ? 0.5 : 1,
        child: Container(
          height: 54,
          width: expand ? double.infinity : null,
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(18),
            boxShadow: softShadow(AppColors.primary, 2.2),
          ),
          child: Shine(
            enabled: shine && enabled,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                widthFactor: expand ? null : 1,
                child: loading
                    ? const SizedBox.square(
                        dimension: 24,
                        child: CircularProgressIndicator(strokeWidth: 2.6, color: Colors.white),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (icon != null) ...[Icon(icon, color: Colors.white, size: 21), const SizedBox(width: 8)],
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                label,
                                maxLines: 1,
                                softWrap: false,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                  height: 1.2,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// White rounded section card.
class SectionCard extends StatelessWidget {
  const SectionCard({super.key, required this.child, this.padding = const EdgeInsets.all(16)});

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(22),
      boxShadow: softShadow(AppColors.primaryDark, 0.5),
    ),
    child: Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    ),
  );
}

/// Round icon button on a white disc (used on top of photos).
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.color = AppColors.ink,
    this.size = 42,
  });

  final IconData icon;
  final VoidCallback onTap;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white.withValues(alpha: 0.94),
    shape: const CircleBorder(),
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: SizedBox.square(
        dimension: size,
        child: Icon(icon, color: color, size: size * 0.5),
      ),
    ),
  );
}

void showSnack(BuildContext context, String text, {IconData icon = Icons.info_outline_rounded}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
}

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String body,
  required String confirm,
  bool danger = false,
}) async {
  final s = S.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 19)),
      content: Text(body, style: const TextStyle(color: AppColors.muted, height: 1.6)),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(s.cancel)),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: danger ? AppColors.danger : AppColors.primary,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirm, style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Returns true when signed in; otherwise offers to log in.
Future<bool> requireLogin(BuildContext context) async {
  final repo = context.repo;
  if (repo.signedIn) return true;
  final s = S.of(context);
  final go = await showModalBottomSheet<bool>(
    context: context,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: const BoxDecoration(color: AppColors.mint, shape: BoxShape.circle),
              child: const Icon(Icons.lock_person_rounded, size: 38, color: AppColors.primary),
            ),
            const SizedBox(height: 14),
            Text(s.loginRequiredTitle, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(
              s.loginRequiredBody,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted, height: 1.5),
            ),
            const SizedBox(height: 20),
            GradientButton(label: s.login, icon: Icons.login_rounded, onPressed: () => Navigator.pop(context, true)),
          ],
        ),
      ),
    ),
  );
  if (go == true && context.mounted) {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AuthScreen()));
  }
  return repo.signedIn;
}
