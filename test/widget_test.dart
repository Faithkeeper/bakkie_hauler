import 'package:flutter_test/flutter_test.dart';
import 'package:bakkie_hauler/features/auth/presentation/role_selection_screen.dart';
import 'package:flutter/material.dart';

void main() {
  testWidgets('Role selection screen displays customer and driver options',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: RoleSelectionScreen()),
    );

    expect(find.text('How will you use Bakkie Hauler?'), findsOneWidget);
    expect(find.text('I Need to Move Goods'), findsOneWidget);
    expect(find.text('I Am a Bakkie Driver'), findsOneWidget);
  });
}