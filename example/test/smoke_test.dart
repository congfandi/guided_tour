import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guided_tutor_example/main.dart';

void main() {
  testWidgets('home screen builds and the tour starts from the fab', (
    tester,
  ) async {
    await tester.pumpWidget(const DemoApp());
    await tester.pumpAndSettle();

    expect(find.text('guided_tutor example'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.school));
    await tester.pump();
    await tester.pump();
    await tester.pump();

    expect(find.text('Welcome'), findsOneWidget);
  });

  testWidgets(
    'the lite AppBar button starts the same tour via GuidedTour.show',
    (tester) async {
      await tester.pumpWidget(const DemoApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.flash_on));
      await tester.pump();
      await tester.pump();
      await tester.pump();

      expect(find.text('Welcome'), findsOneWidget);
      // Default English chrome from GuidedTourLabels.standard — the example
      // never builds its own labels for this button.
      expect(find.text('Skip'), findsOneWidget);
    },
  );
}
