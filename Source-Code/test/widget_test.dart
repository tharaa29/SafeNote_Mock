import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:safenote/app.dart';
import 'package:safenote/screens/login_screen.dart';
import 'package:safenote/screens/onboarding_screen.dart';
import 'package:safenote/screens/signup_screen.dart';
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

  testWidgets('First launch navigates onboarding -> login -> signup -> app shell', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const SafeNoteApp());

    // Splash -> Onboarding
    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    // Onboarding -> Login -> Signup
    expect(find.byType(LoginScreen), findsOneWidget);
    await tester.tap(find.text('Create an account'));
    await tester.pumpAndSettle();

    expect(find.byType(SignupScreen), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Aarav Kumar');
    await tester.enterText(fields.at(1), 'aarav_notes');
    await tester.enterText(fields.at(2), 'aarav@safenote.app');
    await tester.enterText(fields.at(3), '+91 9876543210');
    await tester.enterText(fields.at(4), 'SafePass1!');
    await tester.enterText(fields.at(5), 'SafePass1!');

    // Accept Terms checkbox (2nd checkbox on SignupScreen)
    final checkboxes = find.byType(Checkbox);
    await tester.ensureVisible(checkboxes.at(1));
    await tester.tap(checkboxes.at(1));
    await tester.pumpAndSettle();

    final submitBtn = find.widgetWithText(FilledButton, 'Create Account');
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    // Registered -> Main Shell
    expect(find.byType(SignupScreen), findsNothing);
    expect(find.text('SafeNote', findRichText: true), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Notes'), findsOneWidget);
    expect(find.text('Vault'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets('AuthService saves user profile and verifies hashed password', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final reg = await AuthService.register(
      email: 'alice@safenote.app',
      password: 'Password123',
      rememberMe: true,
      fullName: 'Alice Smith',
      username: 'alice_s',
      phone: '+1 555 123 4567',
    );
    expect(reg.success, isTrue);

    final profile = await AuthService.getUserProfile();
    expect(profile?.fullName, 'Alice Smith');
    expect(profile?.username, 'alice_s');
    expect(profile?.email, 'alice@safenote.app');
    expect(profile?.phone, '+1 555 123 4567');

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

  testWidgets('Remembered signed-in launch skips onboarding, login, and signup', (tester) async {
    SharedPreferences.setMockInitialValues({
      AppPreferences.onboardingCompleteKey: true,
      'safenote_auth_signed_in': true,
      'safenote_auth_email': 'alice@safenote.app',
      'safenote_auth_full_name': 'Alice Smith',
      'safenote_auth_username': 'alice_s',
    });
    await tester.pumpWidget(const SafeNoteApp());

    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pumpAndSettle();

    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.byType(SignupScreen), findsNothing);
    expect(find.text('SafeNote', findRichText: true), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
  });
}
