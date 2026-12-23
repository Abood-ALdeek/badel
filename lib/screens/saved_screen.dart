import 'package:material_ui/material_ui.dart';

import '../data/repository.dart';
import '../l10n/strings.dart';
import '../main.dart';
import '../models/models.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import 'item_screen.dart';
import '../widgets/layout.dart';
import '../widgets/motion.dart';
import '../widgets/fillers.dart';

/// Items the person tapped the heart on.
class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key, required this.onPost});

  final VoidCallback onPost;

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  List<Item>? _items;
  String? _error;
  Repository? _repo;
  Set<String> _seenIds = {};
  int _seenVersion = -1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_repo != null) return;
    _repo = context.repo..addListener(_onRepo);
    Future.microtask(_load);
  }

  @override
  void dispose() {
    _repo?.removeListener(_onRepo);
    super.dispose();
  }

  void _onRepo() {
    final repo = _repo!;
    final ids = repo.favoriteIds;
    if (repo.itemsVersion != _seenVersion || ids.length != _seenIds.length || !ids.containsAll(_seenIds)) {
      _load();
    }
  }

  Future<void> _load() async {
    final repo = _repo!;
    _seenIds = {...repo.favoriteIds};
    _seenVersion = repo.itemsVersion;
    try {
      final items = await repo.favorites();
      if (mounted) {
        setState(() {
          _items = items;
          _error = null;
        });
      }
    } on AppException catch (e) {
      if (mounted) setState(() => _error = e.code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final items = _items;
    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.primary,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          _PageTitle(title: s.savedTitle, icon: Icons.favorite_rounded, count: items?.length),
          if (_error != null && items == null)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: EmptyState(
                  icon: Icons.wifi_off_rounded,
                  title: s.error(_error!),
                  body: '',
                  action: s.retry,
                  onAction: _load,
                  color: AppColors.danger,
                ),
              ),
            )
          else if (items == null)
            const SliverPadding(padding: EdgeInsets.symmetric(horizontal: 20), sliver: ShimmerGrid(count: 4))
          else if (items.isEmpty)
            _EmptyArea(
              fill: !isWide(context),
              child: Center(
                child: EmptyState(
                  icon: Icons.favorite_border_rounded,
                  title: s.savedEmpty,
                  body: s.savedEmptyBody,
                  color: AppColors.coral,
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: itemGrid(items, (i) => Navigator.of(context).push(itemRoute(i))),
            ),
          if (isWide(context) && items != null && items.length < 6)
            SliverToBoxAdapter(child: SwapIdeas(onPost: widget.onPost)),
          SliverToBoxAdapter(child: SizedBox(height: isWide(context) ? 40 : 120)),
        ],
      ),
    );
  }
}

/// Fills the rest of the screen, or just its own height when more follows.
class _EmptyArea extends StatelessWidget {
  const _EmptyArea({required this.fill, required this.child});

  final bool fill;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      fill ? SliverFillRemaining(hasScrollBody: false, child: child) : SliverToBoxAdapter(child: child);
}

/// Big page title used by the tab screens.
class _PageTitle extends StatelessWidget {
  const _PageTitle({required this.title, required this.icon, this.count});

  final String title;
  final IconData icon;
  final int? count;

  @override
  Widget build(BuildContext context) => SliverToBoxAdapter(
    child: isWide(context)
        ? _banner(context)
        : Padding(
            padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 18, 20, 16),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(gradient: AppColors.warmGradient, borderRadius: BorderRadius.circular(15)),
                  child: Icon(icon, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 12),
                Text(title, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
                const Spacer(),
                if (count != null && count! > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                    child: Text(
                      '$count',
                      style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.coral),
                    ),
                  ),
              ],
            ),
          ),
  );

  /// Coloured heading on computers.
  Widget _banner(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppColors.warmGradient),
        child: Stack(
          children: [
            const Positioned.fill(child: DriftingBlobs()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 28),
              child: Row(
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Icon(icon, color: Colors.white, size: 36),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 30,
                            fontWeight: FontWeight.w900,
                            height: 1.3,
                          ),
                        ),
                        Text(
                          S.of(context).savedSub,
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.92), fontSize: 15),
                        ),
                      ],
                    ),
                  ),
                  if (count != null && count! > 0)
                    Text(
                      '$count',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 44,
                        fontWeight: FontWeight.w900,
                        height: 1.1,
                      ),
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
