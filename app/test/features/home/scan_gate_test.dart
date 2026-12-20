import 'package:danasense/app/router.dart';
import 'package:danasense/app/setup_status.dart';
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

  testWidgets('complete: Scan says it is coming', (tester) async {
    await pumpGate(tester, wallet: true, category: true);
    expect(find.byIcon(Icons.document_scanner), findsOneWidget);

    await tester.tap(find.text('Scan'));
    await tester.pump();
    expect(find.text('Segera hadir'), findsOneWidget);
  });
}
