import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:solo_levelling/shared/widgets/slide_to_complete.dart';

void main() {
  testWidgets('slides the target thumb to complete', (tester) async {
    var completionCount = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 340,
              child: SlideToComplete(onComplete: () async => completionCount++),
            ),
          ),
        ),
      ),
    );

    final slider = find.byKey(
      const ValueKey<String>('slide-to-complete-slider'),
    );
    final sliderTheme = tester.widget<SliderTheme>(
      find.ancestor(of: slider, matching: find.byType(SliderTheme)),
    );
    expect(tester.widget<Slider>(slider).padding, EdgeInsets.zero);
    expect(sliderTheme.data.thumbShape, isNot(isA<RoundSliderThumbShape>()));
    expect(
      sliderTheme.data.trackShape.runtimeType.toString(),
      contains('HolographicSliderTrackShape'),
    );

    await tester.drag(slider, const Offset(12, 0));
    await tester.pumpAndSettle();
    expect(completionCount, 0);

    await tester.drag(slider, const Offset(500, 0));
    await tester.pumpAndSettle();
    expect(completionCount, 1);
  });
}
