import 'package:flutter_test/flutter_test.dart';

import 'package:safenote/app.dart';

void main() {
  testWidgets('SafeNote app shell renders branding and navigation', (tester) async {
    await tester.pumpWidget(const SafeNoteApp());

    expect(find.text('SafeNote', findRichText: true), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Notes'), findsOneWidget);
    expect(find.text('Vault'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
  });
}
