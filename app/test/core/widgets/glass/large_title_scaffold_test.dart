import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/core/theme/app_typography.dart';
import 'package:danasense/core/widgets/solid/round_icon_button.dart';
import 'package:danasense/core/widgets/glass/large_title_scaffold.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart'
    show FontLoader, SystemUiOverlayStyle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/theme_harness.dart';

Widget page({String title = 'Riwayat'}) => LargeTitleScaffold(
  title: title,
  actions: [
    RoundIconButton(
      icon: Icons.add_rounded,
      tooltip: 'Tambah',
      onPressed: () {},
    ),
  ],
  slivers: [
    SliverList.builder(
      itemCount: 40,
      itemBuilder: (_, i) => SizedBox(height: 60, child: Text('Baris $i')),
    ),
  ],
);

Finder compact() => find.byKey(const ValueKey('compact-title-bar'));

void main() {
  testWidgets('large title and actions at the top, no compact bar', (
    tester,
  ) async {
    await pumpThemed(tester, page());
    expect(tester.widget<Text>(find.text('Riwayat')).style!.fontSize, 32);
    expect(find.byTooltip('Tambah'), findsOneWidget);
    expect(compact(), findsNothing);
  });

  testWidgets('scrolling past the title shows the blurred compact bar', (
    tester,
  ) async {
    await pumpThemed(tester, page());
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: compact(), matching: find.byType(BackdropFilter)),
      findsOneWidget,
    );
    final small = find.descendant(
      of: compact(),
      matching: find.text('Riwayat'),
    );
    expect(tester.widget<Text>(small).style!.fontSize, 17);
    expect(
      find.descendant(of: compact(), matching: find.byTooltip('Tambah')),
      findsOneWidget,
    );
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(compact(), findsNothing);
  });

  testWidgets('the last row scrolls clear of the bottom inset', (tester) async {
    useBottomInset(tester, 100);
    await pumpThemed(tester, page());
    await tester.fling(
      find.byType(CustomScrollView),
      const Offset(0, -5000),
      3000,
    );
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.text('Baris 39')).bottom,
      lessThanOrEqualTo(800 - 100),
    );
  });

  AnnotatedRegion<SystemUiOverlayStyle> region(WidgetTester tester) =>
      tester.widget(
        find
            .descendant(
              of: find.byType(LargeTitleScaffold),
              matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
            )
            .first,
      );

  testWidgets('status bar icons are dark in light mode', (tester) async {
    await pumpThemed(tester, page());
    expect(region(tester).value.statusBarIconBrightness, Brightness.dark);
  });

  testWidgets('status bar icons are light in dark mode', (tester) async {
    useDarkMode(tester);
    await pumpThemed(tester, page());
    expect(region(tester).value.statusBarIconBrightness, Brightness.light);
  });

  testWidgets('reduce motion: the compact bar shows without a fade', (
    tester,
  ) async {
    useReduceMotion(tester);
    await pumpThemed(tester, page());
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
    await tester.pump();
    await tester.pump();
    expect(
      tester
          .widgetList<FadeTransition>(
            find.ancestor(of: compact(), matching: find.byType(FadeTransition)),
          )
          .every((f) => f.opacity.value == 1),
      isTrue,
    );
  });

  testWidgets('a long title at 200% wraps without overflow', (tester) async {
    useTextScale(tester, 2.0);
    await pumpThemed(
      tester,
      page(title: 'Riwayat transaksi bulan ini'),
      size: const Size(360, 640),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a kicker sits above the title', (tester) async {
    await pumpThemed(
      tester,
      const LargeTitleScaffold(
        kicker: 'Sabtu, 19 Desember',
        title: 'Beranda',
        slivers: [SliverToBoxAdapter(child: SizedBox(height: 50))],
      ),
    );
    expect(
      tester.getBottomLeft(find.text('Sabtu, 19 Desember')).dy,
      lessThanOrEqualTo(tester.getTopLeft(find.text('Beranda')).dy + 8),
    );
    expect(
      tester.getTopLeft(find.text('Sabtu, 19 Desember')).dy,
      lessThan(tester.getTopLeft(find.text('Beranda')).dy),
    );
  });

  testWidgets('onRefresh: pulling down calls it', (tester) async {
    var calls = 0;
    await pumpThemed(
      tester,
      LargeTitleScaffold(
        title: 'Beranda',
        onRefresh: () async => calls++,
        slivers: const [SliverToBoxAdapter(child: SizedBox(height: 50))],
      ),
    );
    await tester.fling(find.text('Beranda'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(calls, 1);
  });

  RoundIconButton button(String tooltip) => RoundIconButton(
    icon: Icons.add_rounded,
    tooltip: tooltip,
    onPressed: () {},
  );

  testWidgets('leading sits before the title and in the compact bar', (
    tester,
  ) async {
    await pumpThemed(
      tester,
      LargeTitleScaffold(
        title: 'Judul',
        leading: const SizedBox(key: Key('lead'), width: 48, height: 48),
        slivers: const [SliverToBoxAdapter(child: SizedBox(height: 2000))],
      ),
    );
    expect(
      tester.getRect(find.byKey(const Key('lead'))).right,
      lessThanOrEqualTo(tester.getRect(find.text('Judul')).left),
    );
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
    await tester.pumpAndSettle();
    final small = find.descendant(
      of: compact(),
      matching: find.byKey(const Key('lead')),
    );
    expect(small, findsOneWidget);
    expect(
      tester.getRect(small).right,
      lessThanOrEqualTo(
        tester
            .getRect(
              find.descendant(of: compact(), matching: find.text('Judul')),
            )
            .left,
      ),
    );
  });

  testWidgets('the bottom bar stays put above a 48-dp inset while the list '
      'scrolls', (tester) async {
    useBottomInset(tester, 48);
    await pumpThemed(
      tester,
      LargeTitleScaffold(
        title: 'Judul',
        bottomBar: FilledButton(onPressed: () {}, child: const Text('Lanjut')),
        slivers: [
          SliverList.builder(
            itemCount: 40,
            itemBuilder: (_, i) =>
                SizedBox(height: 60, child: Text('Baris $i')),
          ),
        ],
      ),
    );
    final button = find.widgetWithText(FilledButton, 'Lanjut');
    final before = tester.getRect(button);
    expect(before.bottom, lessThanOrEqualTo(800 - 48));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(tester.getRect(button), before);

    await tester.fling(
      find.byType(CustomScrollView),
      const Offset(0, -5000),
      3000,
    );
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.text('Baris 39')).bottom,
      lessThanOrEqualTo(before.top),
    );
  });

  testWidgets('high contrast: the bottom bar separator is firm', (
    tester,
  ) async {
    useHighContrast(tester);
    await pumpThemed(
      tester,
      const LargeTitleScaffold(
        title: 'Judul',
        slivers: [],
        bottomBar: SizedBox(height: 44),
      ),
    );
    expect(
      tester.widget<Divider>(find.byType(Divider)).color,
      AppColors.light.firmBorder,
    );
  });

  testWidgets('namesRoute makes the title a heading that names the route', (
    tester,
  ) async {
    await pumpThemed(
      tester,
      const LargeTitleScaffold(title: 'Judul', namesRoute: true, slivers: []),
    );
    expect(
      tester.getSemantics(find.text('Judul')),
      isSemantics(isHeader: true, namesRoute: true),
    );
  });

  testWidgets('a tab root title is a heading that names no route', (
    tester,
  ) async {
    await pumpThemed(
      tester,
      const LargeTitleScaffold(title: 'Judul', slivers: []),
    );
    expect(
      tester.getSemantics(find.text('Judul')),
      isSemantics(isHeader: true, namesRoute: false),
    );
  });

  // The default test font is 1 em per glyph, far wider than the app font, so
  // these measure with the real one. A loaded font stays loaded, so the group
  // comes last.
  group('with the app font at 360 dp', () {
    setUpAll(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final loader = FontLoader(AppTypography.family);
      for (final weight in [
        'Regular',
        'Medium',
        'SemiBold',
        'Bold',
        'ExtraBold',
      ]) {
        loader.addFont(
          rootBundle.load(
            'assets/fonts/plus_jakarta_sans/PlusJakartaSans-$weight.ttf',
          ),
        );
      }
      await loader.load();
    });

    RenderParagraph paragraph(WidgetTester tester, String title) =>
        tester.renderObject<RenderParagraph>(find.text(title));

    /// Each word shown starts and ends on the same line. A word cut off by the
    /// ellipsis has no boxes; [shown] says how many words must be on screen.
    void expectWholeWords(WidgetTester tester, String title, {int? shown}) {
      final text = paragraph(tester, title);
      final words = RegExp(r'\S+').allMatches(title).toList();
      for (final word in words.take(shown ?? words.length)) {
        List<TextBox> boxes(int offset) => text.getBoxesForSelection(
          TextSelection(baseOffset: offset, extentOffset: offset + 1),
        );
        final first = boxes(word.start);
        final last = boxes(word.end - 1);
        expect(first, isNotEmpty, reason: '${word[0]} is cut off');
        expect(last, isNotEmpty, reason: '${word[0]} is cut off');
        expect(last.first.top, first.first.top, reason: '${word[0]} is split');
      }
    }

    Future<void> pumpTitle(
      WidgetTester tester,
      String title, {
      Widget? leading,
      List<Widget> actions = const [],
      double scale = 2,
    }) {
      useTextScale(tester, scale);
      return pumpThemed(
        tester,
        LargeTitleScaffold(
          title: title,
          leading: leading,
          actions: actions,
          slivers: const [],
        ),
        size: const Size(360, 800),
      );
    }

    testWidgets('200%: a word is not broken beside two actions', (
      tester,
    ) async {
      await pumpTitle(
        tester,
        'Kategori',
        actions: [button('Satu'), button('Dua')],
      );
      expectWholeWords(tester, 'Kategori');
      expect(paragraph(tester, 'Kategori').didExceedMaxLines, isFalse);
      // Reduced only as far as needed: still larger than at 100%.
      expect(
        paragraph(tester, 'Kategori').textScaler.scale(32),
        inExclusiveRange(32, 64),
      );
    });

    testWidgets('200%: a word is not broken beside a leading button', (
      tester,
    ) async {
      await pumpTitle(
        tester,
        'Tambah dari template',
        leading: button('Kembali'),
      );
      expectWholeWords(tester, 'Tambah dari template');
      final title = paragraph(tester, 'Tambah dari template');
      expect(title.didExceedMaxLines, isFalse);
      expect(title.textScaler.scale(32), greaterThanOrEqualTo(32));
    });

    testWidgets('200%: a title too long for two lines ends in an ellipsis', (
      tester,
    ) async {
      const long = 'Riwayat semua transaksi dari seluruh dompet bulan ini';
      await pumpTitle(tester, long);
      expect(paragraph(tester, long).didExceedMaxLines, isTrue);
      expect(paragraph(tester, long).textScaler.scale(32), 32);
      expectWholeWords(tester, long, shown: 2);
    });

    testWidgets('200%: a title whose words fit keeps the full scale', (
      tester,
    ) async {
      await pumpTitle(tester, 'Riwayat');
      expect(paragraph(tester, 'Riwayat').textScaler.scale(32), 64);
    });

    testWidgets('100%: the title keeps the theme size', (tester) async {
      await pumpTitle(
        tester,
        'Tambah dari template',
        leading: button('Kembali'),
        scale: 1,
      );
      final text = paragraph(tester, 'Tambah dari template');
      expect(text.textScaler.scale(32), 32);
      expect(text.text.style!.fontSize, 32);
      expectWholeWords(tester, 'Tambah dari template');
    });
  });
}
