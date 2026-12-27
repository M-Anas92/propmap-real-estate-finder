import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:propmap/theme/app_motion.dart';
import 'package:propmap/theme/app_theme.dart';
import 'package:propmap/widgets/animations.dart';

Widget _wrap(Widget child, {bool disableAnimations = false}) {
  return MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: disableAnimations),
      child: Scaffold(body: Center(child: child)),
    ),
  );
}

double _opacityOf(WidgetTester tester) => tester
    .widget<Opacity>(
      find.descendant(
        of: find.byType(FadeSlideIn),
        matching: find.byType(Opacity),
      ),
    )
    .opacity;

void main() {
  testWidgets('FadeSlideIn starts hidden and ends fully visible', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(const FadeSlideIn(child: Text('Hello'))));
    expect(_opacityOf(tester), 0);

    await tester.pumpAndSettle();
    expect(_opacityOf(tester), 1);
    expect(find.text('Hello'), findsOneWidget);
  });

  testWidgets('FadeSlideIn waits longer for later list items', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const Column(
          children: [
            FadeSlideIn(child: Text('first')),
            FadeSlideIn(index: 5, child: Text('sixth')),
          ],
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    final opacities = tester
        .widgetList<Opacity>(find.byType(Opacity))
        .map((o) => o.opacity)
        .toList();
    expect(opacities[0], greaterThan(opacities[1]));
    await tester.pumpAndSettle();
  });

  testWidgets('FadeSlideIn skips the animation when animations are off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(const FadeSlideIn(child: Text('Hi')), disableAnimations: true),
    );
    expect(_opacityOf(tester), 1);
  });

  testWidgets('PressableScale shrinks while pressed and returns after', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _wrap(
        PressableScale(
          child: ElevatedButton(
            onPressed: () => taps++,
            child: const Text('Press'),
          ),
        ),
      ),
    );
    double scale() =>
        tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale;

    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Press')),
    );
    await tester.pump();
    expect(scale(), lessThan(1));

    await gesture.up();
    await tester.pumpAndSettle();
    expect(scale(), 1);
    expect(taps, 1, reason: 'the button inside still receives the tap');
  });

  test('app theme uses the premium page transition on Android', () {
    final builder =
        AppTheme.light.pageTransitionsTheme.builders[TargetPlatform.android];
    expect(builder, isA<PremiumPageTransitionsBuilder>());
  });
}
