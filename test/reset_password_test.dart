import 'package:badel/data/demo_repository.dart';
import 'package:badel/data/repository.dart';
import 'package:badel/main.dart';
import 'package:badel/screens/new_password_screen.dart';
import 'package:badel/screens/verify_code_screen.dart';
import 'package:badel/settings.dart';
import 'package:badel/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Like the real server: a code works once, and the old password is refused.
class _Server extends DemoRepository {
  var codeUses = 0;
  var signedOut = false;
  String? saved;

  @override
  Future<void> verifyResetCode({required String email, required String code}) async {
    if (code != '123456' || codeUses > 0) throw const AppException('bad_code');
    codeUses++;
  }

  @override
  Future<void> setNewPassword(String password) async {
    if (password == 'oldpass') throw const AppException('same_password');
    saved = password;
  }

  @override
  Future<void> signOut() async => signedOut = true;
}

void main() {
  late _Server server;
  bool? result;

  Future<void> open(WidgetTester tester) async {
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    final settings = AppSettings(await SharedPreferences.getInstance(), initialLanguage: 'en', initialCountry: 'JO');
    server = _Server();
    result = null;
    await tester.pumpWidget(
      AppScope(
        settings: settings,
        repo: server,
        child: MaterialApp(
          theme: buildTheme(),
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async => result = await Navigator.of(context)
                  .push<bool>(MaterialPageRoute(builder: (_) => const VerifyCodeScreen(email: 'a@b.co', reset: true))),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await _wait(tester);
  }

  testWidgets('a refused password can be changed without a new code', (tester) async {
    await open(tester);
    await tester.enterText(find.byType(TextField), '999999');
    await _wait(tester);
    expect(find.textContaining('wrong or has expired'), findsOneWidget);
    expect(find.byType(NewPasswordScreen), findsNothing);

    await tester.enterText(find.byType(TextField), '123456');
    await _wait(tester);
    expect(find.byType(NewPasswordScreen), findsOneWidget);

    for (final (password, message) in [('123', 'At least 6'), ('oldpass', 'already your password')]) {
      await tester.enterText(find.byType(TextField), password);
      await tester.tap(find.text('Save new password'));
      await _wait(tester);
      expect(find.textContaining(message), findsOneWidget);
    }
    await tester.enterText(find.byType(TextField), 'newpass');
    await tester.tap(find.text('Save new password'));
    await _wait(tester);
    expect((server.saved, server.codeUses, server.signedOut, result), ('newpass', 1, false, true));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('leaving without a new password signs out again', (tester) async {
    await open(tester);
    await tester.enterText(find.byType(TextField), '123456');
    await _wait(tester);
    await tester.tap(find.byType(BackButtonIcon).last);
    await _wait(tester);
    expect((server.saved, server.signedOut, result), (null, true, false));
    await tester.pumpWidget(const SizedBox());
  });
}

/// The pages have endless animations, so pumpAndSettle would never finish.
Future<void> _wait(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}
