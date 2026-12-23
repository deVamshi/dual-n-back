import 'package:dual_n_back/features/game/widgets/match_button.dart';
import 'package:dual_n_back/features/game/widgets/stimulus_grid.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('8-cell grid leaves the centre for the cross', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: StimulusGrid(
            activeCell: 0,
            nineCells: false,
            showFixation: true,
            animate: false,
          ),
        ),
      ),
    );
    expect(find.byType(AnimatedContainer), findsNWidgets(8));
    expect(find.byIcon(Icons.add), findsOneWidget);
  });

  testWidgets('both match buttons respond and can be mirrored', (tester) async {
    var position = 0;
    var audio = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MatchButtons(
            swap: true,
            animate: false,
            onPosition: () => position++,
            onAudio: () => audio++,
          ),
        ),
      ),
    );
    await tester.tap(find.text('Position'));
    await tester.tap(find.text('Sound'));
    expect((position, audio), (1, 1));
    expect(
      tester.getCenter(find.text('Sound')).dx,
      lessThan(tester.getCenter(find.text('Position')).dx),
    );
  });
}
