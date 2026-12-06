import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../main.dart';
import '../models/models.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import 'item_screen.dart';
import 'profile_screen.dart';

/// Someone's public page with their available items.
class UserScreen extends StatefulWidget {
  const UserScreen({super.key, required this.userId, this.initial});

  final String userId;
  final Profile? initial;

  @override
  State<UserScreen> createState() => _UserScreenState();
}

class _UserScreenState extends State<UserScreen> {
  late Profile? _profile = widget.initial;
  List<Item>? _items;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    Future.microtask(_load);
  }

  Future<void> _load() async {
    final repo = context.repo;
    try {
      final (profile, items) = await (repo.profile(widget.userId), repo.itemsOf(widget.userId)).wait;
      if (!mounted) return;
      setState(() {
        _profile = profile ?? _profile;
        _items = items;
      });
    } catch (_) {
      if (mounted) setState(() => _items ??= []);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final p = _profile;
    final items = _items;
    final active = items?.where((i) => !i.exchanged).toList();
    final swapped = items?.where((i) => i.exchanged).length ?? 0;
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: p == null
                ? SizedBox(height: 300, child: Center(child: Text(s.deletedUser)))
                : ProfileHeader(
                    profile: p,
                    leading: IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                    ),
                    stats: [(s.statItems, '${active?.length ?? 0}'), (s.statSwapped, '$swapped')],
                  ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Text(s.active, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
            ),
          ),
          if (active == null)
            const SliverPadding(padding: EdgeInsets.symmetric(horizontal: 20), sliver: ShimmerGrid(count: 4))
          else if (active.isEmpty)
            SliverToBoxAdapter(
              child: EmptyState(icon: Icons.inventory_2_outlined, title: s.noItemsYet, body: ''),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: itemGrid(active, (i) => Navigator.of(context).push(itemRoute(i))),
            ),
          SliverToBoxAdapter(child: SizedBox(height: 40 + MediaQuery.paddingOf(context).bottom)),
        ],
      ),
      backgroundColor: AppColors.background,
    );
  }
}
