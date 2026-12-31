import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:safenote/app.dart';
import 'package:safenote/screens/onboarding_screen.dart';
import 'package:safenote/screens/splash_screen.dart';
import 'package:safenote/services/app_preferences.dart';

void main() {
  testWidgets('SafeNote launches with splash screen logo and tagline', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const SafeNoteApp());

    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('SafeNote'), findsOneWidget);
    expect(find.text(SplashScreen.tagline), findsOneWidget);
  });

  testWidgets('First launch walks through onboarding into app shell', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const SafeNoteApp());

    // Advance past the splash screen into onboarding.
    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pumpAndSettle();

    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Get Started'), findsOneWidget);
    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.text('SafeNote', findRichText: true), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Notes'), findsOneWidget);
    expect(find.text('Vault'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets('Returning launch skips onboarding straight to app shell', (tester) async {
    SharedPreferences.setMockInitialValues({
      AppPreferences.onboardingCompleteKey: true,
    });
    await tester.pumpWidget(const SafeNoteApp());

    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pumpAndSettle();

    expect(find.byType(SplashScreen), findsNothing);
    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.text('SafeNote', findRichText: true), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
  });
}
