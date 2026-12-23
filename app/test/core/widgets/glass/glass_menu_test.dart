import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/core/widgets/glass/glass_menu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/theme_harness.dart';

void main() {
  late Rect anchorRect;
  int? result;

  Future<void> open(
    WidgetTester tester, {
    required Offset anchorAt,
    int count = 2,
    int? selected,
    bool destructiveLast = false,
    bool settle = true,
    List<GlassMenuItem<int>>? custom,
  }) async {
    result = null;
    final key = GlobalKey();
    await pumpThemed(
      tester,
      Stack(
        children: [
          Positioned(
            left: anchorAt.dx - 60,
            top: anchorAt.dy - 22,
            width: 120,
            height: 44,
            child: Builder(
              builder: (context) => TextButton(
                key: key,
                onPressed: () async {
                  final box =
                      key.currentContext!.findRenderObject()! as RenderBox;
                  anchorRect = box.localToGlobal(Offset.zero) & box.size;
                  result = await showGlassMenu<int>(
                    context,
                    anchor: anchorRect,
                    items:
                        custom ??
                        [
                          if (count == 2) ...[
                            GlassMenuItem(
                              value: 1,
                              label: 'Satu',
                              selected: selected == 1,
                            ),
                            GlassMenuItem(
                              value: 2,
                              label: 'Dua',
                              selected: selected == 2,
                            ),
                          ] else
                            for (var i = 0; i < count; i++)
                              GlassMenuItem(
                                value: i,
                                label: 'Item $i',
                                selected: selected == i,
                              ),
                          if (destructiveLast)
                            const GlassMenuItem(
                              value: -1,
                              label: 'Hapus',
                              destructive: true,
                            ),
                        ],
                  );
                },
                child: const Text('Buka'),
              ),
            ),
          ),
        ],
      ),
    );
    await tester.tap(find.byKey(key));
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }

  testWidgets('opens below the anchor and returns the tapped value', (
    tester,
  ) async {
    await open(tester, anchorAt: const Offset(200, 100));
    final panel = tester.getRect(find.byKey(const ValueKey('glass-menu')));
    expect(panel.top, greaterThanOrEqualTo(anchorRect.bottom));
    await tester.tap(find.text('Dua'));
    await tester.pumpAndSettle();
    expect(result, 2);
    expect(find.byKey(const ValueKey('glass-menu')), findsNothing);
  });

  testWidgets('near the bottom it opens above the anchor', (tester) async {
    await open(tester, anchorAt: const Offset(200, 760));
    expect(
      tester.getRect(find.byKey(const ValueKey('glass-menu'))).bottom,
      lessThanOrEqualTo(anchorRect.top),
    );
  });

  testWidgets('tapping outside closes it with null', (tester) async {
    await open(tester, anchorAt: const Offset(200, 100));
    await tester.tapAt(const Offset(10, 790));
    await tester.pumpAndSettle();
    expect(result, isNull);
    expect(find.text('Satu'), findsNothing);
  });

  testWidgets(
    'a long list stays within 400 dp and opens at the selected item',
    (tester) async {
      await open(
        tester,
        anchorAt: const Offset(200, 100),
        count: 30,
        selected: 25,
      );
      final panel = tester.getRect(find.byKey(const ValueKey('glass-menu')));
      expect(panel.height, lessThanOrEqualTo(400));
      expect(panel.contains(tester.getCenter(find.text('Item 25'))), isTrue);
      await tester.tap(find.text('Item 25'));
      await tester.pumpAndSettle();
      expect(result, 25);
    },
  );

  testWidgets('selected shows a check; destructive uses the danger color', (
    tester,
  ) async {
    await open(
      tester,
      anchorAt: const Offset(200, 100),
      selected: 1,
      destructiveLast: true,
    );
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('Hapus')).style!.color,
      AppColors.light.danger,
    );
  });

  testWidgets('the panel is blurred glass; high contrast makes it solid', (
    tester,
  ) async {
    await open(tester, anchorAt: const Offset(200, 100));
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('glass-menu')),
        matching: find.byType(BackdropFilter),
      ),
      findsOneWidget,
    );
    await tester.tapAt(const Offset(10, 790));
    await tester.pumpAndSettle();
    useHighContrast(tester);
    await open(tester, anchorAt: const Offset(200, 100));
    expect(find.byType(BackdropFilter), findsNothing);
  });

  testWidgets('reduce motion: fully shown after one frame', (tester) async {
    useReduceMotion(tester);
    await open(tester, anchorAt: const Offset(200, 100), settle: false);
    await tester.pump();
    expect(
      tester.getRect(find.byKey(const ValueKey('glass-menu'))).width,
      greaterThanOrEqualTo(262),
    );
    expect(
      tester
          .widgetList<FadeTransition>(
            find.ancestor(
              of: find.byKey(const ValueKey('glass-menu')),
              matching: find.byType(FadeTransition),
            ),
          )
          .every((f) => f.opacity.value == 1),
      isTrue,
    );
  });

  testWidgets('short labels give the minimum width of 262', (tester) async {
    await open(tester, anchorAt: const Offset(200, 100));
    expect(tester.getSize(find.byKey(const ValueKey('glass-menu'))).width, 262);
  });

  testWidgets('labels use the menu item style', (tester) async {
    await open(tester, anchorAt: const Offset(200, 100));
    final style = tester.widget<Text>(find.text('Satu')).style!;
    expect(style.fontSize, 16);
    expect(style.fontWeight, FontWeight.w600);
    expect(style.color, AppColors.of(tester.element(find.text('Satu'))).ink);
  });

  testWidgets('a longer label widens the panel, up to 320', (tester) async {
    await open(
      tester,
      anchorAt: const Offset(200, 100),
      custom: const [
        GlassMenuItem(
          value: 1,
          label: 'Kebutuhan rumah tangga bulanan',
          depth: 1,
        ),
      ],
    );
    final width = tester
        .getSize(find.byKey(const ValueKey('glass-menu')))
        .width;
    expect(width, greaterThan(262));
    expect(width, lessThanOrEqualTo(320));
  });

  testWidgets('a very long label stops at 320', (tester) async {
    await open(
      tester,
      anchorAt: const Offset(200, 100),
      custom: [GlassMenuItem(value: 1, label: 'Kebutuhan ' * 6)],
    );
    expect(tester.getSize(find.byKey(const ValueKey('glass-menu'))).width, 320);
  });

  testWidgets('opening at the last item never overshoots the scroll extent', (
    tester,
  ) async {
    await open(
      tester,
      anchorAt: const Offset(200, 100),
      count: 30,
      selected: 29,
      settle: false,
    );
    ScrollPosition position() => tester
        .state<ScrollableState>(
          find.descendant(
            of: find.byKey(const ValueKey('glass-menu')),
            matching: find.byType(Scrollable),
          ),
        )
        .position;
    await tester.pump(const Duration(milliseconds: 300));
    expect(position().pixels, lessThanOrEqualTo(position().maxScrollExtent));
    await tester.pumpAndSettle();
    expect(position().pixels, position().maxScrollExtent);
    final panel = tester.getRect(find.byKey(const ValueKey('glass-menu')));
    expect(panel.contains(tester.getCenter(find.text('Item 29'))), isTrue);
  });

  testWidgets('a disabled item stays open, returns nothing, and reads as '
      'disabled', (tester) async {
    result = null;
    var done = false;
    await pumpThemed(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            result = await showGlassMenu<int>(
              context,
              anchor: const Rect.fromLTWH(100, 100, 120, 44),
              items: const [
                GlassMenuItem(value: 1, label: 'A', enabled: false),
                GlassMenuItem(value: 2, label: 'B'),
              ],
            );
            done = true;
          },
          child: const Text('Buka'),
        ),
      ),
    );
    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();

    final ink = find.ancestor(
      of: find.text('A'),
      matching: find.byType(InkWell),
    );
    // Both the label and the blank end of the row.
    await tester.tap(find.text('A'));
    await tester.tapAt(tester.getRect(ink.first).centerRight.translate(-8, 0));
    await tester.pumpAndSettle();
    expect(find.text('B'), findsOneWidget);
    expect(done, isFalse);
    expect(tester.widget<InkWell>(ink.first).onTap, isNull);
    expect(
      tester.widget<Text>(find.text('A')).style!.color,
      AppColors.light.ink3,
    );
    expect(
      tester.getSemantics(find.text('A')),
      isSemantics(isButton: true, hasEnabledState: true, isEnabled: false),
    );

    await tester.tap(find.text('B'));
    await tester.pumpAndSettle();
    expect(done, isTrue);
    expect(result, 2);
  });

  testWidgets('a huge amount shrinks so the label stays readable at 200%', (
    tester,
  ) async {
    useTextScale(tester, 2);
    await open(
      tester,
      anchorAt: const Offset(200, 200),
      custom: const [
        GlassMenuItem(
          value: 1,
          label: 'BCA',
          trailing: ' · Rp999.999.999.999.999',
          selected: true,
        ),
        GlassMenuItem(value: 2, label: 'GoPay', trailing: ' · Rp1.000'),
      ],
    );
    expect(tester.takeException(), isNull);
    final panel = tester.getRect(find.byKey(const ValueKey('glass-menu')));
    final check = tester.getRect(find.byIcon(Icons.check_rounded));
    final amount = tester.getRect(find.text(' · Rp999.999.999.999.999'));
    expect(tester.getSize(find.text('BCA')).width, greaterThanOrEqualTo(60));
    expect(amount.right, lessThanOrEqualTo(check.left));
    expect(check.right, lessThanOrEqualTo(panel.right));
  });
}
