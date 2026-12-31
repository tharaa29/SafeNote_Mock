import 'package:flutter_test/flutter_test.dart';

import 'package:safenote/app.dart';
import 'package:safenote/screens/splash_screen.dart';

void main() {
  testWidgets('SafeNote launches with splash screen logo and tagline', (tester) async {
    await tester.pumpWidget(const SafeNoteApp());

    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text('SafeNote'), findsOneWidget);
    expect(find.text(SplashScreen.tagline), findsOneWidget);
  });

  testWidgets('SafeNote transitions from splash screen to app shell', (tester) async {
    await tester.pumpWidget(const SafeNoteApp());

    // Advance past the splash timer and transition animation.
    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pumpAndSettle();

    expect(find.byType(SplashScreen), findsNothing);
    expect(find.text('SafeNote', findRichText: true), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Notes'), findsOneWidget);
    expect(find.text('Vault'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
  });
}
