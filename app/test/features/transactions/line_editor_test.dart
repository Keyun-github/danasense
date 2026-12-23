import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/core/theme/app_theme.dart';
import 'package:danasense/core/widgets/solid/form_cell.dart';
import 'package:danasense/core/widgets/solid/solid_surface.dart';
import 'package:danasense/features/categories/domain/category.dart';
import 'package:danasense/features/transactions/presentation/line_editor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/real_font.dart';
import '../../helpers/theme_harness.dart';

/// With the app font, because these tests are about what fits.
void main() {
  setUpAll(loadAppFont);

  final description = find.byKey(const Key('line-description-0'));
  final amount = find.byKey(const Key('line-amount-0'));

  /// The width a form cell has on a phone of [phone] dp.
  Future<void> pump(WidgetTester tester, {required double phone}) async {
    final line = LineInput();
    addTearDown(line.dispose);
    tester.view.physicalSize = Size(phone, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        darkTheme: buildAppTheme(Brightness.dark),
        home: Scaffold(
          body: Padding(
            // The sheet's own 8 dp and its body's 16 dp.
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: FormCell(
              children: [
                LineEditor(
                  line: line,
                  index: 0,
                  type: CategoryType.expense,
                  categories: const [],
                  iconFor: (_) => const SizedBox.square(dimension: 24),
                  onChanged: () {},
                  onRemove: null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Finder boxOf(Finder field) =>
      find.ancestor(of: field, matching: find.byType(FieldBox));

  /// How much of the amount is scrolled out of its field.
  double hidden(WidgetTester tester) => tester
      .state<ScrollableState>(
        find.descendant(of: amount, matching: find.byType(Scrollable)),
      )
      .position
      .maxScrollExtent;

  for (final phone in const [360.0, 412.0]) {
    for (final scale in const [1.0, 1.15, 1.3, 1.5, 1.8, 2.0]) {
      testWidgets('${phone.toInt()} dp at ${(scale * 100).round()}%: amounts '
          'up to a billion show every digit', (tester) async {
        useTextScale(tester, scale);
        await pump(tester, phone: phone);
        for (final typed in const ['45500', '1250000', '1250000000']) {
          await tester.enterText(amount, typed);
          await tester.pumpAndSettle();
          expect(hidden(tester), 0, reason: typed);
        }
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('description and amount each have a box of their own, side by '
      'side', (tester) async {
    await pump(tester, phone: 360);
    final left = tester.getRect(boxOf(description));
    final right = tester.getRect(boxOf(amount));
    expect(right.left - left.right, 8);
    expect(left.top, right.top);
    expect(left.bottom, right.bottom);
    expect(left.height, greaterThanOrEqualTo(48));
  });

  testWidgets('200%: the boxes go under each other, both full width', (
    tester,
  ) async {
    useTextScale(tester, 2);
    await pump(tester, phone: 360);
    final top = tester.getRect(boxOf(description));
    final below = tester.getRect(boxOf(amount));
    expect(below.top - top.bottom, 8);
    expect(below.left, top.left);
    expect(below.width, top.width);
  });

  testWidgets('the labels stay in their boxes once filled', (tester) async {
    await pump(tester, phone: 360);
    await tester.enterText(description, 'Nasi');
    await tester.enterText(amount, '45500');
    await tester.pumpAndSettle();
    for (final (field, label) in [
      (description, 'Deskripsi'),
      (amount, 'Jumlah'),
    ]) {
      final text = find.descendant(
        of: boxOf(field),
        matching: find.text(label),
      );
      expect(text, findsOneWidget);
      final box = tester.getRect(boxOf(field));
      final rect = tester.getRect(text);
      expect(rect.top, greaterThan(box.top));
      expect(
        rect.bottom,
        lessThanOrEqualTo(
          tester
              .getRect(
                find.descendant(of: field, matching: find.byType(EditableText)),
              )
              .top,
        ),
      );
    }
  });

  testWidgets('Rp sits right before the amount', (tester) async {
    await pump(tester, phone: 412);
    await tester.enterText(amount, '45500');
    await tester.pumpAndSettle();
    final currency = tester.getRect(
      find.descendant(of: boxOf(amount), matching: find.text('Rp')),
    );
    final digits = tester.getRect(
      find.descendant(of: amount, matching: find.byType(EditableText)),
    );
    expect(digits.left - currency.right, inInclusiveRange(0, 2));
    expect(
      tester
          .widget<EditableText>(
            find.descendant(of: amount, matching: find.byType(EditableText)),
          )
          .textAlign,
      TextAlign.start,
    );
  });

  for (final (name, dark, colors) in const [
    ('light', false, AppColors.light),
    ('dark', true, AppColors.dark),
  ]) {
    testWidgets('$name: a box stands out from the cell around it', (
      tester,
    ) async {
      if (dark) useDarkMode(tester);
      await pump(tester, phone: 360);
      final surface = tester.widget<SolidSurface>(
        find.descendant(of: boxOf(amount), matching: find.byType(SolidSurface)),
      );
      expect(surface.color, colors.canvas);
      expect(surface.color, isNot(colors.sheetCell));
      expect(surface.bordered, isTrue);
    });
  }

  testWidgets('a new text size keeps the focus and what was typed', (
    tester,
  ) async {
    await pump(tester, phone: 360);
    await tester.enterText(amount, '45500');
    final before = tester.state(
      find.descendant(of: amount, matching: find.byType(EditableText)),
    );
    useTextScale(tester, 2);
    await tester.pumpAndSettle();
    final after = tester.state<EditableTextState>(
      find.descendant(of: amount, matching: find.byType(EditableText)),
    );
    expect(after, same(before));
    expect(after.widget.focusNode.hasFocus, isTrue);
    expect(after.textEditingValue.text, '45.500');
  });
}
