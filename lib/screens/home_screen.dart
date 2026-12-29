import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/catalog.dart';
import '../data/repository.dart';
import '../l10n/strings.dart';
import '../main.dart';
import '../models/models.dart';
import '../theme.dart';
import '../widgets/app_logo.dart';
import '../widgets/motion.dart';
import '../widgets/ui.dart';
import 'item_screen.dart';
import '../data/geo.dart';
import '../widgets/geo_pickers.dart';
import '../widgets/app_icons.dart';
import '../widgets/layout.dart';
import '../widgets/how_it_works.dart';
import '../widgets/fillers.dart';

/// Feed of items with search, categories and filters.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onPost});

  final VoidCallback onPost;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _scroll = ScrollController();
  final _search = TextEditingController();
  Timer? _debounce;
  ItemFilter _filter = const ItemFilter();
  List<Item> _items = [];
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  String? _error;
  int _page = 0;
  int _seenVersion = 0;
  int _request = 0;
  Repository? _repo;
  String _country = '';
  bool _showTop = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_repo != null) return;
    final repo = _repo = context.repo;
    _seenVersion = repo.itemsVersion;
    _country = repo.country;
    repo.addListener(_onRepo);
    Future.microtask(_load);
  }

  @override
  void dispose() {
    _repo?.removeListener(_onRepo);
    _scroll.dispose();
    _search.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onRepo() {
    final repo = _repo!;
    // A new country: its cities are different, so drop the city filter.
    if (repo.country != _country) {
      _country = repo.country;
      _filter = _filter.copyWith(city: () => null);
      _seenVersion = repo.itemsVersion;
      _load();
      return;
    }
    final v = repo.itemsVersion;
    if (v != _seenVersion) {
      _seenVersion = v;
      _load(quiet: true);
    }
  }

  void _onScroll() {
    final pos = _scroll.position;
    if (pos.pixels > pos.maxScrollExtent - 600) _loadMore();
    final showTop = pos.pixels > 1200;
    if (showTop != _showTop) setState(() => _showTop = showTop);
  }

  void _toTop() => _scroll.animateTo(0, duration: const Duration(milliseconds: 700), curve: Curves.easeOutCubic);

  Future<void> _load({bool quiet = false}) async {
    final request = ++_request;
    if (mounted) {
      setState(() {
        if (!quiet) _loading = true;
        _error = null;
      });
    }
    try {
      final items = await context.repo.items(_filter);
      if (!mounted || request != _request) return;
      setState(() {
        _items = items;
        _page = 0;
        _hasMore = items.length == Repository.pageSize;
        _loading = false;
      });
    } on AppException catch (e) {
      if (!mounted || request != _request) return;
      setState(() {
        _error = e.code;
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loading || _loadingMore || !_hasMore) return;
    final request = _request;
    setState(() => _loadingMore = true);
    try {
      final more = await context.repo.items(_filter, page: _page + 1);
      if (!mounted || request != _request) return;
      setState(() {
        _items = [..._items, ...more];
        _page++;
        _hasMore = more.length == Repository.pageSize;
      });
    } on AppException {
      // Try again on the next scroll.
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  void _setFilter(ItemFilter f) {
    setState(() => _filter = f);
    _load();
  }

  void _onSearchChanged(String q) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () => _setFilter(_filter.copyWith(query: q)));
  }

  void _clearAll() {
    _search.clear();
    _setFilter(const ItemFilter());
  }

  Future<void> _openFilters() async {
    final result = await showModalBottomSheet<ItemFilter>(
      context: context,
      isScrollControlled: true,
      builder: (_) => FilterSheet(initial: _filter),
    );
    if (result != null) _setFilter(result.copyWith(query: _search.text));
  }

  void _open(Item item) => Navigator.of(context).push(itemRoute(item));

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final repo = context.repo;
    final filtering = !_filter.isEmpty;
    return Stack(
      children: [
        _feed(context, s, repo, filtering),
        PositionedDirectional(
          end: 18,
          bottom: (isWide(context) ? 28 : 112) + MediaQuery.paddingOf(context).bottom,
          child: AnimatedScale(
            scale: _showTop ? 1 : 0,
            duration: const Duration(milliseconds: 300),
            curve: _showTop ? Curves.easeOutBack : Curves.easeIn,
            child: Pressable(
              onTap: _toTop,
              child: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  gradient: AppColors.actionGradient,
                  shape: BoxShape.circle,
                  boxShadow: softShadow(AppColors.primary, 3),
                ),
                child: const Icon(Icons.keyboard_arrow_up_rounded, color: Colors.white, size: 30),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _feed(BuildContext context, S s, Repository repo, bool filtering) {
    // There is room to spare while there are only a few items.
    final few = !filtering && _items.length < 10;
    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.primary,
      edgeOffset: MediaQuery.paddingOf(context).top,
      child: CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: _Header(
              search: _search,
              onSearch: _onSearchChanged,
              onSubmit: (q) {
                context.settings.addRecentSearch(q);
                _debounce?.cancel();
                _setFilter(_filter.copyWith(query: q));
              },
              onFilters: _openFilters,
              filtered: _filter.activeCount > 0,
            ),
          ),
          if (repo.isDemo)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.science_rounded, size: 18, color: AppColors.warmInk),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          s.demoBanner,
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.warmInk),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          SliverToBoxAdapter(
            child: _CategoryStrip(
              selected: _filter.category,
              onSelect: (id) => _setFilter(_filter.copyWith(category: () => id)),
            ),
          ),
          if (!filtering)
            SliverToBoxAdapter(
              child: isWide(context) && MediaQuery.sizeOf(context).width >= 1100
                  ? SizedBox(
                      height: 204,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(flex: 3, child: _PostBanner(onPost: widget.onPost, big: true)),
                          const Expanded(flex: 2, child: _HowCard()),
                        ],
                      ),
                    )
                  : _PostBanner(onPost: widget.onPost),
            ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
              child: Row(
                children: [
                  Text(
                    filtering ? s.results : s.latest,
                    style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(width: 8),
                  if (!_loading && _error == null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: AppColors.mint, borderRadius: BorderRadius.circular(10)),
                      child: Text(
                        s.itemsCount(_items.length),
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.primary),
                      ),
                    ),
                  const Spacer(),
                  if (filtering)
                    TextButton.icon(
                      onPressed: _clearAll,
                      icon: const Icon(Icons.close_rounded, size: 18),
                      label: Text(s.clearFilters, style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                ],
              ),
            ),
          ),
          if (_loading)
            const SliverPadding(padding: EdgeInsets.symmetric(horizontal: 20), sliver: ShimmerGrid())
          else if (_error != null)
            SliverToBoxAdapter(
              child: EmptyState(
                icon: Icons.wifi_off_rounded,
                title: s.error(_error!),
                body: '',
                action: s.retry,
                onAction: _load,
                color: AppColors.danger,
              ),
            )
          else if (_items.isEmpty)
            SliverToBoxAdapter(
              child: filtering
                  ? EmptyState(
                      icon: Icons.search_off_rounded,
                      title: s.nothingFound,
                      body: s.nothingFoundBody,
                      action: s.clearFilters,
                      onAction: _clearAll,
                    )
                  : EmptyState(
                      icon: Icons.inventory_2_outlined,
                      title: s.emptyFeed,
                      body: s.emptyFeedBody,
                      action: s.postNow,
                      onAction: widget.onPost,
                    ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: itemGrid(_items, _open, onAdd: few ? widget.onPost : null),
            ),
          if (few && !_loading && _error == null) SliverToBoxAdapter(child: SwapIdeas(onPost: widget.onPost)),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 120,
              child: _loadingMore ? const Center(child: CircularProgressIndicator(strokeWidth: 2.5)) : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.search,
    required this.onSearch,
    required this.onSubmit,
    required this.onFilters,
    required this.filtered,
  });

  final TextEditingController search;
  final ValueChanged<String> onSearch;
  final ValueChanged<String> onSubmit;
  final VoidCallback onFilters;

  /// A category, city or condition is chosen: the button shows a "!".
  final bool filtered;

  @override
  Widget build(BuildContext context) =>
      AnnotatedRegion<SystemUiOverlayStyle>(value: lightBars, child: _content(context));

  Widget _content(BuildContext context) {
    final s = S.of(context);
    final repo = context.repo;
    final top = MediaQuery.paddingOf(context).top;
    // The side menu already shows the logo and name.
    final wide = isWide(context);
    final language = Material(
      color: Colors.white.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: context.settings.toggleLanguage,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              const Icon(Icons.translate_rounded, color: Colors.white, size: 17),
              const SizedBox(width: 6),
              Text(
                s.languageButton,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(34)),
      child: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppColors.brandGradient),
        child: Stack(
          children: [
            const Positioned.fill(child: DriftingBlobs()),
            PositionedDirectional(
              end: -50,
              top: top - 30,
              child: const Opacity(
                opacity: 0.09,
                child: Spin(child: AppLogo(size: 190, background: LogoBackground.none)),
              ),
            ),
            if (MediaQuery.sizeOf(context).width >= 1300)
              PositionedDirectional(end: 250, top: top + 22, child: const FloatingIcons()),
            Padding(
              padding: wide ? EdgeInsets.fromLTRB(32, top + 20, 32, 34) : EdgeInsets.fromLTRB(20, top + 12, 20, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!wide)
                    Row(
                      children: [
                        const AppLogo(size: 40),
                        const SizedBox(width: 10),
                        Text(
                          s.appName,
                          style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900),
                        ),
                        const Expanded(child: Center(child: FloatingIcons.row())),
                        language,
                      ],
                    ),
                  SizedBox(height: wide ? 6 : 20),
                  ListenableBuilder(
                    listenable: repo,
                    builder: (context, _) {
                      final name = repo.me?.name.split(' ').first ?? '';
                      return Row(
                        children: [
                          Expanded(
                            child: Text(
                              s.greeting(name),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.85),
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 170),
                            child: CountryButton(
                              code: repo.country,
                              dark: true,
                              compact: true,
                              onChanged: (c) {
                                if (c.code == repo.country) return;
                                context.settings.setCountry(c.code);
                                showSnack(context, s.countryChanged(c.label(s.ar)), icon: Icons.public_rounded);
                              },
                            ),
                          ),
                          if (wide) ...[const SizedBox(width: 8), language],
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 2),
                  Text(
                    s.homeHeadline,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: wide ? 36 : 23,
                      fontWeight: FontWeight.w900,
                      height: 1.35,
                    ),
                  ),
                  if (wide)
                    Text(
                      s.homeSub,
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.82), fontSize: 16, height: 1.5),
                    ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: _SearchBox(
                          height: 54,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.08),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: TextField(
                            controller: search,
                            onChanged: onSearch,
                            onSubmitted: onSubmit,
                            textInputAction: TextInputAction.search,
                            decoration: InputDecoration(
                              hintText: s.searchHint,
                              prefixIcon: const Icon(AppIcons.search, color: AppColors.primary),
                              suffixIcon: ListenableBuilder(
                                listenable: search,
                                builder: (context, _) => search.text.isEmpty
                                    ? const SizedBox.shrink()
                                    : IconButton(
                                        icon: const Icon(Icons.cancel_rounded, color: AppColors.muted, size: 20),
                                        onPressed: () {
                                          search.clear();
                                          onSubmit('');
                                        },
                                      ),
                              ),
                              filled: false,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Badge(
                        isLabelVisible: filtered,
                        backgroundColor: Colors.white,
                        largeSize: 20,
                        label: const Text(
                          '!',
                          style: TextStyle(color: AppColors.accent, fontSize: 14, fontWeight: FontWeight.w900),
                        ),
                        child: Material(
                          color: AppColors.accent,
                          borderRadius: BorderRadius.circular(18),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: onFilters,
                            child: const SizedBox.square(
                              dimension: 54,
                              child: Icon(AppIcons.filters, color: Colors.white),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryStrip extends StatelessWidget {
  const _CategoryStrip({required this.selected, required this.onSelect});

  final String? selected;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 10, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(s.categoriesTitle, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
              ),
              TextButton(
                onPressed: () async {
                  final id = await showModalBottomSheet<String>(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    showDragHandle: false,
                    builder: (_) => _AllCategoriesSheet(selected: selected),
                  );
                  if (id != null) onSelect(id == '' ? null : id);
                },
                child: Text('${s.seeAll} (${categories.length})', style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 112,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            children: [
              _CategoryTile(
                label: s.all,
                icon: AppIcons.all,
                color: AppColors.primary,
                selected: selected == null,
                onTap: () => onSelect(null),
              ),
              for (final c in categories)
                _CategoryTile(
                  index: categories.indexOf(c) + 1,
                  label: c.label(s.ar),
                  icon: c.icon,
                  color: c.color,
                  selected: selected == c.id,
                  onTap: () => onSelect(selected == c.id ? null : c.id),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    this.index,
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  /// Position in the strip, for the rise-in; null = no rise-in.
  final int? index;
  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tile = _tile();
    return index == null ? tile : AppearIn(index: index!.clamp(0, 7), child: tile);
  }

  Widget _tile() => Pressable(
    onTap: onTap,
    scale: 0.9,
    child: SizedBox(
      width: 80,
      child: Column(
        children: [
          CategoryBubble(icon: icon, color: color, selected: selected),
          const SizedBox(height: 7),
          Text(
            label,
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              height: 1.2,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              color: selected ? AppColors.ink : AppColors.muted,
            ),
          ),
        ],
      ),
    ),
  );
}

/// The steps of a swap, beside the banner on computers.
class _HowCard extends StatelessWidget {
  const _HowCard();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(0, 16, 20, 0),
    child: SectionCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(S.of(context).howTitle, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          const HowItWorks(dense: true),
        ],
      ),
    ),
  );
}

class _PostBanner extends StatelessWidget {
  const _PostBanner({required this.onPost, this.big = false});

  final bool big;

  final VoidCallback onPost;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Pressable(
        onTap: onPost,
        scale: 0.97,
        child: Container(
          decoration: BoxDecoration(
            gradient: AppColors.warmGradient,
            borderRadius: BorderRadius.circular(24),
            boxShadow: softShadow(AppColors.coral, 2),
          ),
          child: Shine(
            borderRadius: 24,
            child: Padding(
              padding: big
                  ? const EdgeInsets.symmetric(horizontal: 30, vertical: 16)
                  : const EdgeInsets.fromLTRB(18, 16, 14, 16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.postBanner,
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: big ? 25 : 16.5),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          s.postBannerBody,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.92),
                            fontSize: big ? 15 : 13,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Material(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: onPost,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.add_circle_rounded, color: AppColors.coral, size: 18),
                                  const SizedBox(width: 6),
                                  Text(
                                    s.postNow,
                                    style: const TextStyle(
                                      color: AppColors.coral,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Floating(
                    distance: 6,
                    child: Container(
                      width: big ? 116 : 84,
                      height: big ? 116 : 84,
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), shape: BoxShape.circle),
                      child: Icon(AppIcons.gift, color: Colors.white, size: big ? 60 : 44),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet with category, city and condition filters.
class FilterSheet extends StatefulWidget {
  const FilterSheet({super.key, required this.initial});

  final ItemFilter initial;

  @override
  State<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<FilterSheet> {
  late String? _category = widget.initial.category;
  late String? _city = widget.initial.city == null ? null : Geo.normalize(widget.initial.city!);
  late String? _condition = widget.initial.condition;

  /// The biggest cities of the country, plus the chosen one if it's elsewhere.
  List<String> get _cityChoices {
    final top = [for (final c in Geo.loaded(context.repo.country).take(12)) c.id];
    final city = _city == null ? null : Geo.normalize(_city!);
    if (city != null && !top.contains(city)) top.insert(0, city);
    return top;
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    Widget chip(String label, bool on, VoidCallback tap, {Color color = AppColors.primary, IconData? icon}) =>
        ChoiceChip(
          label: Text(label),
          avatar: icon == null ? null : Icon(icon, size: 17, color: on ? Colors.white : color),
          selected: on,
          showCheckmark: false,
          onSelected: (_) => tap(),
          selectedColor: color,
          backgroundColor: AppColors.background,
          labelStyle: TextStyle(fontWeight: FontWeight.w700, color: on ? Colors.white : AppColors.ink),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        );
    Widget title(String t) => Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 10),
      child: Text(t, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
    );
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Row(
                children: [
                  Text(s.filters, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
                  const Spacer(),
                  TextButton(
                    onPressed: () => setState(() {
                      _category = null;
                      _city = null;
                      _condition = null;
                    }),
                    child: Text(s.reset, style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    title(s.category),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final c in categories)
                          chip(
                            c.label(s.ar),
                            _category == c.id,
                            () => setState(() => _category = _category == c.id ? null : c.id),
                            color: c.color,
                            icon: c.icon,
                          ),
                      ],
                    ),
                    title(s.city),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        chip(s.anyCity, _city == null, () => setState(() => _city = null)),
                        for (final id in _cityChoices)
                          chip(cityLabel(id, s.ar), _city == id, () => setState(() => _city = _city == id ? null : id)),
                        ActionChip(
                          avatar: const Icon(AppIcons.search, size: 17, color: AppColors.primary),
                          label: Text(s.searchCity),
                          backgroundColor: AppColors.mint,
                          labelStyle: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary),
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                          onPressed: () async {
                            final picked = await showCityPicker(
                              context,
                              country: context.repo.country,
                              selected: _city,
                            );
                            if (picked != null) setState(() => _city = picked);
                          },
                        ),
                      ],
                    ),
                    title(s.condition),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final c in conditions)
                          chip(
                            c.label(s.ar),
                            _condition == c.id,
                            () => setState(() => _condition = _condition == c.id ? null : c.id),
                            color: c.color,
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 12),
              child: GradientButton(
                label: s.apply,
                icon: Icons.check_rounded,
                onPressed: () =>
                    Navigator.pop(context, ItemFilter(category: _category, city: _city, condition: _condition)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Every category in a grid; pops with the chosen id ('' for all).
class _AllCategoriesSheet extends StatelessWidget {
  const _AllCategoriesSheet({required this.selected});

  final String? selected;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      builder: (context, scroll) => Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 44,
            height: 5,
            decoration: BoxDecoration(color: AppColors.line, borderRadius: BorderRadius.circular(5)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(s.categoriesTitle, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                ),
                if (selected != null) TextButton(onPressed: () => Navigator.pop(context, ''), child: Text(s.all)),
              ],
            ),
          ),
          Expanded(
            child: GridView.builder(
              controller: scroll,
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 24),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 6,
                childAspectRatio: 0.8,
              ),
              itemCount: categories.length,
              itemBuilder: (context, i) {
                final c = categories[i];
                return AppearIn(
                  index: i,
                  child: _CategoryTile(
                    label: c.label(s.ar),
                    icon: c.icon,
                    color: c.color,
                    selected: selected == c.id,
                    onTap: () => Navigator.pop(context, c.id),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// The white search box; a violet ring and glow appear while typing.
class _SearchBox extends StatefulWidget {
  const _SearchBox({required this.height, required this.decoration, required this.child});

  final double height;
  final BoxDecoration decoration;
  final Widget child;

  @override
  State<_SearchBox> createState() => _SearchBoxState();
}

class _SearchBoxState extends State<_SearchBox> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) => Focus(
    onFocusChange: (f) => setState(() => _focused = f),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      height: widget.height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _focused ? AppColors.primaryLight : Colors.transparent, width: 2),
        boxShadow: [
          BoxShadow(
            color: _focused ? AppColors.primaryLight.withValues(alpha: 0.55) : Colors.black.withValues(alpha: 0.08),
            blurRadius: _focused ? 22 : 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: widget.child,
    ),
  );
}
