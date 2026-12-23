import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../data/catalog.dart';
import '../data/repository.dart';
import '../l10n/strings.dart';
import '../main.dart';
import '../models/models.dart';
import '../theme.dart';
import '../widgets/motion.dart';
import '../widgets/ui.dart';
import 'chat_screen.dart';
import 'post_item_screen.dart';
import 'user_screen.dart';
import '../widgets/app_icons.dart';
import '../widgets/layout.dart';

/// Opens an item. On close the page eases down a little and fades out,
/// while the list underneath stays perfectly still.
Route<void> itemRoute(Item item) => PageRouteBuilder<void>(
  transitionDuration: const Duration(milliseconds: 340),
  reverseTransitionDuration: const Duration(milliseconds: 260),
  pageBuilder: (_, _, _) => ItemScreen(item: item),
  transitionsBuilder: (_, animation, _, child) {
    final curve = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
    return FadeTransition(
      opacity: curve,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.04), end: Offset.zero).animate(curve),
        child: ScaleTransition(scale: Tween(begin: 0.96, end: 1.0).animate(curve), child: child),
      ),
    );
  },
);

/// Full details of one item, with photos, the owner and the chat button.
class ItemScreen extends StatefulWidget {
  const ItemScreen({super.key, required this.item});

  final Item item;

  @override
  State<ItemScreen> createState() => _ItemScreenState();
}

class _ItemScreenState extends State<ItemScreen> {
  late Item _item = widget.item;
  final _pages = PageController();
  int _photo = 0;
  bool _busy = false;
  bool _gone = false;
  Repository? _repo;
  int _seenVersion = 0;
  List<Item>? _similar;
  final _scroll = ScrollController();
  bool _collapsed = false; // photo scrolled away: dark status bar icons

  /// Keeps the current photo when the window changes layout.
  final _pagerKey = GlobalKey();

  /// Width / height of the first photo; the frame takes its shape.
  double _shape = 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_repo != null) return;
    final repo = _repo = context.repo;
    _seenVersion = repo.itemsVersion;
    repo.addListener(_onRepo);
    _scroll.addListener(_onScroll);
    Future.microtask(_refresh);
  }

  @override
  void dispose() {
    _repo?.removeListener(_onRepo);
    _pages.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    final c = _scroll.offset > _photoHeight(context) - kToolbarHeight - 40;
    if (c != _collapsed) setState(() => _collapsed = c);
  }

  void _onRepo() {
    if (_repo!.itemsVersion != _seenVersion) {
      _seenVersion = _repo!.itemsVersion;
      _refresh();
    }
  }

  Future<void> _refresh() async {
    try {
      final fresh = await _repo!.item(_item.id);
      if (!mounted) return;
      setState(() {
        if (fresh == null) {
          _gone = true;
        } else {
          _item = fresh;
        }
      });
    } on AppException {
      // Keep showing what we have.
    }
    _loadSimilar();
  }

  /// Other items in the same category (same country feed).
  Future<void> _loadSimilar() async {
    try {
      final list = await _repo!.items(ItemFilter(category: _item.category));
      if (!mounted) return;
      setState(() => _similar = list.where((i) => i.id != _item.id).take(10).toList());
    } on AppException {
      if (mounted) setState(() => _similar = const []);
    }
  }

  bool get _mine => _repo?.me?.id == _item.ownerId;

  Future<void> _message() async {
    if (!await requireLogin(context)) return;
    if (!mounted) return;
    if (_mine) return;
    setState(() => _busy = true);
    try {
      final c = await context.repo.openConversation(_item);
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ChatScreen(conversation: c)));
    } on AppException catch (e) {
      if (mounted) showSnack(context, S.of(context).error(e.code));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _edit() =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PostItemScreen(existing: _item)));

  Future<void> _toggleExchanged() async {
    final s = S.of(context);
    setState(() => _busy = true);
    try {
      await context.repo.setExchanged(_item, !_item.exchanged);
      if (mounted) {
        showSnack(context, _item.exchanged ? s.exchanged : s.changesSaved, icon: Icons.check_circle_rounded);
      }
    } on AppException catch (e) {
      if (mounted) showSnack(context, s.error(e.code));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final s = S.of(context);
    final ok = await confirmDialog(
      context,
      title: s.deleteItemTitle,
      body: s.deleteItemBody,
      confirm: s.delete,
      danger: true,
    );
    if (!ok || !mounted) return;
    try {
      await context.repo.deleteItem(_item);
      if (!mounted) return;
      showSnack(context, s.itemDeleted, icon: Icons.delete_outline_rounded);
      Navigator.of(context).pop();
    } on AppException catch (e) {
      if (mounted) showSnack(context, s.error(e.code));
    }
  }

  Future<void> _report() async {
    if (!await requireLogin(context)) return;
    if (!mounted) return;
    final s = S.of(context);
    final reason = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(s.reportTitle, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            ),
            for (final r in s.reportReasons)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                leading: const Icon(Icons.flag_outlined, color: AppColors.danger),
                title: Text(r, style: const TextStyle(fontWeight: FontWeight.w600)),
                onTap: () => Navigator.pop(context, r),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (reason == null || !mounted) return;
    try {
      await context.repo.report(_item, reason);
      if (mounted) showSnack(context, s.reportThanks, icon: Icons.verified_user_rounded);
    } on AppException catch (e) {
      if (mounted) showSnack(context, s.error(e.code));
    }
  }

  Future<void> _block() async {
    if (!await requireLogin(context)) return;
    if (!mounted) return;
    final s = S.of(context);
    final name = _item.owner?.name ?? '';
    final ok = await confirmDialog(
      context,
      title: s.blockTitle(name),
      body: s.blockBody,
      confirm: s.block,
      danger: true,
    );
    if (!ok || !mounted) return;
    try {
      await context.repo.setBlocked(_item.ownerId, true);
      if (!mounted) return;
      showSnack(context, s.blockedDone, icon: Icons.block_rounded);
      Navigator.of(context).pop();
    } on AppException catch (e) {
      if (mounted) showSnack(context, s.error(e.code));
    }
  }

  void _share() {
    final s = S.of(context);
    SharePlus.instance.share(ShareParams(text: s.shareText(_item.title, _item.wants)));
  }

  void _onShape(double shape) {
    if ((shape - _shape).abs() > 0.01) setState(() => _shape = shape);
  }

  void _goTo(int i) => _pages.animateToPage(i, duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic);

  void _openPhoto(int index) {
    if (_item.images.isEmpty) return;
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: false,
        pageBuilder: (_, _, _) => _PhotoViewer(item: _item, initial: index),
        transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    if (_gone) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: EmptyState(icon: Icons.inventory_2_outlined, title: s.itemNotFound, body: ''),
        ),
      );
    }
    final item = _item;
    final cat = categoryById(item.category);
    final photoCount = item.images.isEmpty ? 1 : item.images.length;
    final wide = isWide(context);
    return ListenableBuilder(
      listenable: context.repo,
      builder: (context, _) {
        final buttons = Row(
          children: [
            RoundIconButton(icon: Icons.arrow_back_rounded, onTap: () => Navigator.of(context).pop()),
            const Spacer(),
            RoundIconButton(icon: Icons.ios_share_rounded, onTap: _share),
            const SizedBox(width: 8),
            if (!_mine) ...[FavoriteButton(item: item, size: 42), const SizedBox(width: 8)],
            _MoreMenu(mine: _mine, onEdit: _edit, onDelete: _delete, onReport: _report, onBlock: _block),
          ],
        );
        final photos = Stack(
          fit: StackFit.expand,
          children: [
            PageView.builder(
              key: _pagerKey,
              controller: _pages,
              itemCount: photoCount,
              onPageChanged: (i) => setState(() => _photo = i),
              itemBuilder: (context, i) {
                final photo = GestureDetector(
                  onTap: () => _openPhoto(i),
                  child: ItemPhoto(
                    source: item.images.isEmpty ? '' : item.images[i],
                    category: item.category,
                    iconSize: 90,
                    maxCrop: 0.2,
                    padding: wide
                        ? EdgeInsets.zero
                        : EdgeInsets.only(top: MediaQuery.paddingOf(context).top, bottom: 26),
                    onShape: i == 0 && item.images.isNotEmpty ? _onShape : null,
                  ),
                );
                return photo;
              },
            ),
            // Phones: shade behind the clock and the buttons.
            if (!wide)
              const IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x8C000000),
                        Color(0x33000000),
                        Colors.transparent,
                        Colors.transparent,
                        Color(0x22000000),
                      ],
                      stops: [0, 0.12, 0.3, 0.75, 1],
                    ),
                  ),
                ),
              ),
            if (photoCount > 1 && wide) ...[
              PositionedDirectional(
                start: 14,
                top: 0,
                bottom: 0,
                child: _PhotoArrow(forward: false, onTap: _photo > 0 ? () => _goTo(_photo - 1) : null),
              ),
              PositionedDirectional(
                end: 14,
                top: 0,
                bottom: 0,
                child: _PhotoArrow(forward: true, onTap: _photo < photoCount - 1 ? () => _goTo(_photo + 1) : null),
              ),
            ],
            if (photoCount > 1)
              Positioned(
                bottom: wide ? 20 : 36,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < photoCount; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: i == _photo ? 22 : 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: i == _photo ? 1 : 0.6),
                          borderRadius: BorderRadius.circular(7),
                        ),
                      ),
                  ],
                ),
              ),
            if (item.images.isNotEmpty)
              PositionedDirectional(
                bottom: wide ? 14 : 32,
                end: 14,
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.zoom_in_rounded, color: Colors.white, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          S.of(context).tapToZoom,
                          style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
        final thumbnails = item.images.length > 1
            ? _Thumbnails(images: item.images, category: item.category, selected: _photo, onTap: _goTo)
            : null;
        final details = _stagger([
          if (thumbnails != null && !wide) ...[thumbnails, const SizedBox(height: 14)],
          if (item.exchanged) ...[
            _Tag(icon: Icons.check_circle_rounded, text: s.exchanged, color: AppColors.success),
            const SizedBox(height: 10),
          ],
          Text(
            item.title,
            style: TextStyle(fontSize: wide ? 30 : 24, fontWeight: FontWeight.w900, height: 1.35),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(AppIcons.clock, size: 16, color: AppColors.muted),
              const SizedBox(width: 4),
              Text(
                s.timeAgo(item.createdAt),
                style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 18),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Detail(icon: cat.icon, label: s.category, value: cat.label(s.ar), color: cat.color),
                const SizedBox(width: 10),
                _Detail(
                  icon: Icons.auto_awesome_rounded,
                  label: s.condition,
                  value: conditionById(item.condition).label(s.ar),
                  color: conditionById(item.condition).color,
                ),
                const SizedBox(width: 10),
                _Detail(
                  icon: Icons.location_city_rounded,
                  label: s.city,
                  value: cityLabel(item.city, s.ar),
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _TradeCard(item: item),
          if (item.description.isNotEmpty) ...[
            const SizedBox(height: 22),
            Text(s.description, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            Text(item.description, style: const TextStyle(fontSize: 15, height: 1.75, color: Color(0xFF3D3856))),
          ],
          const SizedBox(height: 22),
          Text(s.postedBy, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          _OwnerCard(
            owner: item.owner,
            mine: _mine,
            onTap: item.owner == null
                ? null
                : () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => UserScreen(userId: item.ownerId, initial: item.owner),
                    ),
                  ),
          ),
          if (!wide) ...[const SizedBox(height: 16), const _SafetyNote()],
        ]);
        final actions = _BottomActions(
          mine: _mine,
          item: item,
          busy: _busy,
          onMessage: _message,
          onEdit: _edit,
          onToggleExchanged: _toggleExchanged,
        );
        final similar = [
          if (_similar?.isNotEmpty ?? false) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Text(s.similarItems, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
              ),
            ),
            SliverToBoxAdapter(
              // No fly animations from this row: only the opened item's
              // photo should move when going back.
              child: HeroMode(
                enabled: false,
                child: SizedBox(
                  height: 300,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    itemCount: _similar!.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (context, i) {
                      final other = _similar![i];
                      return SizedBox(
                        width: 168,
                        child: AppearIn(
                          index: i,
                          child: ItemCard(item: other, onTap: () => Navigator.of(context).push(itemRoute(other))),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ];
        if (isWide(context)) {
          return _wide(context, buttons, photos, thumbnails, details, actions, similar);
        }
        return Scaffold(
          backgroundColor: Colors.white,
          body: CustomScrollView(
            controller: _scroll,
            slivers: [
              SliverAppBar(
                expandedHeight: _photoHeight(context),
                systemOverlayStyle: _collapsed ? darkBars : lightBars,
                pinned: true,
                stretch: true,
                backgroundColor: Colors.white,
                surfaceTintColor: Colors.transparent,
                automaticallyImplyLeading: false,
                titleSpacing: 12,
                title: buttons,
                flexibleSpace: FlexibleSpaceBar(stretchModes: const [StretchMode.zoomBackground], background: photos),
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(22),
                  child: Container(
                    height: 24,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(sidePad(context), 0, sidePad(context), 30),
                sliver: SliverList.list(children: details),
              ),
              ...similar,
            ],
          ),
          bottomNavigationBar: actions,
        );
      },
    );
  }

  /// Photo height on phones and small windows.
  double _photoHeight(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final most = math.max(size.width * 0.8, size.height * 0.6);
    return (size.width / _shape + 24).clamp(math.min(size.width * 0.8, most), most);
  }

  /// Computer layout: photos on one side, details and buttons on the other.
  Widget _wide(
    BuildContext context,
    Widget buttons,
    Widget photos,
    Widget? thumbnails,
    List<Widget> details,
    Widget actions,
    List<Widget> similar,
  ) => Scaffold(
    backgroundColor: AppColors.background,
    body: MaxWidth(
      width: 1240,
      child: CustomScrollView(
        controller: _scroll,
        slivers: [
          SliverToBoxAdapter(
            child: Padding(padding: const EdgeInsets.fromLTRB(20, 16, 20, 16), child: buttons),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 36),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        LayoutBuilder(
                          builder: (context, box) {
                            // Leaves room for the button below.
                            final rest = thumbnails == null ? 190 : 270;
                            final most = (MediaQuery.sizeOf(context).height - rest).clamp(320.0, 640.0);
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeOutCubic,
                              height: (box.maxWidth / _shape).clamp(320.0, most),
                              clipBehavior: Clip.antiAlias,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(28),
                                boxShadow: softShadow(AppColors.primaryDark, 1.2),
                              ),
                              child: photos,
                            );
                          },
                        ),
                        if (thumbnails != null) ...[const SizedBox(height: 14), thumbnails],
                        const SizedBox(height: 16),
                        // Under the photo, so it shows without scrolling.
                        actions,
                        const SizedBox(height: 16),
                        const _SafetyNote(),
                      ],
                    ),
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    child: SectionCard(
                      padding: const EdgeInsets.all(26),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: details),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ...similar,
        ],
      ),
    ),
  );
}

/// Round button that moves to the next or previous photo with the mouse.
class _PhotoArrow extends StatelessWidget {
  const _PhotoArrow({required this.forward, required this.onTap});

  final bool forward;

  /// Null at the first or last photo: the button fades out.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return IgnorePointer(
      ignoring: onTap == null,
      child: AnimatedOpacity(
        opacity: onTap == null ? 0 : 1,
        duration: const Duration(milliseconds: 200),
        child: Center(
          child: Tooltip(
            message: forward ? s.nextPhoto : s.previousPhoto,
            child: RoundIconButton(
              icon: forward ? Icons.chevron_right_rounded : Icons.chevron_left_rounded,
              size: 48,
              onTap: onTap ?? () {},
            ),
          ),
        ),
      ),
    );
  }
}

/// The swap in one look: this item's photo, two arrows, what the owner wants.
class _TradeCard extends StatelessWidget {
  const _TradeCard({required this.item});

  final Item item;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    Widget label(String text) => Text(
      text,
      style: const TextStyle(fontSize: 12.5, color: AppColors.primary, fontWeight: FontWeight.w700),
    );
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.mint, Color.alphaBlend(AppColors.accent.withValues(alpha: 0.10), Colors.white)],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Column(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox.square(
                  dimension: 72,
                  child: ItemPhoto(source: item.cover, category: item.category, iconSize: 30),
                ),
              ),
              const SizedBox(height: 4),
              label(s.offers),
            ],
          ),
          const SizedBox(width: 12),
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(gradient: AppColors.actionGradient, shape: BoxShape.circle),
            child: const _SwapIcon(),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                label(s.wantsInReturn),
                Text(item.wants, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SafetyNote extends StatelessWidget {
  const _SafetyNote();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: AppColors.accent.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(16)),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(AppIcons.shield, color: AppColors.warmInk, size: 22),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            S.of(context).safetyTip,
            style: const TextStyle(color: AppColors.warmInk, fontWeight: FontWeight.w600, height: 1.5),
          ),
        ),
      ],
    ),
  );
}

/// The two swap arrows trade places now and then.
class _SwapIcon extends StatefulWidget {
  const _SwapIcon();

  @override
  State<_SwapIcon> createState() => _SwapIconState();
}

class _SwapIconState extends State<_SwapIcon> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, child) {
      // Flip half a turn during the first 30% of each cycle.
      final p = Curves.easeInOutBack.transform((_c.value / 0.3).clamp(0.0, 1.0));
      return Transform.rotate(angle: p * math.pi, child: child);
    },
    child: const PopIn(child: Icon(AppIcons.swap, color: Colors.white, size: 28)),
  );
}

/// Content blocks rise in one after another when the page opens.
List<Widget> _stagger(List<Widget> children) => [
  for (var i = 0; i < children.length; i++)
    children[i] is SizedBox ? children[i] : AppearIn(index: i ~/ 2, child: children[i]),
];

class _BottomActions extends StatelessWidget {
  const _BottomActions({
    required this.mine,
    required this.item,
    required this.busy,
    required this.onMessage,
    required this.onEdit,
    required this.onToggleExchanged,
  });

  final bool mine;
  final Item item;
  final bool busy;
  final VoidCallback onMessage;
  final VoidCallback onEdit;
  final VoidCallback onToggleExchanged;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final wide = isWide(context);
    return Container(
      padding: wide ? EdgeInsets.zero : EdgeInsets.fromLTRB(20, 12, 20, 12 + MediaQuery.paddingOf(context).bottom),
      decoration: BoxDecoration(
        color: wide ? null : Colors.white,
        boxShadow: wide
            ? null
            : [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 20, offset: const Offset(0, -4))],
      ),
      child: mine
          ? Row(
              children: [
                Expanded(
                  flex: 2,
                  child: SizedBox(
                    height: 54,
                    child: OutlinedButton.icon(
                      onPressed: onEdit,
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.primary, width: 1.4),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      icon: const Icon(Icons.edit_rounded, size: 20),
                      label: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          s.edit,
                          maxLines: 1,
                          softWrap: false,
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 3,
                  child: GradientButton(
                    label: item.exchanged ? s.markActive : s.markExchanged,
                    icon: item.exchanged ? Icons.replay_rounded : Icons.check_circle_rounded,
                    loading: busy,
                    onPressed: onToggleExchanged,
                  ),
                ),
              ],
            )
          : item.exchanged
          ? Container(
              height: 54,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(18)),
              child: Text(
                s.exchangedNote,
                style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.muted),
              ),
            )
          : GradientButton(label: s.messageOwner, icon: AppIcons.chat, loading: busy, onPressed: onMessage),
    );
  }
}

class _MoreMenu extends StatelessWidget {
  const _MoreMenu({
    required this.mine,
    required this.onEdit,
    required this.onDelete,
    required this.onReport,
    required this.onBlock,
  });

  final bool mine;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onReport;
  final VoidCallback onBlock;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Material(
      color: Colors.white.withValues(alpha: 0.94),
      shape: const CircleBorder(),
      child: PopupMenuButton<String>(
        icon: const Icon(Icons.more_vert_rounded, color: AppColors.ink, size: 21),
        color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        onSelected: (v) => switch (v) {
          'edit' => onEdit(),
          'delete' => onDelete(),
          'block' => onBlock(),
          _ => onReport(),
        },
        itemBuilder: (_) => mine
            ? [
                PopupMenuItem(value: 'edit', child: _MenuRow(Icons.edit_outlined, s.edit, AppColors.ink)),
                PopupMenuItem(
                  value: 'delete',
                  child: _MenuRow(Icons.delete_outline_rounded, s.delete, AppColors.danger),
                ),
              ]
            : [
                PopupMenuItem(value: 'report', child: _MenuRow(Icons.flag_outlined, s.report, AppColors.danger)),
                PopupMenuItem(value: 'block', child: _MenuRow(Icons.block_rounded, s.blockOwner, AppColors.danger)),
              ],
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow(this.icon, this.text, this.color);

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, color: color, size: 20),
      const SizedBox(width: 10),
      Text(
        text,
        style: TextStyle(color: color, fontWeight: FontWeight.w700),
      ),
    ],
  );
}

class _Tag extends StatelessWidget {
  const _Tag({required this.icon, required this.text, required this.color});

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 5),
        Text(
          text,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: color, height: 1.3),
        ),
      ],
    ),
  );
}

class _Detail extends StatelessWidget {
  const _Detail({required this.icon, required this.label, required this.value, required this.color});

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(18)),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 11.5, color: AppColors.muted, fontWeight: FontWeight.w600),
          ),
          Text(
            value,
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13.5, height: 1.35, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    ),
  );
}

class _OwnerCard extends StatelessWidget {
  const _OwnerCard({required this.owner, required this.mine, required this.onTap});

  final Profile? owner;
  final bool mine;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final o = owner;
    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Avatar(profile: o, size: 54),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            o?.name.isNotEmpty == true ? o!.name : s.deletedUser,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                          ),
                        ),
                        if (mine) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                            decoration: BoxDecoration(color: AppColors.mint, borderRadius: BorderRadius.circular(8)),
                            child: Text(
                              s.you,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (o != null && o.city.isNotEmpty) cityLabel(o.city, s.ar),
                        if (o?.createdAt != null) '${s.memberSince} ${s.monthYear(o!.createdAt!)}',
                      ].join(' · '),
                      style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              if (onTap != null) Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}

/// Full-screen photos: pinch or double-tap to zoom, swipe sideways to move
/// between photos, swipe down to close.
class _PhotoViewer extends StatefulWidget {
  const _PhotoViewer({required this.item, required this.initial});

  final Item item;
  final int initial;

  @override
  State<_PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<_PhotoViewer> with SingleTickerProviderStateMixin {
  late final _pages = PageController(initialPage: widget.initial);
  late int _index = widget.initial;
  final _zoom = TransformationController();
  late final _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 250));
  Animation<Matrix4>? _zoomTween;
  Offset _tapAt = Offset.zero;
  double _drag = 0; // how far the photo was pulled down to close
  bool _zoomed = false;

  @override
  void initState() {
    super.initState();
    _anim.addListener(() {
      final v = _zoomTween?.value;
      if (v != null) _zoom.value = v;
    });
    _zoom.addListener(() {
      final zoomed = _zoom.value.getMaxScaleOnAxis() > 1.01;
      if (zoomed != _zoomed) setState(() => _zoomed = zoomed);
    });
  }

  @override
  void dispose() {
    _pages.dispose();
    _zoom.dispose();
    _anim.dispose();
    super.dispose();
  }

  void _toggleZoom() {
    final Matrix4 end;
    if (_zoomed) {
      end = Matrix4.identity();
    } else {
      // Zoom 2.5x around the tapped point.
      const s = 2.5;
      end = Matrix4.identity()
        ..translateByDouble(-_tapAt.dx * (s - 1), -_tapAt.dy * (s - 1), 0, 1)
        ..scaleByDouble(s, s, 1, 1);
    }
    _zoomTween = Matrix4Tween(
      begin: _zoom.value,
      end: end,
    ).animate(CurvedAnimation(parent: _anim, curve: Curves.easeOutCubic));
    _anim.forward(from: 0);
  }

  void _step(int by) {
    final i = _index + by;
    if (i >= 0 && i < widget.item.images.length) _goTo(i);
  }

  void _goTo(int i) {
    _zoom.value = Matrix4.identity();
    _pages.animateToPage(i, duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    final images = widget.item.images;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final fade = (1 - (_drag.abs() / 400)).clamp(0.0, 1.0);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: lightBars,
      child: Scaffold(
        backgroundColor: Colors.black.withValues(alpha: fade),
        body: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(context).pop(),
            const SingleActivator(LogicalKeyboardKey.arrowRight): () => _step(rtl ? -1 : 1),
            const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _step(rtl ? 1 : -1),
          },
          child: Focus(
            autofocus: true,
            child: Stack(
              children: [
                GestureDetector(
                  onVerticalDragUpdate: _zoomed ? null : (d) => setState(() => _drag += d.delta.dy),
                  onVerticalDragEnd: _zoomed
                      ? null
                      : (d) {
                          if (_drag.abs() > 120 || d.velocity.pixelsPerSecond.dy.abs() > 900) {
                            Navigator.of(context).pop();
                          } else {
                            setState(() => _drag = 0);
                          }
                        },
                  child: Transform.translate(
                    offset: Offset(0, _drag),
                    child: PageView.builder(
                      controller: _pages,
                      itemCount: images.length,
                      physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
                      onPageChanged: (i) => setState(() {
                        _index = i;
                        _zoom.value = Matrix4.identity();
                      }),
                      itemBuilder: (_, i) => GestureDetector(
                        onDoubleTapDown: (d) => _tapAt = d.localPosition,
                        onDoubleTap: _toggleZoom,
                        child: InteractiveViewer(
                          transformationController: i == _index ? _zoom : null,
                          maxScale: 5,
                          child: SizedBox.expand(
                            child: ItemPhoto(source: images[i], category: widget.item.category, original: true),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (images.length > 1 && isWide(context)) ...[
                  PositionedDirectional(
                    start: 24,
                    top: 0,
                    bottom: 0,
                    child: _PhotoArrow(forward: false, onTap: _index > 0 ? () => _goTo(_index - 1) : null),
                  ),
                  PositionedDirectional(
                    end: 24,
                    top: 0,
                    bottom: 0,
                    child: _PhotoArrow(
                      forward: true,
                      onTap: _index < images.length - 1 ? () => _goTo(_index + 1) : null,
                    ),
                  ),
                ],
                // Top bar and thumbnails fade away while pulling down.
                Opacity(
                  opacity: fade,
                  child: SafeArea(
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              RoundIconButton(icon: Icons.close_rounded, onTap: () => Navigator.of(context).pop()),
                              const Spacer(),
                              if (images.length > 1)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    '${_index + 1} / ${images.length}',
                                    textDirection: TextDirection.ltr,
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        if (images.length > 1)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: _Thumbnails(
                              images: images,
                              category: widget.item.category,
                              selected: _index,
                              onTap: _goTo,
                              dark: true,
                              center: true,
                            ),
                          ),
                      ],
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
}

/// Row of small photos; the shown one is outlined.
class _Thumbnails extends StatelessWidget {
  const _Thumbnails({
    required this.images,
    required this.category,
    required this.selected,
    required this.onTap,
    this.dark = false,
    this.center = false,
  });

  final List<String> images;
  final String category;
  final int selected;
  final ValueChanged<int> onTap;
  final bool dark;
  final bool center;

  @override
  Widget build(BuildContext context) {
    final list = ListView.separated(
      scrollDirection: Axis.horizontal,
      shrinkWrap: center,
      padding: EdgeInsets.symmetric(horizontal: center ? 16 : 0),
      itemCount: images.length,
      separatorBuilder: (_, _) => const SizedBox(width: 8),
      itemBuilder: (context, i) {
        final on = i == selected;
        return Center(
          child: Pressable(
            onTap: () => onTap(i),
            scale: 0.9,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              width: on ? 64 : 56,
              height: on ? 64 : 56,
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: on ? AppColors.actionGradient : null,
                color: on ? null : (dark ? Colors.white24 : AppColors.line),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: Opacity(
                  opacity: on ? 1 : 0.75,
                  child: ItemPhoto(source: images[i], category: category, iconSize: 20),
                ),
              ),
            ),
          ),
        );
      },
    );
    return SizedBox(height: 66, child: center ? Center(child: list) : list);
  }
}
