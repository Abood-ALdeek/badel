import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/repository.dart';
import '../l10n/strings.dart';
import '../main.dart';
import '../theme.dart';
import '../widgets/motion.dart';
import '../widgets/ui.dart';
import '../widgets/layout.dart';

/// "Type the 6-digit code we emailed you". Pops with true once the account is
/// confirmed and signed in.
class VerifyCodeScreen extends StatefulWidget {
  const VerifyCodeScreen({super.key, required this.email, this.sendNow = false, this.reset = false});

  /// Password reset: also asks for the new password.
  final bool reset;

  final String email;

  /// Send a fresh code when the screen opens (used after a login attempt on
  /// an account that was never confirmed).
  final bool sendNow;

  static const length = 6;

  @override
  State<VerifyCodeScreen> createState() => _VerifyCodeScreenState();
}

class _VerifyCodeScreenState extends State<VerifyCodeScreen> with WidgetsBindingObserver {
  final _code = TextEditingController();
  final _focus = FocusNode();
  final _password = TextEditingController();
  bool _hide = true;
  bool _busy = false;
  String? _error;
  int _wait = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startWait();
    if (widget.sendNow) WidgetsBinding.instance.addPostFrameCallback((_) => _resend(quiet: true));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Back from the email app with the code copied: fill it in by itself.
    if (state == AppLifecycleState.resumed && _code.text.isEmpty) _paste(quiet: true);
  }

  /// Takes the first 6-digit number from the clipboard (works even if the
  /// whole email text was copied).
  Future<void> _paste({bool quiet = false}) async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    final match = RegExp(r'(?<!\d)\d{6}(?!\d)').firstMatch(_toWestern(data?.text ?? ''));
    if (match == null) {
      if (!quiet) showSnack(context, S.of(context).noCodeCopied, icon: Icons.content_paste_off_rounded);
      return;
    }
    _code.text = match.group(0)!;
    setState(() => _error = null);
    _verify();
  }

  /// Arabic-Indic digits (٠-٩) to 0-9.
  static String _toWestern(String s) =>
      s.replaceAllMapped(RegExp('[٠-٩]'), (m) => '${m.group(0)!.codeUnitAt(0) - 0x0660}');

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _code.dispose();
    _password.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _startWait() {
    _timer?.cancel();
    setState(() => _wait = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _wait--);
      if (_wait <= 0) t.cancel();
    });
  }

  Future<void> _verify() async {
    final code = _code.text.trim();
    if (code.length != VerifyCodeScreen.length || _busy) return;
    if (widget.reset && _password.text.length < 6) {
      setState(() => _error = S.of(context).shortPassword);
      return;
    }
    final s = S.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (widget.reset) {
        await context.repo.resetPasswordWithCode(email: widget.email, code: code, password: _password.text);
      } else {
        await context.repo.verifySignupCode(email: widget.email, code: code);
      }
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      Navigator.of(context).pop(true);
    } on AppException catch (e) {
      if (!mounted) return;
      HapticFeedback.heavyImpact();
      setState(() {
        _error = s.error(e.code);
        _code.clear();
      });
      _focus.requestFocus();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend({bool quiet = false}) async {
    final s = S.of(context);
    try {
      widget.reset ? await context.repo.resetPassword(widget.email) : await context.repo.resendSignupCode(widget.email);
      if (!mounted) return;
      _startWait();
      if (!quiet) showSnack(context, s.codeResent, icon: Icons.mark_email_read_rounded);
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
                          onPressed: () => Navigator.of(context).pop(false),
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
                            child: const Icon(Icons.mark_email_unread_rounded, color: Colors.white, size: 52),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        widget.reset ? s.resetTitle : s.verifyTitle,
                        style: const TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        widget.reset ? s.resetBody : s.verifyBody,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 14, height: 1.5),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.email,
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(side, 30, side, 24),
                  child: Column(
                    children: [
                      _CodeBoxes(
                        controller: _code,
                        focus: _focus,
                        error: _error != null,
                        onChanged: (v) {
                          if (_error != null) setState(() => _error = null);
                          if (v.length == VerifyCodeScreen.length && !widget.reset) _verify();
                        },
                      ),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 200),
                        child: _error == null
                            ? const SizedBox(height: 22)
                            : Padding(
                                padding: const EdgeInsets.only(top: 14),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.error_outline_rounded, color: AppColors.danger, size: 19),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        _error!,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w700),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                      ),
                      const SizedBox(height: 4),
                      TextButton.icon(
                        onPressed: _busy ? null : _paste,
                        style: TextButton.styleFrom(
                          backgroundColor: AppColors.mint,
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        icon: const Icon(Icons.content_paste_rounded, size: 19),
                        label: Text(S.of(context).pasteCode, style: const TextStyle(fontWeight: FontWeight.w800)),
                      ),
                      if (widget.reset) ...[
                        const SizedBox(height: 18),
                        TextField(
                          controller: _password,
                          obscureText: _hide,
                          textDirection: TextDirection.ltr,
                          autofillHints: const [AutofillHints.newPassword],
                          decoration: InputDecoration(
                            hintText: s.newPassword,
                            prefixIcon: const Icon(Icons.lock_outline_rounded),
                            suffixIcon: IconButton(
                              onPressed: () => setState(() => _hide = !_hide),
                              icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                            ),
                          ),
                          onSubmitted: (_) => _verify(),
                        ),
                      ],
                      const SizedBox(height: 18),
                      ListenableBuilder(
                        listenable: _code,
                        builder: (context, _) => GradientButton(
                          label: widget.reset ? s.saveNewPassword : s.verifyButton,
                          icon: Icons.verified_rounded,
                          loading: _busy,
                          onPressed: _code.text.length == VerifyCodeScreen.length ? _verify : null,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(s.noCode, style: const TextStyle(color: AppColors.muted)),
                      TextButton.icon(
                        onPressed: _wait > 0 ? null : _resend,
                        icon: const Icon(Icons.refresh_rounded, size: 19),
                        label: Text(
                          _wait > 0 ? s.resendIn(_wait) : s.resendCode,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        s.checkSpam,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12.5, color: AppColors.muted, height: 1.6),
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
    );
  }
}

/// Six boxes drawn over one hidden text field, so typing, deleting and
/// pasting a whole code all just work.
class _CodeBoxes extends StatelessWidget {
  const _CodeBoxes({required this.controller, required this.focus, required this.onChanged, required this.error});

  final TextEditingController controller;
  final FocusNode focus;
  final ValueChanged<String> onChanged;
  final bool error;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        children: [
          // The real input: invisible but focused, takes digits only.
          Positioned.fill(
            child: Opacity(
              opacity: 0,
              child: TextField(
                controller: controller,
                focusNode: focus,
                autofocus: true,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                maxLength: VerifyCodeScreen.length,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: onChanged,
                showCursor: false,
                enableInteractiveSelection: true,
                decoration: const InputDecoration(counterText: '', border: InputBorder.none),
              ),
            ),
          ),
          IgnorePointer(
            child: ListenableBuilder(
              listenable: Listenable.merge([controller, focus]),
              builder: (context, _) {
                final text = controller.text;
                return Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < VerifyCodeScreen.length; i++) ...[
                      if (i > 0) SizedBox(width: i == 3 ? 12 : 6),
                      _Box(
                        digit: i < text.length ? text[i] : '',
                        active: focus.hasFocus && i == text.length.clamp(0, VerifyCodeScreen.length - 1),
                        error: error,
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({required this.digit, required this.active, required this.error});

  final String digit;
  final bool active;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final filled = digit.isNotEmpty;
    final color = error
        ? AppColors.danger
        : active
        ? AppColors.primary
        : filled
        ? AppColors.primaryLight
        : AppColors.line;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      width: 42,
      height: 56,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: filled ? AppColors.mint : AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color, width: active || error ? 2 : 1.4),
        boxShadow: active ? softShadow(AppColors.primary, 1) : null,
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 160),
        transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
        child: Text(
          digit,
          key: ValueKey(digit),
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: AppColors.primaryDark),
        ),
      ),
    );
  }
}
