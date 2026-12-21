import 'package:danasense/app/floating_tab_bar.dart';
import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/core/theme/app_theme.dart';
import 'package:danasense/core/widgets/glass/glass_surface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/theme_harness.dart';

const _names = ['Beranda', 'Riwayat', 'Kategori', 'Dompet'];

Future<void> _pumpBar(
  WidgetTester tester, {
  int index = 0,
  ValueChanged<int>? onSelect,
  Size size = const Size(400, 800),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(Brightness.light),
      darkTheme: buildAppTheme(Brightness.dark),
      home: Scaffold(
        extendBody: true,
        bottomNavigationBar: FloatingTabBar(
          currentIndex: index,
          onSelect: onSelect ?? (_) {},
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _bar() => find.byKey(const ValueKey('glass-tab-bar'));

void main() {
  testWidgets('only the active tab shows its name', (tester) async {
    await _pumpBar(tester);
    expect(
      find.descendant(of: _bar(), matching: find.text('Beranda')),
      findsOneWidget,
    );
    for (final other in _names.skip(1)) {
      expect(
        find.descendant(of: _bar(), matching: find.text(other)),
        findsNothing,
      );
    }
  });

  testWidgets('every tab is a labelled button; only the active is selected', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pumpBar(tester);
    for (final (i, name) in _names.indexed) {
      expect(
        tester.getSemantics(find.byKey(ValueKey('tab-$name'))),
        isSemantics(label: name, isButton: true, isSelected: i == 0),
      );
    }
    handle.dispose();
  });

  testWidgets('tapping a tab, or the active one, reports its index', (
    tester,
  ) async {
    final taps = <int>[];
    await _pumpBar(tester, onSelect: taps.add);
    await tester.tap(find.byKey(const ValueKey('tab-Kategori')));
    await tester.tap(find.byKey(const ValueKey('tab-Beranda')));
    expect(taps, [2, 0]);
  });

  testWidgets('a dark-glass capsule, 64 tall, hugging its tabs, centred', (
    tester,
  ) async {
    await _pumpBar(tester);
    final rect = tester.getRect(_bar());
    expect(rect.height, 64);
    expect(rect.center.dx, 200);
    expect(rect.width, lessThan(368));
    expect(
      find.descendant(of: _bar(), matching: find.byType(BackdropFilter)),
      findsOneWidget,
    );
    final glass = tester.widget<GlassSurface>(_bar());
    expect(glass.level, GlassLevel.dark);

    final colors = AppColors.of(tester.element(_bar()));
    final pill = tester.widget<DecoratedBox>(
      find.descendant(
        of: find.byKey(const ValueKey('tab-Beranda')),
        matching: find.byKey(const ValueKey('tab-pill')),
      ),
    );
    expect((pill.decoration as ShapeDecoration).color, colors.tabPill);
    final icon = tester.widget<Icon>(
      find.descendant(
        of: find.byKey(const ValueKey('tab-Riwayat')),
        matching: find.byType(Icon),
      ),
    );
    expect(icon.color, colors.tabIcon);
    expect(icon.icon, Icons.receipt_long_outlined);
  });

  testWidgets('130% text on 360 dp: every active tab fits', (tester) async {
    useTextScale(tester, 1.3);
    for (var i = 0; i < 4; i++) {
      await _pumpBar(tester, index: i, size: const Size(360, 640));
      expect(tester.takeException(), isNull);
      final r = tester.getRect(_bar());
      expect(r.left, greaterThanOrEqualTo(16));
      expect(r.right, lessThanOrEqualTo(344));
    }
  });

  testWidgets('reduce motion: the pill is at its new width after one frame', (
    tester,
  ) async {
    useReduceMotion(tester);
    await _pumpBar(tester);
    final before = tester.getRect(_bar()).width;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: Scaffold(
          extendBody: true,
          bottomNavigationBar: FloatingTabBar(
            currentIndex: 3,
            onSelect: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    final after = tester.getRect(_bar()).width;
    // Dompet is a longer name than Beranda, so the capsule is now wider.
    expect(after, isNot(before));
    await tester.pumpAndSettle();
    expect(tester.getRect(_bar()).width, after);
  });

  testWidgets('high contrast: opaque tabBarSolid, no blur, icons readable', (
    tester,
  ) async {
    useHighContrast(tester);
    await _pumpBar(tester);
    final colors = AppColors.of(tester.element(_bar()));
    final fill = tester.widget<DecoratedBox>(
      find.descendant(
        of: _bar(),
        matching: find.byKey(const ValueKey('glass-fill')),
      ),
    );
    expect((fill.decoration as ShapeDecoration).color, colors.tabBarSolid);
    expect(
      find.descendant(of: _bar(), matching: find.byType(BackdropFilter)),
      findsNothing,
    );
    final icon = Color.alphaBlend(colors.tabIcon, colors.tabBarSolid);
    double lum(Color c) => c.computeLuminance();
    final hi = lum(icon), lo = lum(colors.tabBarSolid);
    expect((hi + 0.05) / (lo + 0.05), greaterThanOrEqualTo(3));
  });
}
