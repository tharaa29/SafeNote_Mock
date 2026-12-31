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
import 'package:safenote/services/incident_service.dart';

void main() {
  testWidgets('SafeNote launches with splash screen logo and tagline', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const SafeNoteApp());

    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('SafeNote'), findsOneWidget);
    expect(find.text(SplashScreen.tagline), findsOneWidget);
  });

  testWidgets('First launch navigates onboarding -> login -> signup -> dashboard', (tester) async {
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

    final checkboxes = find.byType(Checkbox);
    await tester.ensureVisible(checkboxes.at(1));
    await tester.tap(checkboxes.at(1));
    await tester.pumpAndSettle();

    final submitBtn = find.widgetWithText(FilledButton, 'Create Account');
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    // Registered -> Main Dashboard Shell
    expect(find.byType(SignupScreen), findsNothing);
    expect(find.text('SafeNote', findRichText: true), findsOneWidget);
    expect(find.text('Total Incidents'), findsOneWidget);
    expect(find.text('Total'), findsOneWidget);
    expect(find.text('Pending'), findsWidgets);
    expect(find.text('Ongoing'), findsWidgets);
    expect(find.text('Resolved'), findsWidgets);
  });

  testWidgets('Dashboard displays accurate incident counts and filters by status', (tester) async {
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

    // Default seeded data: 6 total, 2 pending, 2 ongoing, 2 resolved
    expect(find.text('6'), findsWidgets);
    expect(find.text('2'), findsWidgets);
    expect(find.text('Total'), findsOneWidget);
    expect(find.text('Pending'), findsWidgets);
    expect(find.text('Ongoing'), findsWidgets);
    expect(find.text('Resolved'), findsWidgets);

    // Filter by Pending
    await tester.tap(find.text('Awaiting review'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -350));
    await tester.pumpAndSettle();
    expect(find.text('Pending Incidents'), findsOneWidget);
    expect(find.text('Suspicious login attempt flagged'), findsOneWidget);
  });

  testWidgets('IncidentCounts aggregates status totals accurately', (tester) async {
    final counts = IncidentCounts.fromList(IncidentService.defaultIncidents());
    expect(counts.total, 6);
    expect(counts.pending, 2);
    expect(counts.ongoing, 2);
    expect(counts.resolved, 2);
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
}
