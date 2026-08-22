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
}
