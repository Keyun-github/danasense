import 'package:danasense/core/widgets/feedback.dart';
import 'package:danasense/core/widgets/glass/glass_surface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/theme_harness.dart';

void main() {
  bool? result;

  Future<void> open(WidgetTester tester) async {
    result = null;
    await pumpThemed(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async => result = await confirm(
            context,
            title: 'Hapus dompet?',
            message: 'Tidak bisa dibatalkan.',
            action: 'Hapus',
          ),
          child: const Text('Buka'),
        ),
      ),
    );
    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();
  }

  testWidgets('confirm shows a blurred glass dialog and returns the choice', (
    tester,
  ) async {
    await open(tester);
    final glass = tester.widget<GlassSurface>(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(GlassSurface),
      ),
    );
    expect(glass.level, GlassLevel.strong);
    expect(glass.blur, isTrue);
    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(find.text('Hapus dompet?'), findsOneWidget);
    expect(find.text('Tidak bisa dibatalkan.'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Batal'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();
    expect(result, isTrue);

    await open(tester);
    await tester.tap(find.widgetWithText(TextButton, 'Batal'));
    await tester.pumpAndSettle();
    expect(result, isFalse);
  });

  testWidgets('the dialog title is a heading that names the route', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await open(tester);
    expect(
      tester.getSemantics(find.text('Hapus dompet?')),
      isSemantics(label: 'Hapus dompet?', isHeader: true, namesRoute: true),
    );
    // As for AlertDialog, the dialog route scopes what the title names.
    final ancestors = [
      for (
        var node = tester.getSemantics(find.text('Hapus dompet?')).parent;
        node != null;
        node = node.parent
      )
        node,
    ];
    expect(ancestors, anyElement(isSemantics(scopesRoute: true)));
    // The message is read on its own, not folded into the route name.
    expect(
      tester.getSemantics(find.text('Tidak bisa dibatalkan.')),
      isSemantics(label: 'Tidak bisa dibatalkan.'),
    );
    semantics.dispose();
  });

  testWidgets('high contrast: the dialog is solid', (tester) async {
    useHighContrast(tester);
    await open(tester);
    expect(find.byType(Dialog), findsOneWidget);
    expect(find.byType(BackdropFilter), findsNothing);
  });

  testWidgets('200% text on a short 360 dp phone: scrolls, actions reachable', (
    tester,
  ) async {
    useTextScale(tester, 2);
    result = null;
    await pumpThemed(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async => result = await confirm(
            context,
            title: 'Hapus transaksi?',
            message:
                'Saldo dompet akan menyesuaikan. Transaksi yang dihapus tidak '
                'bisa dikembalikan.',
            action: 'Hapus',
          ),
          child: const Text('Buka'),
        ),
      ),
      size: const Size(360, 480),
    );
    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });
}
