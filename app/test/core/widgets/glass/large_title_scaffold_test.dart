import 'package:danasense/core/widgets/solid/round_icon_button.dart';
import 'package:danasense/core/widgets/glass/large_title_scaffold.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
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
}
