import 'package:material_ui/material_ui.dart';

import '../data/repository.dart';
import '../l10n/strings.dart';
import '../main.dart';
import '../theme.dart';
import '../widgets/app_logo.dart';
import '../widgets/motion.dart';
import '../widgets/ui.dart';
import '../widgets/geo_pickers.dart';
import 'verify_code_screen.dart';
import '../widgets/layout.dart';

/// Log in or create an account. Closes itself after success.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, this.startWithSignup = false});

  final bool startWithSignup;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  late bool _signup = widget.startWithSignup;
  String? _city;
  bool _busy = false;
  bool _hidePassword = true;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  static final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    if (!_form.currentState!.validate()) return;
    final s = S.of(context);
    final repo = context.repo;
    setState(() => _busy = true);
    try {
      if (_signup) {
        final needsConfirm = await repo.signUp(
          name: _name.text,
          email: _email.text,
          password: _password.text,
          city: _city!,
        );
        if (needsConfirm) {
          if (!mounted) return;
          setState(() => _busy = false);
          await _confirmWithCode();
          return;
        }
      } else {
        await repo.signIn(email: _email.text, password: _password.text);
      }
      if (mounted) Navigator.of(context).pop();
    } on AppException catch (e) {
      if (!mounted) return;
      if (e.code == 'confirm_email') {
        // Account exists but was never confirmed: send a code and ask for it.
        setState(() => _busy = false);
        await _confirmWithCode(sendNow: true);
        return;
      }
      setState(() => _error = s.error(e.code));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Opens the code screen; closes this screen too once confirmed.
  Future<void> _confirmWithCode({bool sendNow = false}) async {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => VerifyCodeScreen(email: _email.text.trim(), sendNow: sendNow),
      ),
    );
    if (ok == true && mounted) Navigator.of(context).pop();
  }

  Future<void> _forgot() async {
    final s = S.of(context);
    if (!_emailRe.hasMatch(_email.text.trim())) {
      setState(() => _error = s.enterEmailFirst);
      return;
    }
    try {
      await context.repo.resetPassword(_email.text);
      if (!mounted) return;
      final ok = await Navigator.of(context)
          .push<bool>(MaterialPageRoute(builder: (_) => VerifyCodeScreen(email: _email.text.trim(), reset: true)));
      if (ok == true && mounted) {
        showSnack(context, s.passwordChanged, icon: Icons.check_circle_rounded);
        Navigator.of(context).pop();
      }
    } on AppException catch (e) {
      if (mounted) setState(() => _error = s.error(e.code));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final top = MediaQuery.paddingOf(context).top;
    final side = sidePad(context, max: 440, min: 24);
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          SingleChildScrollView(
            child: Column(
              children: [
                // Brand header.
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.fromLTRB(20, top + 8, 20, 46),
                  decoration: const BoxDecoration(
                    gradient: AppColors.brandGradient,
                    borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          if (Navigator.of(context).canPop())
                            IconButton(
                              onPressed: () => Navigator.of(context).pop(),
                              icon: const Icon(Icons.close_rounded, color: Colors.white),
                            ),
                          const Spacer(),
                          TextButton.icon(
                            onPressed: context.settings.toggleLanguage,
                            style: TextButton.styleFrom(foregroundColor: Colors.white),
                            icon: const Icon(Icons.translate_rounded, size: 18),
                            label: Text(s.languageButton, style: const TextStyle(fontWeight: FontWeight.w700)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: const Floating(distance: 6, child: AppLogo(size: 78)),
                      ),
                      const SizedBox(height: 16),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: Column(
                          key: ValueKey(_signup),
                          children: [
                            Text(
                              _signup ? s.joinTitle : s.welcomeBack,
                              style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _signup ? s.joinSubtitle : s.loginSubtitle,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 14, height: 1.5),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                // Login / sign-up switch.
                Transform.translate(
                  offset: const Offset(0, -24),
                  child: Container(
                    margin: EdgeInsets.symmetric(horizontal: side),
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: softShadow(AppColors.primaryDark, 1.4),
                    ),
                    child: Row(
                      children: [
                        _Tab(
                          label: s.login,
                          selected: !_signup,
                          onTap: () => setState(() {
                            _signup = false;
                            _error = null;
                          }),
                        ),
                        _Tab(
                          label: s.signup,
                          selected: _signup,
                          onTap: () => setState(() {
                            _signup = true;
                            _error = null;
                          }),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(side, 0, side, 24),
                  child: Form(
                    key: _form,
                    child: AnimatedSize(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topCenter,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_signup) ...[
                            _Label(s.fullName),
                            TextFormField(
                              controller: _name,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(prefixIcon: Icon(Icons.person_outline_rounded)),
                              validator: (v) => (v ?? '').trim().length < 2 ? s.shortName : null,
                            ),
                            const SizedBox(height: 14),
                          ],
                          _Label(s.email),
                          TextFormField(
                            controller: _email,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.email],
                            textDirection: TextDirection.ltr,
                            decoration: const InputDecoration(
                              prefixIcon: Icon(Icons.alternate_email_rounded),
                              hintText: 'name@example.com',
                            ),
                            validator: (v) => _emailRe.hasMatch((v ?? '').trim()) ? null : s.badEmail,
                          ),
                          const SizedBox(height: 14),
                          _Label(s.password),
                          TextFormField(
                            controller: _password,
                            obscureText: _hidePassword,
                            textDirection: TextDirection.ltr,
                            textInputAction: _signup ? TextInputAction.next : TextInputAction.done,
                            autofillHints: [_signup ? AutofillHints.newPassword : AutofillHints.password],
                            onFieldSubmitted: (_) => _signup ? null : _submit(),
                            decoration: InputDecoration(
                              prefixIcon: const Icon(Icons.lock_outline_rounded),
                              suffixIcon: IconButton(
                                onPressed: () => setState(() => _hidePassword = !_hidePassword),
                                icon: Icon(_hidePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                              ),
                            ),
                            validator: (v) => (v ?? '').length < 6 ? s.shortPassword : null,
                          ),
                          if (_signup) ...[
                            const SizedBox(height: 14),
                            _Label(s.country),
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: CountryButton(
                                code: context.settings.country,
                                onChanged: (c) => setState(() {
                                  if (c.code != context.settings.country) _city = null;
                                  context.settings.setCountry(c.code);
                                }),
                              ),
                            ),
                            const SizedBox(height: 14),
                            _Label(s.city),
                            CityField(
                              key: ValueKey('city-${context.settings.country}'),
                              country: context.settings.country,
                              initialValue: _city,
                              onChanged: (v) => setState(() => _city = v),
                              validator: (v) => (v ?? '').isEmpty ? s.chooseCity : null,
                            ),
                          ] else
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: TextButton(
                                onPressed: _forgot,
                                child: Text(s.forgotPassword, style: const TextStyle(fontWeight: FontWeight.w700)),
                              ),
                            ),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            child: _error == null
                                ? const SizedBox(height: 12)
                                : Container(
                                    margin: const EdgeInsets.only(top: 12),
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: AppColors.danger.withValues(alpha: 0.08),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.error_outline_rounded, color: AppColors.danger, size: 20),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            _error!,
                                            style: const TextStyle(
                                              color: AppColors.danger,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                          ),
                          const SizedBox(height: 16),
                          GradientButton(label: _signup ? s.signup : s.login, loading: _busy, onPressed: _submit),
                          const SizedBox(height: 14),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _signup ? s.haveAccount : s.noAccount,
                                style: const TextStyle(color: AppColors.muted),
                              ),
                              TextButton(
                                onPressed: () => setState(() {
                                  _signup = !_signup;
                                  _error = null;
                                }),
                                child: Text(
                                  _signup ? s.login : s.signup,
                                  style: const TextStyle(fontWeight: FontWeight.w800),
                                ),
                              ),
                            ],
                          ),
                          if (_signup)
                            Text(
                              s.terms,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 12, color: AppColors.muted, height: 1.5),
                            ),
                          if (context.repo.isDemo) ...[
                            const SizedBox(height: 12),
                            Text(
                              '🧪 ${s.demoBanner}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.accent,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const StatusBarStrip(),
        ],
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: selected ? AppColors.actionGradient : null,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: TextStyle(fontWeight: FontWeight.w800, color: selected ? Colors.white : AppColors.muted),
        ),
      ),
    ),
  );
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(start: 4, bottom: 6),
    child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
  );
}
