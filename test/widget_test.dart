import 'package:flutter_test/flutter_test.dart';
import 'package:bakkie_hauler/main.dart';

void main() {
  testWidgets('Onboarding screen smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const BakkieHaulerApp());

    // Verify that our onboarding screen displays the primary title.
    expect(find.text('Move Goods On Demand'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
  });
}