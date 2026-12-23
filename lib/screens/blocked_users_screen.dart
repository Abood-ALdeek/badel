import 'package:material_ui/material_ui.dart';

import '../data/repository.dart';
import '../l10n/strings.dart';
import '../main.dart';
import '../models/models.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import '../widgets/layout.dart';

/// People you blocked, each with an Unblock button.
class BlockedUsersScreen extends StatefulWidget {
  const BlockedUsersScreen({super.key});

  @override
  State<BlockedUsersScreen> createState() => _BlockedUsersScreenState();
}

class _BlockedUsersScreenState extends State<BlockedUsersScreen> {
  List<Profile>? _people;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_people == null) _load();
  }

  Future<void> _load() async {
    final repo = context.repo;
    final list = <Profile>[];
    for (final id in repo.blockedIds) {
      try {
        list.add(await repo.profile(id) ?? Profile(id: id, name: ''));
      } on AppException {
        list.add(Profile(id: id, name: ''));
      }
    }
    if (mounted) setState(() => _people = list);
  }

  Future<void> _unblock(Profile p) async {
    final s = S.of(context);
    try {
      await context.repo.setBlocked(p.id, false);
      if (!mounted) return;
      setState(() => _people = [...?_people]..removeWhere((x) => x.id == p.id));
      showSnack(context, s.unblockedDone, icon: Icons.lock_open_rounded);
    } on AppException catch (e) {
      if (mounted) showSnack(context, s.error(e.code));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final people = _people;
    return Scaffold(
      appBar: AppBar(title: Text(s.blockedUsers)),
      body: people == null
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : people.isEmpty
          ? Center(
              child: EmptyState(icon: Icons.sentiment_satisfied_rounded, title: s.noBlocked, body: ''),
            )
          : ListView.separated(
              padding: EdgeInsets.symmetric(horizontal: sidePad(context), vertical: 20),
              itemCount: people.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final p = people[i];
                return SectionCard(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Avatar(profile: p, size: 46),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          p.name.isEmpty ? s.deletedUser : p.name,
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
                        ),
                      ),
                      OutlinedButton(
                        onPressed: () => _unblock(p),
                        style: OutlinedButton.styleFrom(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: Text(s.unblock, style: const TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
