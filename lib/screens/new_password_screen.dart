import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/repository.dart';
import '../l10n/strings.dart';
import '../main.dart';
import '../theme.dart';
import '../widgets/layout.dart';
import '../widgets/motion.dart';
import '../widgets/ui.dart';

/// Second step of a password reset, after the emailed code was accepted.
/// Pops with true once the new password is saved.
class NewPasswordScreen extends StatefulWidget {
  const NewPasswordScreen({super.key});

  @override
  State<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends State<NewPasswordScreen> {
  final _password = TextEditingController();
  bool _hide = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    final s = S.of(context);
    if (_password.text.length < 6) {
      setState(() => _error = s.shortPassword);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.repo.setNewPassword(_password.text);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      Navigator.of(context).pop(true);
    } on AppException catch (e) {
      // The code stays accepted, so another password can be tried right away.
      if (mounted) {
        setState(() {
          _error = s.error(e.code);
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final top = MediaQuery.paddingOf(context).top;
    final side = sidePad(context, max: 440, min: 24);
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Stack(
          children: [
            SingleChildScrollView(
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.fromLTRB(12, top + 4, 12, 36),
                    decoration: const BoxDecoration(
                      gradient: AppColors.brandGradient,
                      borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
                    ),
                    child: Column(
                      children: [
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: IconButton(
                            onPressed: _busy ? null : () => Navigator.of(context).pop(false),
                            icon: const BackButtonIcon(),
                            color: Colors.white,
                          ),
                        ),
                        PopIn(
                          child: Floating(
                            distance: 6,
                            child: Container(
                              width: 96,
                              height: 96,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(32),
                              ),
                              child: const Icon(Icons.lock_reset_rounded, color: Colors.white, size: 54),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          s.newPasswordTitle,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          s.newPasswordBody,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 14, height: 1.5),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(side, 30, side, 24),
                    child: Column(
                      children: [
                        TextField(
                          controller: _password,
                          autofocus: true,
                          obscureText: _hide,
                          textDirection: TextDirection.ltr,
                          autofillHints: const [AutofillHints.newPassword],
                          decoration: InputDecoration(
                            hintText: s.newPassword,
                            errorText: _error,
                            errorMaxLines: 3,
                            prefixIcon: const Icon(Icons.lock_outline_rounded),
                            suffixIcon: IconButton(
                              onPressed: () => setState(() => _hide = !_hide),
                              icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                            ),
                          ),
                          onChanged: (_) {
                            if (_error != null) setState(() => _error = null);
                          },
                          onSubmitted: (_) => _save(),
                        ),
                        const SizedBox(height: 20),
                        GradientButton(
                          label: s.saveNewPassword,
                          icon: Icons.check_circle_rounded,
                          loading: _busy,
                          onPressed: _save,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const StatusBarStrip(),
          ],
        ),
      ),
    );
  }
}
