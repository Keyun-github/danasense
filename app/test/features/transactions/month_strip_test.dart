import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/features/transactions/presentation/month_strip.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/theme_harness.dart';

void main() {
  final current = DateTime(2026, 12);

  setUpAll(() => initializeDateFormatting('id_ID'));

  Finder chip(int year, int month) =>
      find.byKey(ValueKey('month-$year-${month.toString().padLeft(2, '0')}'));

  Future<void> pumpStrip(
    WidgetTester tester, {
    DateTime? selected,
    ValueChanged<DateTime>? onSelected,
    Size size = const Size(400, 400),
  }) {
    return pumpThemed(
      tester,
      Align(
        alignment: Alignment.topCenter,
        child: MonthStrip(
          selected: selected ?? current,
          current: current,
          onSelected: onSelected ?? (_) {},
        ),
      ),
      size: size,
    );
  }

  ScrollPosition position(WidgetTester tester) =>
      tester.state<ScrollableState>(find.byType(Scrollable)).position;

  Rect stripRect(WidgetTester tester) =>
      tester.getRect(find.byType(MonthStrip));

  void expectFullyVisible(WidgetTester tester, Finder f) {
    final strip = stripRect(tester);
    final rect = tester.getRect(f);
    expect(rect.left, greaterThanOrEqualTo(strip.left));
    expect(rect.right, lessThanOrEqualTo(strip.right));
  }

  testWidgets(
    'the selected month is marked and sits at the right edge on open',
    (tester) async {
      await pumpStrip(tester);
      final strip = stripRect(tester);
      final rect = tester.getRect(chip(2026, 12));
      expect(rect.right, lessThanOrEqualTo(strip.right));
      expect(rect.right, greaterThanOrEqualTo(strip.right - 16 - 60));
      expect(
        tester.getSemantics(chip(2026, 12)),
        isSemantics(label: 'Desember 2026', isSelected: true, isButton: true),
      );
      expect(
        tester.getSemantics(chip(2026, 11)),
        isNot(isSemantics(isSelected: true)),
      );
    },
  );

  testWidgets('the range ends 12 months after the current month', (
    tester,
  ) async {
    await pumpStrip(tester);
    position(tester).jumpTo(position(tester).minScrollExtent);
    await tester.pump();
    expect(chip(2000, 1), findsOneWidget);
    position(tester).jumpTo(position(tester).maxScrollExtent);
    await tester.pump();
    expect(chip(2027, 12), findsOneWidget);
    expect(chip(2028, 1), findsNothing);
  });

  testWidgets('tapping a visible chip selects it without moving the strip', (
    tester,
  ) async {
    DateTime? picked;
    await pumpStrip(tester, onSelected: (m) => picked = m);
    final before = position(tester).pixels;
    await tester.tap(chip(2026, 11));
    await tester.pump();
    expect(picked, DateTime(2026, 11));
    expect(position(tester).pixels, before);
  });

  testWidgets('an outside change to January 2000 scrolls it into view', (
    tester,
  ) async {
    await pumpStrip(tester);
    await pumpStrip(tester, selected: DateTime(2000, 1));
    await tester.pump();
    expect(chip(2000, 1), findsOneWidget);
    expectFullyVisible(tester, chip(2000, 1));
    // And back to the far end.
    await pumpStrip(tester, selected: DateTime(2027, 12));
    await tester.pump();
    expect(chip(2027, 12), findsOneWidget);
    expectFullyVisible(tester, chip(2027, 12));
  });

  testWidgets('a selected chip uses the selected colours', (tester) async {
    await pumpStrip(tester);
    final colors = AppColors.light;
    Color? color(Finder chipFinder, String text) => tester
        .widget<Text>(
          find.descendant(of: chipFinder, matching: find.text(text)),
        )
        .style!
        .color;
    expect(color(chip(2026, 12), '2026'), colors.onSelectedSecondary);
    expect(color(chip(2026, 12), 'Des'), colors.onSelected);
    expect(color(chip(2026, 11), '2026'), colors.ink2);
    expect(color(chip(2026, 11), 'Nov'), colors.ink);
    final fill = tester.widget<DecoratedBox>(
      find.descendant(
        of: chip(2026, 12),
        matching: find.byKey(const ValueKey('solid-fill')),
      ),
    );
    expect((fill.decoration as ShapeDecoration).color, colors.selected);
  });

  testWidgets('200% text: no overflow, the strip grows taller', (tester) async {
    await pumpStrip(tester);
    final normal = stripRect(tester).height;
    expect(normal, 64);
    useTextScale(tester, 2.0);
    await pumpStrip(tester, size: const Size(360, 640));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(stripRect(tester).height, greaterThan(normal));
    expect(tester.getSize(chip(2026, 12)).height, stripRect(tester).height);
  });
}
