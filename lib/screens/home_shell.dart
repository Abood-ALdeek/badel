import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../main.dart';
import '../theme.dart';
import '../widgets/app_logo.dart';
import '../widgets/motion.dart';
import '../widgets/ui.dart';
import 'auth_screen.dart';
import 'chats_screen.dart';
import 'home_screen.dart';
import 'post_item_screen.dart';
import 'profile_screen.dart';
import 'saved_screen.dart';
import '../widgets/app_icons.dart';
import '../widgets/layout.dart';
import '../data/catalog.dart';
import '../widgets/fillers.dart';

/// Main screen with the bottom bar: Home, Saved, Post (+), Chats, Profile.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  Future<void> _post() async {
    if (!await requireLogin(context)) return;
    if (!mounted) return;
    await Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 450),
        reverseTransitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (_, _, _) => const PostItemScreen(),
        // The form rises from the + button.
        transitionsBuilder: (_, a, _, child) {
          final curve = CurvedAnimation(parent: a, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
          return FadeTransition(
            opacity: curve,
            child: ScaleTransition(
              alignment: Alignment.bottomCenter,
              scale: Tween(begin: 0.85, end: 1.0).animate(curve),
              child: child,
            ),
          );
        },
      ),
    );
  }

  /// Back button on the main screen: other tab -> Home; Home -> ask first.
  Future<void> _onBack() async {
    if (_tab != 0) {
      _select(0);
      return;
    }
    final leave = await showDialog<bool>(context: context, builder: (_) => const _ExitDialog());
    if (leave == true) await SystemNavigator.pop();
  }

  void _select(int i) {
    if (i == _tab) return;
    HapticFeedback.selectionClick();
    setState(() => _tab = i);
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final wide = isWide(context);
    return ListenableBuilder(
      listenable: repo,
      builder: (context, _) {
        final signedIn = repo.signedIn;
        Widget guard(Widget child) => signedIn ? child : const _LoginWall();
        final pages = [
          HomeScreen(onPost: _post),
          guard(SavedScreen(onPost: _post)),
          guard(const ChatsScreen()),
          guard(ProfileScreen(onPost: _post)),
        ];
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _onBack();
          },
          child: Scaffold(
            extendBody: true,
            // Every tab stays alive (keeps its scroll); the chosen one fades
            // and slides in softly.
            body: AnnotatedRegion<SystemUiOverlayStyle>(
              value: darkBars,
              child: Row(
                children: [
                  if (wide) _SideBar(index: _tab, unread: repo.unreadTotal, onTap: _select, onPost: _post),
                  Expanded(
                    // Keeps the tabs alive when the side menu comes or goes.
                    key: const ValueKey('tabs'),
                    child: Stack(
                      children: [for (var i = 0; i < pages.length; i++) _TabPage(active: i == _tab, child: pages[i])],
                    ),
                  ),
                ],
              ),
            ),
            bottomNavigationBar: wide
                ? null
                : _BottomBar(index: _tab, unread: repo.unreadTotal, onTap: _select, onPost: _post),
          ),
        );
      },
    );
  }
}

class _TabPage extends StatelessWidget {
  const _TabPage({required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !active,
    // The fade sits outside TickerMode so a hidden tab still finishes
    // fading out; only the tab's own animations pause.
    child: AnimatedOpacity(
      opacity: active ? 1 : 0,
      duration: Duration(milliseconds: active ? 320 : 140),
      curve: Curves.easeOut,
      child: AnimatedSlide(
        offset: active ? Offset.zero : const Offset(0, 0.02),
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
        child: HeroMode(
          enabled: active,
          child: TickerMode(enabled: active, child: child),
        ),
      ),
    ),
  );
}

/// "Leave Badel?" with a friendly wave; Stay is the main button.
class _ExitDialog extends StatelessWidget {
  const _ExitDialog();

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 36),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 26, 22, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PopIn(
              child: Container(
                width: 74,
                height: 74,
                decoration: BoxDecoration(
                  gradient: AppColors.warmGradient,
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: softShadow(AppColors.accent, 2.4),
                ),
                child: const Icon(Icons.waving_hand_rounded, color: Colors.white, size: 38),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              s.exitTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            Text(
              s.exitBody,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted, height: 1.6),
            ),
            const SizedBox(height: 20),
            GradientButton(
              label: s.exitStay,
              icon: Icons.favorite_rounded,
              shine: false,
              onPressed: () => Navigator.pop(context, false),
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => Navigator.pop(context, true),
                style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                child: Text(s.exitLeave, style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The four tabs: icon, filled icon, label, badge.
List<(IconData, IconData, String, int)> _navItems(S s, int unread) => [
  (AppIcons.home, AppIcons.homeOn, s.navHome, 0),
  (AppIcons.saved, AppIcons.savedOn, s.navSaved, 0),
  (AppIcons.chats, AppIcons.chatsOn, s.navChats, unread),
  (AppIcons.profile, AppIcons.profileOn, s.navProfile, 0),
];

/// Menu beside the content on computer-sized windows.
class _SideBar extends StatelessWidget {
  const _SideBar({required this.index, required this.unread, required this.onTap, required this.onPost});

  final int index;
  final int unread;
  final ValueChanged<int> onTap;
  final VoidCallback onPost;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final items = _navItems(s, unread);
    return Material(
      color: Colors.white,
      child: SafeArea(
        child: SizedBox(
          width: 232,
          child: CustomScrollView(
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 22, 16, 16),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Row(
                          children: [
                            const AppLogo(size: 40),
                            const SizedBox(width: 10),
                            Text(s.appName, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 26),
                      for (final (i, item) in items.indexed)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: ListTile(
                            selected: i == index,
                            selectedTileColor: AppColors.mint,
                            selectedColor: AppColors.primary,
                            iconColor: AppColors.muted,
                            textColor: AppColors.muted,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                            onTap: () => onTap(i),
                            leading: Icon(i == index ? item.$2 : item.$1, size: 24),
                            title: Text(
                              item.$3,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: i == index ? FontWeight.w800 : FontWeight.w600,
                              ),
                            ),
                            trailing: item.$4 > 0
                                ? Badge(
                                    backgroundColor: AppColors.coral,
                                    label: Text(item.$4 > 9 ? '9+' : '${item.$4}'),
                                  )
                                : null,
                          ),
                        ),
                      const SizedBox(height: 16),
                      GradientButton(label: s.postNow, icon: Icons.add_rounded, shine: false, onPressed: onPost),
                      const Spacer(),
                      if (MediaQuery.sizeOf(context).height >= 780) ...[const SizedBox(height: 16), const SafetyCard()],
                      const SizedBox(height: 16),
                      _SideAccount(onTap: () => onTap(3)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Who is signed in, at the bottom of the side menu (or a log-in button).
class _SideAccount extends StatelessWidget {
  const _SideAccount({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final me = context.repo.me;
    if (me == null) {
      return SizedBox(
        width: double.infinity,
        height: 48,
        child: OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AuthScreen())),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: AppColors.line, width: 1.4),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          icon: const Icon(Icons.login_rounded, size: 20),
          label: Text(s.login, style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
      );
    }
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(18)),
        child: Row(
          children: [
            Avatar(profile: me, size: 42),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    me.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                  ),
                  if (me.city.isNotEmpty)
                    Text(
                      cityLabel(me.city, s.ar),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.muted, fontSize: 12),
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

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.index, required this.unread, required this.onTap, required this.onPost});

  final int index;
  final int unread;
  final ValueChanged<int> onTap;
  final VoidCallback onPost;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    final side = sidePad(context, max: 560, min: 14);
    final items = _navItems(s, unread);
    Widget nav(int i) => _NavItem(
      icon: items[i].$1,
      active: items[i].$2,
      label: items[i].$3,
      badge: items[i].$4,
      selected: index == i,
      onTap: () => onTap(i),
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(side, 0, side, bottom + 10),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryDark.withValues(alpha: 0.14),
              blurRadius: 30,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              height: 72,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.86),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
              ),
              child: Row(
                children: [
                  nav(0),
                  nav(1),
                  Expanded(
                    child: Center(child: _PostButton(onTap: onPost)),
                  ),
                  nav(2),
                  nav(3),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The big + in the middle: warm gradient with a soft breathing glow.
class _PostButton extends StatefulWidget {
  const _PostButton({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_PostButton> createState() => _PostButtonState();
}

class _PostButtonState extends State<_PostButton> with SingleTickerProviderStateMixin {
  late final _glow = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))
    ..repeat(reverse: true);
  double _turns = 0;

  @override
  void dispose() {
    _glow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Pressable(
    scale: 0.88,
    onTap: () {
      setState(() => _turns += 0.25);
      widget.onTap();
    },
    child: AnimatedBuilder(
      animation: _glow,
      builder: (context, child) => Container(
        width: 54,
        height: 54,
        decoration: BoxDecoration(
          gradient: AppColors.warmGradient,
          borderRadius: BorderRadius.circular(19),
          boxShadow: [
            BoxShadow(
              color: AppColors.coral.withValues(alpha: 0.25 + 0.2 * _glow.value),
              blurRadius: 12 + 10 * _glow.value,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: child,
      ),
      child: AnimatedRotation(
        turns: _turns,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutBack,
        child: const Icon(Icons.add_rounded, color: Colors.white, size: 32),
      ),
    ),
  );
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.active,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final IconData active;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.navIdle;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Badge(
              isLabelVisible: badge > 0,
              backgroundColor: AppColors.coral,
              label: Text(
                badge > 9 ? '9+' : '$badge',
                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800),
              ),
              child: TweenAnimationBuilder<double>(
                // Re-runs whenever [selected] changes: a small hop.
                key: ValueKey(selected),
                tween: Tween(begin: selected ? 0.7 : 1.0, end: 1.0),
                duration: const Duration(milliseconds: 550),
                curve: Curves.elasticOut,
                builder: (context, v, child) => Transform.scale(scale: v, child: child),
                // A soft pill lights up behind the chosen tab, and the outline
                // icon cross-fades into the filled one.
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutCubic,
                  padding: EdgeInsets.symmetric(horizontal: selected ? 16 : 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.mint : Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    transitionBuilder: (child, a) => FadeTransition(
                      opacity: a,
                      child: ScaleTransition(scale: Tween(begin: 0.6, end: 1.0).animate(a), child: child),
                    ),
                    child: Icon(selected ? active : icon, key: ValueKey(selected), color: color, size: 25),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: color,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shown in tabs that need an account.
class _LoginWall extends StatelessWidget {
  const _LoginWall();

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return SafeArea(
      child: Center(
        child: EmptyState(
          icon: Icons.lock_person_rounded,
          title: s.loginRequiredTitle,
          body: s.loginRequiredBody,
          action: s.login,
          onAction: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AuthScreen())),
        ),
      ),
    );
  }
}
