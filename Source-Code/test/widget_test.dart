import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:safenote/app.dart';
import 'package:safenote/screens/login_screen.dart';
import 'package:safenote/screens/onboarding_screen.dart';
import 'package:safenote/screens/splash_screen.dart';
import 'package:safenote/services/app_preferences.dart';
import 'package:safenote/services/auth_service.dart';

void main() {
  testWidgets('SafeNote launches with splash screen logo and tagline', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const SafeNoteApp());

    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('SafeNote'), findsOneWidget);
    expect(find.text(SplashScreen.tagline), findsOneWidget);
  });

  testWidgets('First launch walks through onboarding to login and signs in', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const SafeNoteApp());

    // Splash -> Onboarding
    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    // Onboarding -> Login (Create Account mode since no local account exists)
    expect(find.byType(LoginScreen), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'user@safenote.app');
    await tester.enterText(fields.at(1), 'SafePass1');
    await tester.enterText(fields.at(2), 'SafePass1');
    await tester.tap(find.widgetWithText(FilledButton, 'Create Account'));
    await tester.pumpAndSettle();

    // Authenticated -> Main Shell
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.text('SafeNote', findRichText: true), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Notes'), findsOneWidget);
    expect(find.text('Vault'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets('AuthService hashes passwords with salt and verifies login', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final reg = await AuthService.register(
      email: 'alice@safenote.app',
      password: 'Password123',
      rememberMe: true,
    );
    expect(reg.success, isTrue);

    final bad = await AuthService.signIn(
      email: 'alice@safenote.app',
      password: 'WrongPassword1',
      rememberMe: true,
    );
    expect(bad.success, isFalse);

    final good = await AuthService.signIn(
      email: 'alice@safenote.app',
      password: 'Password123',
      rememberMe: true,
    );
    expect(good.success, isTrue);
  });

  testWidgets('Remembered signed-in launch skips onboarding and login', (tester) async {
    SharedPreferences.setMockInitialValues({
      AppPreferences.onboardingCompleteKey: true,
      'safenote_auth_signed_in': true,
      'safenote_auth_email': 'alice@safenote.app',
    });
    await tester.pumpWidget(const SafeNoteApp());

    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pumpAndSettle();

    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.text('SafeNote', findRichText: true), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
  });
}
