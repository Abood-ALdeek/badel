import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../main.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import 'auth_screen.dart';
import 'home_shell.dart';
import '../widgets/motion.dart';
import '../widgets/layout.dart';

/// Three welcome pages shown on the first launch.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pages = PageController();
  int _index = 0;

  void _finish({required bool login}) {
    context.settings.markOnboardingSeen();
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const HomeShell()));
    if (login) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AuthScreen()));
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final pages = [
      _PageData(Icons.swap_horizontal_circle_rounded, s.onb1Title, s.onb1Body, AppColors.primary, [
        Icons.smartphone_rounded,
        Icons.menu_book_rounded,
        Icons.sports_esports_rounded,
        Icons.checkroom_rounded,
      ]),
      _PageData(Icons.add_a_photo_rounded, s.onb2Title, s.onb2Body, AppColors.accent, [
        Icons.photo_library_rounded,
        Icons.edit_note_rounded,
        Icons.location_on_rounded,
        Icons.sell_rounded,
      ]),
      _PageData(Icons.forum_rounded, s.onb3Title, s.onb3Body, AppColors.coral, [
        Icons.chat_bubble_rounded,
        Icons.handshake_rounded,
        Icons.verified_rounded,
        Icons.favorite_rounded,
      ]),
    ];
    final last = _index == pages.length - 1;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                children: [
                  TextButton.icon(
                    onPressed: context.settings.toggleLanguage,
                    icon: const Icon(Icons.translate_rounded, size: 18),
                    label: Text(s.languageButton, style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  const Spacer(),
                  AnimatedOpacity(
                    opacity: last ? 0 : 1,
                    duration: const Duration(milliseconds: 200),
                    child: TextButton(
                      onPressed: last ? null : () => _finish(login: false),
                      child: Text(
                        s.skip,
                        style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: pages.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (context, i) => _Page(data: pages[i], active: i == _index),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < pages.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: i == _index ? 28 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _index ? pages[_index].color : AppColors.line,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                sidePad(context, max: 420, min: 24),
                26,
                sidePad(context, max: 420, min: 24),
                8,
              ),
              child: GradientButton(
                label: last ? s.getStarted : s.next,
                icon: last ? Icons.rocket_launch_rounded : null,
                onPressed: () => last
                    ? _finish(login: true)
                    : _pages.nextPage(duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic),
              ),
            ),
            SizedBox(
              height: 48,
              child: last
                  ? TextButton(
                      onPressed: () => _finish(login: false),
                      child: Text(
                        s.browseAsGuest,
                        style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700),
                      ),
                    )
                  : null,
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _PageData {
  const _PageData(this.icon, this.title, this.body, this.color, this.orbit);

  final IconData icon;
  final String title;
  final String body;
  final Color color;
  final List<IconData> orbit;
}

class _Page extends StatelessWidget {
  const _Page({required this.data, required this.active});

  final _PageData data;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final c = data.color;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: AnimatedScale(
                scale: active ? 1 : 0.8,
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOutBack,
                child: SizedBox.square(
                  dimension: 290,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 270,
                        height: 270,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(colors: [c.withValues(alpha: 0.16), c.withValues(alpha: 0.02)]),
                        ),
                      ),
                      Container(
                        width: 180,
                        height: 180,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: c.withValues(alpha: 0.10)),
                      ),
                      Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(38),
                          gradient: LinearGradient(
                            colors: [c, Color.lerp(c, Colors.white, 0.3)!],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          boxShadow: softShadow(c, 3),
                        ),
                        child: Icon(data.icon, color: Colors.white, size: 62),
                      ),
                      for (var i = 0; i < data.orbit.length; i++)
                        Align(
                          alignment: const [
                            Alignment(-0.82, -0.62),
                            Alignment(0.86, -0.42),
                            Alignment(-0.7, 0.78),
                            Alignment(0.74, 0.74),
                          ][i],
                          child: Floating(
                            distance: 5 + i * 1.5,
                            period: Duration(milliseconds: 2300 + i * 450),
                            child: Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(17),
                                boxShadow: softShadow(c, 1.4),
                              ),
                              child: Icon(data.orbit[i], color: c, size: 26),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Text(
            data.title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w900, height: 1.3),
          ),
          const SizedBox(height: 10),
          Text(
            data.body,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15.5, color: AppColors.muted, height: 1.7),
          ),
          const SizedBox(height: 26),
        ],
      ),
    );
  }
}
