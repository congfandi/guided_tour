import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guided_tutor/guided_tutor.dart';

GuidedTourLabels _labels() => GuidedTourLabels(
  next: 'Next',
  back: 'Back',
  skip: 'Skip',
  done: 'Done',
  counter: (p, t) => '$p of $t',
);

Future<void> _pump(WidgetTester tester) async {
  // Two frames: one for the layout the step just triggered, one for the
  // scroll-settle check the tour performs before measuring.
  await tester.pump();
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('walks a target-less welcome step, then a real target', (
    tester,
  ) async {
    final targetKey = GlobalKey();
    var closeResults = <bool>[];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            children: [
              Center(child: SizedBox(key: targetKey, width: 100, height: 100)),
              GuidedTour(
                steps: [
                  const GuidedTourStep(
                    title: 'Welcome',
                    body: 'This is the app.',
                  ),
                  GuidedTourStep(
                    targetKey: targetKey,
                    title: 'The box',
                    body: 'Here it is.',
                  ),
                ],
                labels: _labels(),
                onClose: ({required completed}) => closeResults.add(completed),
                reduceMotion: true,
              ),
            ],
          ),
        ),
      ),
    );
    await _pump(tester);

    expect(find.text('Welcome'), findsOneWidget);
    expect(find.text('1 of 2'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await _pump(tester);

    expect(find.text('The box'), findsOneWidget);
    expect(find.text('2 of 2'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);

    await tester.tap(find.text('Done'));
    await _pump(tester);

    expect(closeResults, [true]);
  });

  testWidgets(
    'skips a step whose target is absent and reports the shown count',
    (tester) async {
      final presentKey = GlobalKey();
      final absentKey = GlobalKey(); // never mounted anywhere

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                Center(child: SizedBox(key: presentKey, width: 50, height: 50)),
                GuidedTour(
                  steps: [
                    GuidedTourStep(
                      targetKey: absentKey,
                      title: 'Ghost',
                      body: 'Never shown.',
                    ),
                    GuidedTourStep(
                      targetKey: presentKey,
                      title: 'Real',
                      body: 'Shown.',
                    ),
                  ],
                  labels: _labels(),
                  onClose: ({required completed}) {},
                  reduceMotion: true,
                ),
              ],
            ),
          ),
        ),
      );
      await _pump(tester);

      // The absent step was skipped straight through on entry.
      expect(find.text('Ghost'), findsNothing);
      expect(find.text('Real'), findsOneWidget);
      expect(find.text('1 of 1'), findsOneWidget);
    },
  );

  testWidgets('skip closes with completed: false', (tester) async {
    var result = <bool>[];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GuidedTour(
            steps: const [GuidedTourStep(title: 'Only step', body: 'Body.')],
            labels: _labels(),
            onClose: ({required completed}) => result.add(completed),
            reduceMotion: true,
          ),
        ),
      ),
    );
    await _pump(tester);

    await tester.tap(find.text('Skip'));
    await _pump(tester);

    expect(result, [false]);
  });

  testWidgets('tapping the scrim advances the tour', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GuidedTour(
            steps: const [
              GuidedTourStep(title: 'One', body: 'First.'),
              GuidedTourStep(title: 'Two', body: 'Second.'),
            ],
            labels: _labels(),
            onClose: ({required completed}) {},
            reduceMotion: true,
          ),
        ),
      ),
    );
    await _pump(tester);
    expect(find.text('One'), findsOneWidget);

    // Tap somewhere on the scrim, away from the card's own controls.
    await tester.tapAt(const Offset(5, 5));
    await _pump(tester);

    expect(find.text('Two'), findsOneWidget);
  });

  testWidgets('TourAnchorScope.wrap is a no-op outside a scope', (
    tester,
  ) async {
    late Widget wrapped;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            wrapped = TourAnchorScope.wrap<int>(
              context,
              0,
              const Text('child'),
            );
            return wrapped;
          },
        ),
      ),
    );

    expect(wrapped, isA<Text>());
  });

  testWidgets('TourAnchorScope.wrap attaches the anchor key inside a scope', (
    tester,
  ) async {
    final anchors = TourAnchors<int>([0]);

    await tester.pumpWidget(
      MaterialApp(
        home: TourAnchorScope<int>(
          anchors: anchors,
          child: Builder(
            builder: (context) =>
                TourAnchorScope.wrap<int>(context, 0, const Text('child')),
          ),
        ),
      ),
    );

    expect(find.byKey(anchors[0]), findsOneWidget);
  });

  test('GuidedTourLabels.standard has English chrome and a "N/M" counter', () {
    const labels = GuidedTourLabels.standard();
    expect(labels.next, 'Next');
    expect(labels.back, 'Back');
    expect(labels.skip, 'Skip');
    expect(labels.done, 'Done');
    expect(labels.counter(1, 3), '1/3');
  });

  testWidgets('GuidedTour() defaults to GuidedTourLabels.standard', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GuidedTour(
            steps: const [GuidedTourStep(title: 'Only step', body: 'Body.')],
            onClose: ({required completed}) {},
            reduceMotion: true,
          ),
        ),
      ),
    );
    await _pump(tester);

    expect(find.text('Skip'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('1/1'), findsOneWidget);
  });

  testWidgets('GuidedTour.show inserts into the overlay with no Stack needed', (
    tester,
  ) async {
    var closeResults = <bool>[];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => GuidedTour.show(
                context: context,
                steps: const [
                  GuidedTourStep(title: 'One', body: 'First.'),
                  GuidedTourStep(title: 'Two', body: 'Second.'),
                ],
                reduceMotion: true,
                onClose: ({required completed}) => closeResults.add(completed),
              ),
              child: const Text('Start tour'),
            ),
          ),
        ),
      ),
    );

    // Nothing shown yet — show() hasn't been called.
    expect(find.text('One'), findsNothing);

    await tester.tap(find.text('Start tour'));
    await _pump(tester);

    expect(find.text('One'), findsOneWidget);
    expect(
      find.text('1/2'),
      findsOneWidget,
    ); // GuidedTourLabels.standard's counter

    await tester.tap(find.text('Next'));
    await _pump(tester);
    expect(find.text('Two'), findsOneWidget);

    await tester.tap(find.text('Done'));
    await _pump(tester);

    // The overlay entry removed itself — nothing left to find.
    expect(find.text('Two'), findsNothing);
    expect(closeResults, [true]);
  });
}
