import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// Computer-sized window: side menu and two-column item page.
bool isWide(BuildContext context) => MediaQuery.sizeOf(context).width >= 900;

/// Side padding that keeps a full-width page's content at most [max] wide.
double sidePad(BuildContext context, {double max = 720, double min = 20}) =>
    math.max(min, (MediaQuery.sizeOf(context).width - max) / 2);

/// Centres [child] and stops it from growing past [width].
class MaxWidth extends StatelessWidget {
  const MaxWidth({super.key, required this.width, required this.child});

  final double width;
  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width),
      child: child,
    ),
  );
}

/// Item grid: two columns on phones, more as the window gets wider.
class ItemGridDelegate extends SliverGridDelegate {
  const ItemGridDelegate();

  static const _gap = 14.0;
  static const _card = 220.0;

  /// Height of a card [width] wide: a square photo with the text under it.
  static double cardHeight(double width) => width + 106;

  @override
  SliverGridLayout getLayout(SliverConstraints constraints) {
    final count = math.max(2, (constraints.crossAxisExtent + _gap) ~/ (_card + _gap));
    return SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: count,
      mainAxisSpacing: _gap,
      crossAxisSpacing: _gap,
      mainAxisExtent: cardHeight((constraints.crossAxisExtent - _gap * (count - 1)) / count),
    ).getLayout(constraints);
  }

  @override
  bool shouldRelayout(ItemGridDelegate oldDelegate) => false;
}
