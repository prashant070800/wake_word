import 'package:flutter_test/flutter_test.dart';
import 'package:wake_word/main.dart';

void main() {
  testWidgets('Smoke test WakeWordApp launches', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const WakeWordApp());

    // Verify that the title appears.
    expect(find.text('Wake Word Trigger'), findsOneWidget);
  });
}
