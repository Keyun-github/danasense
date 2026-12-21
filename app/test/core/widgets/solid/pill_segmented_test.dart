import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/core/widgets/solid/pill_segmented.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/theme_harness.dart';

void main() {
  Future<void> pump(WidgetTester tester, String selected, List<String> log) =>
      pumpThemed(
        tester,
        Center(
          child: PillSegmented<String>(
            segments: const [
              ButtonSegment(value: 'expense', label: Text('Pengeluaran')),
              ButtonSegment(value: 'income', label: Text('Pemasukan')),
            ],
            selected: selected,
            onChanged: log.add,
          ),
        ),
      );

  testWidgets('a 48-dp track holding a SegmentedButton', (tester) async {
    final log = <String>[];
    await pump(tester, 'expense', log);
    expect(find.byType(SegmentedButton<String>), findsOneWidget);
    expect(
      tester.getSize(find.byType(PillSegmented<String>)).height,
      greaterThanOrEqualTo(48),
    );
    final track = tester.widget<DecoratedBox>(
      find.byKey(const ValueKey('pill-track')),
    );
    expect(
      (track.decoration as ShapeDecoration).color,
      AppColors.light.segmentTrack,
    );
    expect((track.decoration as ShapeDecoration).shape, isA<StadiumBorder>());
  });

  testWidgets('tapping a segment reports its value', (tester) async {
    final log = <String>[];
    await pump(tester, 'expense', log);
    await tester.tap(find.text('Pemasukan'));
    expect(log, ['income']);
  });
}
