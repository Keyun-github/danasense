import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/core/widgets/solid/pill_segmented.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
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
    // Spec §6.5: the track is 48 dp, not 48 plus an inset all around.
    expect(tester.getSize(find.byType(PillSegmented<String>)).height, 48);
    expect(tester.getSize(find.byKey(const ValueKey('pill-track'))).height, 48);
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

  testWidgets('labels stay on one line at 200% text on a 360-dp phone', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    useTextScale(tester, 2);
    await pumpThemed(
      tester,
      size: const Size(360, 800),
      Center(
        child: PillSegmented<String>(
          segments: const [
            ButtonSegment(value: 'expense', label: Text('Pengeluaran')),
            ButtonSegment(value: 'income', label: Text('Pemasukan')),
          ],
          selected: 'expense',
          onChanged: (_) {},
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    // The track is sized for one line too, not for the wrapped text.
    expect(
      tester.getSize(find.byKey(const ValueKey('pill-track'))).height,
      lessThan(72),
    );
    for (final label in ['Pengeluaran', 'Pemasukan']) {
      final paragraph = tester.renderObject<RenderParagraph>(find.text(label));
      final oneLine = paragraph.getMinIntrinsicHeight(double.infinity);
      expect(paragraph.size.height, lessThan(oneLine * 1.5), reason: label);
      expect(find.bySemanticsLabel(label), findsOneWidget);
    }
    semantics.dispose();
  });

  group('the selected pill (spec §6.5: track 48, pill 40, full radius)', () {
    const values = ['a', 'b', 'c'];

    /// Three segments whose selection follows taps, like the form does. The
    /// test font is wider than the app font, so the surface is wider to keep
    /// each label on one line.
    Future<void> pump3(WidgetTester tester) {
      var selected = 'a';
      return pumpThemed(
        tester,
        size: const Size(600, 800),
        Center(
          child: StatefulBuilder(
            builder: (context, setState) => PillSegmented<String>(
              // Labels shrink to fit, as in the transaction form.
              segments: [
                for (final (value, label) in const [
                  ('a', 'Pengeluaran'),
                  ('b', 'Pemasukan'),
                  ('c', 'Pindah dana'),
                ])
                  ButtonSegment(
                    value: value,
                    label: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
                  ),
              ],
              selected: selected,
              onChanged: (value) => setState(() => selected = value),
            ),
          ),
        ),
      );
    }

    final pill = find.byKey(const ValueKey('pill-indicator'));
    Rect track(WidgetTester tester) =>
        tester.getRect(find.byKey(const ValueKey('pill-track')));
    double slot(WidgetTester tester) =>
        (track(tester).width - 8) / values.length;
    double slotLeft(WidgetTester tester, int index) =>
        track(tester).left + 4 + index * slot(tester);

    testWidgets('is a 40-dp stadium inset 4 dp, one segment wide', (
      tester,
    ) async {
      await pump3(tester);
      final rect = tester.getRect(pill);
      expect(rect.height, 40);
      expect(rect.top, track(tester).top + 4);
      expect(rect.width, moreOrLessEquals(slot(tester)));
      expect(rect.left, moreOrLessEquals(slotLeft(tester, 0)));
      final decoration =
          tester.widget<DecoratedBox>(pill).decoration as ShapeDecoration;
      expect(decoration.shape, isA<StadiumBorder>());
      expect(decoration.color, AppColors.light.selected);
    });

    testWidgets('the segments paint no box of their own', (tester) async {
      await pump3(tester);
      final materials = tester.widgetList<Material>(
        find.descendant(
          of: find.byType(TextButton),
          matching: find.byType(Material),
        ),
      );
      expect(materials, hasLength(values.length));
      for (final material in materials) {
        expect(material.color?.a ?? 0, 0);
      }
      Color? ink(String text) => tester
          .renderObject<RenderParagraph>(find.text(text))
          .text
          .style!
          .color;
      expect(ink('Pengeluaran'), AppColors.light.onSelected);
      expect(ink('Pemasukan'), AppColors.light.ink);
    });

    testWidgets('slides to the middle segment when it is tapped', (
      tester,
    ) async {
      await pump3(tester);
      await tester.tap(find.text('Pemasukan'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      final moving = tester.getRect(pill).left;
      expect(moving, greaterThan(slotLeft(tester, 0)));
      expect(moving, lessThan(slotLeft(tester, 1)));

      await tester.pumpAndSettle();
      final rect = tester.getRect(pill);
      expect(rect.left, moreOrLessEquals(slotLeft(tester, 1)));
      expect(rect.width, moreOrLessEquals(slot(tester)));
      expect(rect.top, track(tester).top + 4);
      expect(rect.height, 40);
    });

    testWidgets('jumps without animating under reduce motion', (tester) async {
      useReduceMotion(tester);
      await pump3(tester);
      await tester.tap(find.text('Pemasukan'));
      await tester.pump();
      expect(tester.getRect(pill).left, moreOrLessEquals(slotLeft(tester, 1)));
    });

    testWidgets('a mouse leaves no square corners around the pill', (
      tester,
    ) async {
      await pump3(tester);
      Color? hover(String label, Set<WidgetState> states) => tester
          .widget<InkWell>(
            find.ancestor(of: find.text(label), matching: find.byType(InkWell)),
          )
          .overlayColor!
          .resolve({...states, WidgetState.hovered});
      expect(hover('Pengeluaran', {WidgetState.selected})!.a, 0);
      expect(hover('Pemasukan', {})!.a, greaterThan(0));
    });

    testWidgets('uses the selected colour in dark mode', (tester) async {
      useDarkMode(tester);
      await pump3(tester);
      final decoration =
          tester.widget<DecoratedBox>(pill).decoration as ShapeDecoration;
      expect(decoration.color, AppColors.dark.selected);
    });
  });
}
