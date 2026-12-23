import 'package:danasense/app/router.dart';
import 'package:danasense/app/setup_status.dart';
import 'package:danasense/core/theme/app_theme.dart';
import 'package:danasense/features/home/scan_gate.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> pumpGate(
    WidgetTester tester, {
    required bool wallet,
    required bool category,
  }) => tester.pumpWidget(
    MaterialApp.router(
      theme: buildAppTheme(Brightness.light),
      routerConfig: GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => Scaffold(
              body: ScanGate(
                status: SetupStatus(
                  userId: 'u1',
                  hasActiveWallet: wallet,
                  hasActiveExpenseCategory: category,
                ),
              ),
            ),
          ),
          GoRoute(
            path: Routes.dompetBaru,
            builder: (_, _) => const Text('layar dompet baru'),
          ),
          GoRoute(
            path: Routes.scan,
            builder: (_, _) => const Text('layar scan'),
          ),
          GoRoute(
            path: Routes.kategori,
            builder: (_, _) => const Text('layar kategori'),
          ),
        ],
      ),
    ),
  );

  testWidgets('no wallet comes first, even without categories', (tester) async {
    await pumpGate(tester, wallet: false, category: false);
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);

    await tester.tap(find.text('Buat dompet dulu'));
    await tester.pumpAndSettle();
    expect(find.text('layar dompet baru'), findsOneWidget);
  });

  testWidgets('no expense category: points to Kategori', (tester) async {
    await pumpGate(tester, wallet: true, category: false);
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);

    await tester.tap(find.text('Buat kategori dulu'));
    await tester.pumpAndSettle();
    expect(find.text('layar kategori'), findsOneWidget);
  });

  testWidgets('complete: Scan opens the scan screen', (tester) async {
    await pumpGate(tester, wallet: true, category: true);
    expect(find.byIcon(Icons.document_scanner), findsOneWidget);

    await tester.tap(find.text('Scan'));
    await tester.pumpAndSettle();
    expect(find.text('layar scan'), findsOneWidget);
  });

  test('labelOf names each state', () {
    SetupStatus status(bool wallet, bool category) => SetupStatus(
      userId: 'u1',
      hasActiveWallet: wallet,
      hasActiveExpenseCategory: category,
    );
    expect(ScanGate.labelOf(status(false, false)), 'Buat dompet dulu');
    expect(ScanGate.labelOf(status(true, false)), 'Buat kategori dulu');
    expect(ScanGate.labelOf(status(true, true)), 'Scan');
  });
}
