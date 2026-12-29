import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/catalog.dart';
import '../data/repository.dart';
import '../l10n/strings.dart';
import '../main.dart';
import '../models/models.dart';
import '../theme.dart';
import '../widgets/app_logo.dart';
import '../widgets/motion.dart';
import '../widgets/ui.dart';
import 'edit_profile_screen.dart';
import 'item_screen.dart';
import 'blocked_users_screen.dart';
import '../config.dart';
import '../widgets/how_it_works.dart';
import '../widgets/layout.dart';
import '../widgets/fillers.dart';

/// The signed-in person's own page: their items, stats and settings.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.onPost});

  final VoidCallback onPost;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  List<Item>? _items;
  bool _showSwapped = false;
  Repository? _repo;
  int _seenVersion = -1;
  String? _seenUser;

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
    if (repo.itemsVersion != _seenVersion || repo.me?.id != _seenUser) _load();
  }

  Future<void> _load() async {
    final repo = _repo!;
    _seenVersion = repo.itemsVersion;
    _seenUser = repo.me?.id;
    final me = repo.me;
    if (me == null) return;
    try {
      final items = await repo.itemsOf(me.id);
      if (mounted) setState(() => _items = items);
    } on AppException {
      if (mounted) setState(() => _items ??= []);
    }
  }

  Future<void> _logout() async {
    final s = S.of(context);
    if (!await confirmDialog(context, title: s.logoutConfirm, body: '', confirm: s.logout)) return;
    if (!mounted) return;
    await context.repo.signOut();
  }

  Future<void> _deleteAccount() async {
    final s = S.of(context);
    final ok = await confirmDialog(
      context,
      title: '${s.deleteAccount}?',
      body: s.deleteAccountBody,
      confirm: s.deleteAccount,
      danger: true,
    );
    if (!ok || !mounted) return;
    try {
      await context.repo.deleteAccount();
    } on AppException catch (e) {
      if (mounted) showSnack(context, s.error(e.code));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final repo = context.repo;
    return ListenableBuilder(
      listenable: repo,
      builder: (context, _) {
        final me = repo.me;
        if (me == null) return const SizedBox.shrink();
        final items = _items;
        final active = items?.where((i) => !i.exchanged).toList() ?? [];
        final swapped = items?.where((i) => i.exchanged).toList() ?? [];
        final shown = _showSwapped ? swapped : active;
        final wide = isWide(context);
        final header = ProfileHeader(
          profile: me,
          stats: [
            (s.statItems, '${items?.length ?? 0}'),
            (s.statSwapped, '${swapped.length}'),
            (s.statSaved, '${repo.favoriteIds.length}'),
          ],
          action: FilledButton.icon(
            onPressed: () =>
                Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const EditProfileScreen())),
            style: FilledButton.styleFrom(
              backgroundColor: wide ? AppColors.mint : Colors.white,
              foregroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            ),
            icon: const Icon(Icons.edit_rounded, size: 18),
            label: Text(s.editProfile, style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
        );
        final itemsTitle = Row(
          children: [
            Text(s.myItems, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
            const Spacer(),
            _Segment(
              labels: ['${s.active} ${active.length}', '${s.done} ${swapped.length}'],
              index: _showSwapped ? 1 : 0,
              onChanged: (i) => setState(() => _showSwapped = i == 1),
            ),
          ],
        );
        final settings = SectionCard(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              _SettingTile(
                icon: Icons.translate_rounded,
                color: const Color(0xFF6366F1),
                title: s.language,
                trailing: Text(
                  s.ar ? 'العربية' : 'English',
                  style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700),
                ),
                onTap: context.settings.toggleLanguage,
              ),
              _SettingTile(
                icon: Icons.info_outline_rounded,
                color: AppColors.primary,
                title: s.about,
                onTap: () => showAboutDialog(
                  context: context,
                  applicationName: s.appName,
                  applicationVersion: '1.0.2',
                  applicationIcon: const AppLogo(size: 52),
                  children: [Text(s.tagline)],
                ),
              ),
              _SettingTile(
                icon: Icons.privacy_tip_outlined,
                color: const Color(0xFF0EA5E9),
                title: s.privacyPolicy,
                onTap: () =>
                    launchUrl(Uri.parse(AppConfig.pageUrl('privacy.html')), mode: LaunchMode.externalApplication),
              ),
              _SettingTile(
                icon: Icons.block_rounded,
                color: const Color(0xFF64748B),
                title: s.blockedUsers,
                trailing: repo.blockedIds.isEmpty
                    ? null
                    : Text(
                        '${repo.blockedIds.length}',
                        style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700),
                      ),
                onTap: () =>
                    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const BlockedUsersScreen())),
              ),
              _SettingTile(icon: Icons.logout_rounded, color: AppColors.accent, title: s.logout, onTap: _logout),
              _SettingTile(
                icon: Icons.delete_forever_rounded,
                color: AppColors.danger,
                title: s.deleteAccount,
                danger: true,
                onTap: _deleteAccount,
              ),
            ],
          ),
        );
        return RefreshIndicator(
          onRefresh: _load,
          color: AppColors.primary,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: wide
                ? _wide(s, header, itemsTitle, settings, items == null ? null : shown)
                : [
                    SliverToBoxAdapter(child: header),
                    SliverToBoxAdapter(
                      child: Padding(padding: const EdgeInsets.fromLTRB(20, 20, 20, 12), child: itemsTitle),
                    ),
                    if (items == null)
                      const SliverPadding(padding: EdgeInsets.symmetric(horizontal: 20), sliver: ShimmerGrid(count: 2))
                    else if (shown.isEmpty)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: _EmptyItems(onPost: _showSwapped ? null : widget.onPost),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        sliver: itemGrid(
                          shown,
                          (i) => Navigator.of(context).push(itemRoute(i)),
                          showFavorite: false,
                          onAdd: _showSwapped || shown.length >= 6 ? null : widget.onPost,
                        ),
                      ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 26, 20, 0),
                        child: Text(s.settings, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(padding: const EdgeInsets.fromLTRB(20, 12, 20, 0), child: settings),
                    ),
                    const SliverToBoxAdapter(child: SizedBox(height: 130)),
                  ],
          ),
        );
      },
    );
  }

  /// Computer layout: items beside the settings.
  List<Widget> _wide(S s, Widget header, Widget itemsTitle, Widget settings, List<Item>? shown) {
    final Widget items = shown == null
        ? const CustomScrollView(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            slivers: [ShimmerGrid(count: 3)],
          )
        : shown.isEmpty
        ? _EmptyItems(onPost: _showSwapped ? null : widget.onPost)
        : CustomScrollView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            slivers: [
              itemGrid(
                shown,
                (i) => Navigator.of(context).push(itemRoute(i)),
                showFavorite: false,
                onAdd: _showSwapped ? null : widget.onPost,
              ),
            ],
          );
    final main = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [itemsTitle, const SizedBox(height: 14), items],
    );
    final aside = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 34,
          child: Text(s.settings, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
        ),
        const SizedBox(height: 14),
        settings,
      ],
    );
    return [
      SliverToBoxAdapter(child: header),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 26, 20, 0),
          child: MediaQuery.sizeOf(context).width >= 1160
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: main),
                    const SizedBox(width: 24),
                    SizedBox(width: 340, child: aside),
                  ],
                )
              : Column(children: [main, const SizedBox(height: 28), aside]),
        ),
      ),
      if ((shown?.length ?? 0) < 6) SliverToBoxAdapter(child: SwapIdeas(onPost: widget.onPost)),
      const SliverToBoxAdapter(child: SizedBox(height: 40)),
    ];
  }
}

/// Empty items list: how a swap goes, and the button to start.
class _EmptyItems extends StatelessWidget {
  const _EmptyItems({this.onPost});

  final VoidCallback? onPost;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return SectionCard(
      padding: EdgeInsets.all(isWide(context) ? 30 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.noItemsYet, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          const SizedBox(height: 22),
          const HowItWorks(across: true),
          if (onPost != null) ...[
            const SizedBox(height: 28),
            GradientButton(label: s.postFirst, icon: Icons.add_rounded, expand: false, onPressed: onPost),
          ],
        ],
      ),
    );
  }
}

/// Gradient header with the avatar, name, city, bio and stats.
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({super.key, required this.profile, required this.stats, this.action, this.leading});

  final Profile profile;
  final List<(String, String)> stats;
  final Widget? action;
  final Widget? leading;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: lightBars,
    child: isWide(context) ? _card(context) : _content(context),
  );

  Widget _content(BuildContext context) {
    final s = S.of(context);
    final top = MediaQuery.paddingOf(context).top;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(34)),
      child: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppColors.brandGradient),
        child: Stack(
          children: [
            const Positioned.fill(child: DriftingBlobs()),
            Positioned(
              top: top + 10,
              left: 0,
              child: FloatingIcons.around(width: MediaQuery.sizeOf(context).width),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(20, top + 10, 20, 22),
              child: Column(
                children: [
                  SizedBox(height: 40, child: Row(children: [?leading])),
                  PopIn(
                    child: SizedBox.square(
                      dimension: 108,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Turning colour ring around the photo.
                          const Spin(
                            period: Duration(seconds: 6),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: SweepGradient(
                                  colors: [
                                    AppColors.accent,
                                    AppColors.coral,
                                    AppColors.primaryLight,
                                    Colors.white,
                                    AppColors.accent,
                                  ],
                                ),
                              ),
                              child: SizedBox.square(dimension: 108),
                            ),
                          ),
                          Avatar(profile: profile, size: 100, ring: true),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    profile.name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (profile.city.isNotEmpty) ...[
                        Icon(Icons.location_on_rounded, size: 16, color: Colors.white.withValues(alpha: 0.85)),
                        const SizedBox(width: 3),
                        Text(
                          cityLabel(profile.city, s.ar),
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(width: 12),
                      ],
                      if (profile.createdAt != null)
                        Text(
                          '${s.memberSince} ${s.monthYear(profile.createdAt!)}',
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 13),
                        ),
                    ],
                  ),
                  if (profile.bio.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      profile.bio,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.9), height: 1.5),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        for (var i = 0; i < stats.length; i++) ...[
                          if (i > 0) Container(width: 1, height: 30, color: Colors.white.withValues(alpha: 0.2)),
                          Expanded(
                            child: Column(
                              children: [
                                CountUp(
                                  value: int.tryParse(stats[i].$2) ?? 0,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                Text(
                                  stats[i].$1,
                                  style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12.5),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (action != null) ...[const SizedBox(height: 14), action!],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Computer layout: a cover with the photo over its edge, then the numbers.
  Widget _card(BuildContext context) {
    final s = S.of(context);
    const looks = [
      (Icons.inventory_2_rounded, AppColors.primary),
      (Icons.handshake_rounded, Color(0xFF0E9F6E)),
      (Icons.favorite_rounded, AppColors.accent),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Column(
        children: [
          SectionCard(
            padding: EdgeInsets.zero,
            child: Stack(
              children: [
                const SizedBox(
                  height: 176,
                  width: double.infinity,
                  child: DecoratedBox(
                    decoration: BoxDecoration(gradient: AppColors.brandGradient),
                    child: ClipRect(child: DriftingBlobs()),
                  ),
                ),
                const PositionedDirectional(end: 40, top: 22, child: FloatingIcons(width: 320)),
                if (leading != null) PositionedDirectional(top: 12, start: 12, child: leading!),
                Padding(
                  padding: const EdgeInsets.fromLTRB(32, 108, 32, 26),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: softShadow(AppColors.primaryDark, 1.4),
                        ),
                        child: Avatar(profile: profile, size: 140, ring: true),
                      ),
                      const SizedBox(width: 22),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 78),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                profile.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, height: 1.3),
                              ),
                              Wrap(
                                spacing: 14,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  if (profile.city.isNotEmpty)
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.location_on_rounded, size: 17, color: AppColors.primary),
                                        const SizedBox(width: 3),
                                        Text(
                                          cityLabel(profile.city, s.ar),
                                          style: const TextStyle(fontWeight: FontWeight.w700),
                                        ),
                                      ],
                                    ),
                                  if (profile.createdAt != null)
                                    Text(
                                      '${s.memberSince} ${s.monthYear(profile.createdAt!)}',
                                      style: const TextStyle(color: AppColors.muted, fontSize: 13.5),
                                    ),
                                ],
                              ),
                              if (profile.bio.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(profile.bio, style: const TextStyle(height: 1.5)),
                                ),
                            ],
                          ),
                        ),
                      ),
                      if (action != null) ...[const SizedBox(width: 16), action!],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              for (final (i, (label, value)) in stats.indexed) ...[
                if (i > 0) const SizedBox(width: 16),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    decoration: BoxDecoration(
                      color: Color.alphaBlend(looks[i % 3].$2.withValues(alpha: 0.10), Colors.white),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Row(
                      children: [
                        Icon(looks[i % 3].$1, color: looks[i % 3].$2, size: 32),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CountUp(
                                value: int.tryParse(value) ?? 0,
                                style: TextStyle(
                                  color: looks[i % 3].$2,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w900,
                                  height: 1.15,
                                ),
                              ),
                              Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({required this.labels, required this.index, required this.onChanged});

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < labels.length; i++)
          GestureDetector(
            onTap: () => onChanged(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                gradient: i == index ? AppColors.actionGradient : null,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Text(
                labels[i],
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: i == index ? Colors.white : AppColors.muted,
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class _SettingTile extends StatelessWidget {
  const _SettingTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.onTap,
    this.trailing,
    this.danger = false,
  });

  final IconData icon;
  final Color color;
  final String title;
  final VoidCallback onTap;
  final Widget? trailing;
  final bool danger;

  @override
  Widget build(BuildContext context) => ListTile(
    onTap: onTap,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
    leading: Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
      child: Icon(icon, color: color, size: 21),
    ),
    title: Text(
      title,
      style: TextStyle(fontWeight: FontWeight.w700, color: danger ? AppColors.danger : AppColors.ink),
    ),
    trailing: trailing ?? Icon(Icons.chevron_right_rounded, color: AppColors.muted),
  );
}
