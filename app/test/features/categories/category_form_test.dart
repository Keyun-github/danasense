import 'dart:async';

import 'package:danasense/core/errors.dart';
import 'package:danasense/core/theme/app_theme.dart';
import 'package:danasense/features/categories/domain/category.dart';
import 'package:danasense/features/categories/presentation/category_form.dart';
import 'package:danasense/features/categories/presentation/category_style.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final submit = find.widgetWithText(FilledButton, 'Simpan');
  final name = find.widgetWithText(TextField, 'Nama kategori');
  final parent = find.byKey(const Key('category-parent'));

  late List<CategoryType> askedFor;
  late List<CategoryFormResult> results;

  setUp(() {
    askedFor = [];
    results = [];
  });

  Future<void> pumpForm(
    WidgetTester tester, {
    bool allowTypeChoice = false,
    bool canHaveParent = true,
    CategoryFormResult? initial,
    Future<void> Function(CategoryFormResult)? onSubmit,
  }) async {
    tester.view.physicalSize = const Size(400, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: Scaffold(
          body: SingleChildScrollView(
            child: CategoryForm(
              type: CategoryType.expense,
              allowTypeChoice: allowTypeChoice,
              canHaveParent: canHaveParent,
              initial: initial,
              parentOptionsFor: (type) {
                askedFor.add(type);
                return type == CategoryType.expense
                    ? const [
                        ParentOption('mm', 'Makan & Minum'),
                        ParentOption('tr', 'Transportasi'),
                      ]
                    : const [ParentOption('gj', 'Gaji')];
              },
              submitLabel: 'Simpan',
              onSubmit: onSubmit ?? (result) async => results.add(result),
            ),
          ),
        ),
      ),
    );
  }

  bool enabled(WidgetTester tester) =>
      tester.widget<FilledButton>(submit).onPressed != null;

  Future<void> chooseParent(WidgetTester tester, String label) async {
    await tester.tap(parent);
    await tester.pumpAndSettle();
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  testWidgets('needs a name', (tester) async {
    await pumpForm(tester);
    expect(enabled(tester), isFalse);
    await tester.enterText(name, '  ');
    await tester.pump();
    expect(find.text('Nama wajib diisi'), findsOneWidget);
    expect(enabled(tester), isFalse);
  });

  testWidgets('defaults: no parent, default icon and color', (tester) async {
    await pumpForm(tester);
    await tester.enterText(name, ' Kopi ');
    await tester.pump();
    await tester.tap(submit);
    await tester.pumpAndSettle();

    final result = results.single;
    expect(result.name, 'Kopi');
    expect(result.type, CategoryType.expense);
    expect(result.parentKey, isNull);
    expect(result.icon, kDefaultCategoryIcon);
    expect(result.color, kCategoryColors.first);
  });

  testWidgets('a parent, icon and color can be chosen', (tester) async {
    await pumpForm(tester);
    await tester.enterText(name, 'Kopi');
    await tester.tap(parent);
    await tester.pumpAndSettle();
    for (final label in ['Tanpa induk', 'Makan & Minum', 'Transportasi']) {
      expect(find.text(label), findsWidgets);
    }
    await tester.tap(find.text('Makan & Minum').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('icon-local_cafe')));
    await tester.tap(find.byKey(const Key('color-#FB8C00')));
    await tester.pump();
    await tester.tap(submit);
    await tester.pumpAndSettle();

    final result = results.single;
    expect(
      (result.parentKey, result.icon, result.color),
      ('mm', 'local_cafe', '#FB8C00'),
    );
  });

  testWidgets('a category with subs cannot become a sub', (tester) async {
    await pumpForm(tester, canHaveParent: false);
    expect(
      find.text(
        'Kategori ini punya sub-kategori, jadi tidak bisa dijadikan sub.',
      ),
      findsOneWidget,
    );
    expect(parent, findsNothing);
  });

  testWidgets('changing the type clears the parent', (tester) async {
    await pumpForm(tester, allowTypeChoice: true);
    await tester.enterText(name, 'Uang saku');
    await chooseParent(tester, 'Makan & Minum');

    await tester.tap(find.text('Pemasukan'));
    await tester.pumpAndSettle();
    expect(askedFor, contains(CategoryType.income));
    expect(find.text('Tanpa induk'), findsOneWidget);

    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(results.single.type, CategoryType.income);
    expect(results.single.parentKey, isNull);
  });

  testWidgets('the type is fixed unless allowed', (tester) async {
    await pumpForm(tester);
    expect(find.byType(SegmentedButton<CategoryType>), findsNothing);
  });

  testWidgets('double tap submits once', (tester) async {
    final hold = Completer<void>();
    var calls = 0;
    await pumpForm(
      tester,
      onSubmit: (_) {
        calls++;
        return hold.future;
      },
    );
    await tester.enterText(name, 'Kopi');
    await tester.pump();
    await tester.tap(submit);
    await tester.tap(submit);
    await tester.pump();
    expect(calls, 1);
    hold.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('a rejected save shows why and can be retried', (tester) async {
    await pumpForm(
      tester,
      onSubmit: (_) async => throw const AppFailure('Pesan uji'),
    );
    await tester.enterText(name, 'Kopi');
    await tester.pump();
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Pesan uji'), findsOneWidget);
    expect(enabled(tester), isTrue);
  });
}
