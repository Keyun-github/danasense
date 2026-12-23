import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/core/theme/app_theme.dart';
import 'package:danasense/core/widgets/glass/sheet_page.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/real_font.dart';
import '../../../helpers/theme_harness.dart';

void main() {
  final sheet = find.byKey(const Key('sheet'));
  final simpan = find.widgetWithText(FilledButton, 'Simpan');

  /// Opens a [SheetPage] route over a plain first page. Settles unless
  /// [settle] is false, so a test can look at the first frames.
  Future<void> open(
    WidgetTester tester, {
    String title = 'Tambah transaksi',
    VoidCallback? onSave,
    List<Widget> actions = const [],
    String? saveLabel = 'Simpan',
    Widget? bottomBar,
    Widget body = const Text('Isi lembar'),
    Size size = const Size(400, 800),
    bool settle = true,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) =>
              const Scaffold(body: Center(child: Text('Halaman awal'))),
        ),
        GoRoute(
          path: '/lembar',
          pageBuilder: (context, state) => sheetPage<void>(
            key: state.pageKey,
            reduceMotion: MediaQuery.disableAnimationsOf(context),
            child: SheetPage(
              title: title,
              onSave: onSave,
              saveLabel: saveLabel,
              actions: actions,
              bottomBar: bottomBar,
              body: body,
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: buildAppTheme(Brightness.light),
        darkTheme: buildAppTheme(Brightness.dark),
        themeMode: ThemeMode.system,
        routerConfig: router,
      ),
    );
    router.push('/lembar');
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }

  ShapeDecoration sheetDecoration(WidgetTester tester) =>
      tester.widget<DecoratedBox>(sheet).decoration as ShapeDecoration;

  testWidgets('header: Batal, title, Simpan; disabled without onSave', (
    tester,
  ) async {
    await open(tester);
    expect(find.byTooltip('Batal'), findsOneWidget);
    expect(find.byIcon(Icons.close_rounded), findsOneWidget);
    expect(find.text('Tambah transaksi'), findsOneWidget);
    expect(tester.widget<FilledButton>(simpan).onPressed, isNull);

    final batal = tester.getCenter(find.byTooltip('Batal'));
    final title = tester.getCenter(find.text('Tambah transaksi'));
    final save = tester.getCenter(simpan);
    expect(batal.dx, lessThan(title.dx));
    expect(title.dx, lessThan(save.dx));
    // The header sits above the body.
    expect(save.dy, lessThan(tester.getTopLeft(find.text('Isi lembar')).dy));
    expect(tester.getSize(simpan).height, greaterThanOrEqualTo(44));
  });

  testWidgets('the title is a heading that names the route for TalkBack', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await open(tester);
    expect(
      tester.getSemantics(find.text('Tambah transaksi')),
      isSemantics(label: 'Tambah transaksi', isHeader: true, namesRoute: true),
    );
    semantics.dispose();
  });

  testWidgets('without a save label there is no header button', (tester) async {
    await open(tester, saveLabel: null);
    expect(find.byType(FilledButton), findsNothing);
    expect(find.text('Tambah transaksi'), findsOneWidget);
  });

  group('bottom bar', () {
    const bar = SizedBox(
      key: Key('bar'),
      height: 48,
      child: Text('Pilih kategori'),
    );
    final long = Column(
      children: [
        for (var i = 1; i <= 40; i++)
          SizedBox(height: 48, child: Text('Baris $i')),
      ],
    );

    testWidgets('stays in place while the body scrolls to its end', (
      tester,
    ) async {
      useBottomInset(tester, 24);
      await open(tester, body: long, bottomBar: bar);
      final before = tester.getRect(find.byKey(const Key('bar')));
      expect(before.bottom, lessThanOrEqualTo(800 - 24));
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -3000),
      );
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byKey(const Key('bar'))), before);
      expect(
        tester.getRect(find.text('Baris 40')).bottom,
        lessThanOrEqualTo(before.top),
      );
    });

    testWidgets('sits above the keyboard', (tester) async {
      await open(tester, body: long, bottomBar: bar);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byKey(const Key('bar'))).bottom,
        lessThanOrEqualTo(500),
      );
    });
  });

  testWidgets('Simpan calls onSave', (tester) async {
    var saved = 0;
    await open(tester, onSave: () => saved++);
    expect(tester.widget<FilledButton>(simpan).onPressed, isNotNull);
    await tester.tap(simpan);
    expect(saved, 1);
  });

  testWidgets('the title is centered when there is room', (tester) async {
    await open(tester, title: 'Judul');
    expect(tester.getCenter(find.text('Judul')).dx, closeTo(200, 1));
  });

  testWidgets('Batal closes the page', (tester) async {
    await open(tester);
    await tester.tap(find.byTooltip('Batal'));
    await tester.pumpAndSettle();
    expect(find.text('Isi lembar'), findsNothing);
    expect(find.text('Halaman awal'), findsOneWidget);
  });

  testWidgets(
    'the sheet starts 54 dp down, 8 dp from the sides, over the dimmed canvas',
    (tester) async {
      await open(tester);
      final rect = tester.getRect(sheet);
      expect(rect.top, 54);
      expect(rect.left, 8);
      expect(rect.right, 392);
      expect(rect.bottom, 800);

      final backdrop = find.byWidgetPredicate(
        (widget) =>
            widget is ColoredBox &&
            widget.color == AppColors.light.sheetBackdrop,
      );
      expect(backdrop, findsOneWidget);
      expect(tester.getRect(backdrop), const Rect.fromLTWH(0, 0, 400, 800));
      expect(
        find.ancestor(
          of: backdrop,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is ColoredBox && widget.color == AppColors.light.canvas,
          ),
        ),
        findsOneWidget,
      );
      expect(find.byType(BackdropFilter), findsNothing);
    },
  );

  testWidgets('a status bar pushes the sheet down', (tester) async {
    tester.view.padding = const FakeViewPadding(top: 60);
    addTearDown(tester.view.resetPadding);
    await open(tester);
    expect(tester.getRect(sheet).top, 68);
  });

  testWidgets('the sheet: translucent fill, round top, soft shadow', (
    tester,
  ) async {
    await open(tester);
    final decoration = sheetDecoration(tester);
    expect(decoration.color, AppColors.light.sheet);
    final shape = decoration.shape as RoundedSuperellipseBorder;
    expect(
      shape.borderRadius,
      const BorderRadius.vertical(top: Radius.circular(36)),
    );
    final shadow = decoration.shadows!.single;
    expect(shadow.color, AppColors.light.sheetShadow);
    expect(shadow.blurRadius, 40);
    expect(shadow.offset, const Offset(0, -10));
  });

  testWidgets('the sheet slides up', (tester) async {
    await open(tester, settle: false);
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getRect(sheet).top, greaterThan(54));
    await tester.pumpAndSettle();
    expect(tester.getRect(sheet).top, 54);
  });

  testWidgets('reduce motion: in place after one frame', (tester) async {
    useReduceMotion(tester);
    await open(tester, settle: false);
    expect(tester.getRect(sheet).top, 54);
    final backdrop = tester.widget<FadeTransition>(
      find
          .ancestor(
            of: find.byWidgetPredicate(
              (widget) =>
                  widget is ColoredBox &&
                  widget.color == AppColors.light.sheetBackdrop,
            ),
            matching: find.byType(FadeTransition),
          )
          .first,
    );
    expect(backdrop.opacity.value, 1);
  });

  testWidgets('high contrast: the sheet is opaque card', (tester) async {
    useHighContrast(tester);
    await open(tester);
    final decoration = sheetDecoration(tester);
    expect(decoration.color, AppColors.light.card);
    expect(decoration.shadows ?? const [], isEmpty);
  });

  testWidgets('dark: the dark sheet over the darker backdrop', (tester) async {
    useDarkMode(tester);
    await open(tester);
    expect(sheetDecoration(tester).color, AppColors.dark.sheet);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is ColoredBox &&
            widget.color == AppColors.dark.sheetBackdrop,
      ),
      findsOneWidget,
    );
  });

  testWidgets('the body scrolls and clears the system navigation bar', (
    tester,
  ) async {
    useBottomInset(tester, 48);
    await open(
      tester,
      body: Column(
        children: [
          for (var i = 0; i < 30; i++)
            SizedBox(height: 60, child: Text('Baris $i')),
        ],
      ),
    );
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -4000),
    );
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('Baris 29')).bottom, lessThan(800 - 48));
    expect(simpan, findsOneWidget);
    expect(tester.getRect(simpan).top, greaterThan(54));
  });

  testWidgets('a wide screen keeps the sheet at the content width', (
    tester,
  ) async {
    await open(tester, size: const Size(1200, 800));
    final rect = tester.getRect(sheet);
    expect(rect.width, 720);
    expect(rect.center.dx, 600);
  });

  testWidgets('200% text on 360 dp: a long title, an extra action, and '
      'Simpan fit', (tester) async {
    useTextScale(tester, 2);
    await open(
      tester,
      title: 'Ubah pengeluaran yang panjang sekali',
      onSave: () {},
      size: const Size(360, 740),
      actions: [
        IconButton(
          tooltip: 'Hapus',
          icon: const Icon(Icons.delete_outline_rounded),
          onPressed: () {},
        ),
      ],
    );
    expect(tester.takeException(), isNull);
    final sheetRect = tester.getRect(sheet);
    final batal = tester.getRect(find.byTooltip('Batal'));
    final title = tester.getRect(
      find.text('Ubah pengeluaran yang panjang sekali'),
    );
    final hapus = tester.getRect(find.byTooltip('Hapus'));
    final save = tester.getRect(simpan);
    expect(batal.left, greaterThanOrEqualTo(sheetRect.left));
    expect(title.left, greaterThanOrEqualTo(batal.right));
    expect(title.right, lessThanOrEqualTo(hapus.left));
    expect(hapus.right, lessThanOrEqualTo(save.left));
    expect(save.right, lessThanOrEqualTo(sheetRect.right));
    expect(
      save.bottom,
      lessThan(tester.getTopLeft(find.text('Isi lembar')).dy),
    );
  });

  testWidgets('saveLabel replaces Simpan', (tester) async {
    await pumpThemed(
      tester,
      const SheetPage(
        title: 'Judul',
        saveLabel: 'Tambah',
        onSave: null,
        body: Text('Isi lembar'),
      ),
    );
    expect(find.widgetWithText(FilledButton, 'Tambah'), findsOneWidget);
    expect(simpan, findsNothing);
  });

  /// Pushes a sheet with [sheetRoute] over a plain page; the future completes
  /// with what the sheet pops.
  Future<({Future<int?> result})> pushSheetRoute(
    WidgetTester tester, {
    bool reduceMotion = false,
  }) async {
    await pumpThemed(tester, const Text('Halaman awal'));
    final result = Navigator.of(tester.element(find.text('Halaman awal'))).push(
      sheetRoute<int>(
        reduceMotion: reduceMotion,
        child: Builder(
          builder: (context) => SheetPage(
            title: 'X',
            onSave: () => Navigator.pop(context, 7),
            body: const Text('Isi lembar'),
          ),
        ),
      ),
    );
    return (result: result);
  }

  testWidgets('sheetRoute pushes the sheet and pops with a value', (
    tester,
  ) async {
    final (:result) = await pushSheetRoute(tester);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getRect(sheet).top, greaterThan(54));
    await tester.pumpAndSettle();
    expect(sheet, findsOneWidget);
    expect(tester.getRect(sheet).top, 54);

    await tester.tap(simpan);
    await tester.pumpAndSettle();
    expect(await result, 7);
    expect(sheet, findsNothing);
  });

  testWidgets('sheetRoute with reduce motion: in place after one frame', (
    tester,
  ) async {
    await pushSheetRoute(tester, reduceMotion: true);
    await tester.pump();
    expect(tester.getRect(sheet).top, 54);
  });

  // Last, because a loaded font stays loaded.
  group('with the app font the whole title shows', () {
    setUpAll(loadAppFont);

    final hapus = IconButton(
      tooltip: 'Hapus',
      icon: const Icon(Icons.delete_outline_rounded),
      onPressed: () {},
    );

    for (final (title, edits) in const [
      ('Tambah transaksi', false),
      ('Kategori baru', false),
      ('Ubah pengeluaran', true),
      ('Ubah pemasukan', true),
      ('Ubah pindah dana', true),
    ]) {
      for (final (width, scale) in const [
        (320.0, 1.0),
        (360.0, 1.0),
        (360.0, 1.3),
        (412.0, 1.3),
      ]) {
        testWidgets('"$title" on ${width.toInt()} dp at '
            '${(scale * 100).round()}%', (tester) async {
          useTextScale(tester, scale);
          await open(
            tester,
            title: title,
            onSave: () {},
            size: Size(width, 740),
            actions: [if (edits) hapus],
          );
          expect(tester.takeException(), isNull);
          expectWholeWords(tester, title);
          final text = tester.renderObject<RenderParagraph>(find.text(title));
          expect(text.didExceedMaxLines, isFalse);
          // Inside the header, clear of the body.
          final rect = tester.getRect(find.text(title));
          expect(rect.top, greaterThanOrEqualTo(54));
          expect(
            rect.bottom,
            lessThan(tester.getTopLeft(find.text('Isi lembar')).dy),
          );
        });
      }
    }

    testWidgets('a title with room keeps the theme size on one line', (
      tester,
    ) async {
      await open(tester, title: 'Tambah transaksi', size: const Size(412, 800));
      expect(tester.getSize(find.text('Tambah transaksi')).height, 22);
    });
  });
}
