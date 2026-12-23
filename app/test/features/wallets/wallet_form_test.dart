import 'dart:async';

import 'package:danasense/core/dates.dart';
import 'package:danasense/core/errors.dart';
import 'package:danasense/core/theme/app_theme.dart';
import 'package:danasense/core/widgets/glass/sheet_page.dart';
import 'package:danasense/features/wallets/domain/wallet.dart';
import 'package:danasense/features/wallets/presentation/wallet_form.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_wallet_repository.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/sheet_error.dart';
import '../../helpers/theme_harness.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  final now = DateTime(2026, 12, 19, 14, 30, 45);
  final submit = find.widgetWithText(FilledButton, 'Simpan');
  final name = find.widgetWithText(TextField, 'Nama dompet');

  Future<void> pumpForm(
    WidgetTester tester, {
    Wallet? initial,
    Future<void> Function(WalletDraft)? onSubmit,
    DateTime? picked,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(Brightness.light),
      home: Scaffold(
        body: SingleChildScrollView(
          child: WalletForm(
            initial: initial,
            submitLabel: 'Simpan',
            onSubmit: onSubmit ?? (_) async {},
            pickDateTime: (_, _) async => picked,
            now: () => now,
          ),
        ),
      ),
    ),
  );

  /// The form as its route shows it: a sheet page.
  Future<void> pumpSheet(
    WidgetTester tester, {
    String sheetTitle = 'Dompet baru',
    Wallet? initial,
    Future<void> Function(WalletDraft)? onSubmit,
    Size size = const Size(400, 800),
  }) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    return tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: WalletForm(
          sheetTitle: sheetTitle,
          initial: initial,
          onSubmit: onSubmit ?? (_) async {},
          now: () => now,
        ),
      ),
    );
  }

  bool enabled(WidgetTester tester) =>
      tester.widget<FilledButton>(submit).onPressed != null;

  testWidgets('needs a name', (tester) async {
    await pumpForm(tester);
    expect(enabled(tester), isFalse);
    expect(find.text('Nama wajib diisi'), findsNothing);

    await tester.enterText(name, '   ');
    await tester.pump();
    expect(find.text('Nama wajib diisi'), findsOneWidget);
    expect(enabled(tester), isFalse);

    await tester.enterText(name, 'BCA');
    await tester.pump();
    expect(find.text('Nama wajib diisi'), findsNothing);
    expect(enabled(tester), isTrue);
  });

  testWidgets('a new wallet defaults to Bank, Rp0 and the current minute', (
    tester,
  ) async {
    WalletDraft? saved;
    await pumpForm(tester, onSubmit: (draft) async => saved = draft);
    expect(find.text('Saldo saat ini'), findsOneWidget);
    expect(find.text('19 Des 2026, 14.30'), findsOneWidget);

    await tester.enterText(name, 'BCA');
    await tester.pump();
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(
      saved,
      WalletDraft(
        name: 'BCA',
        kind: WalletKind.bank,
        openingBalance: 0,
        openingBalanceAt: DateTime(2026, 12, 19, 14, 30),
      ),
    );
  });

  testWidgets('future opening date is rejected', (tester) async {
    await pumpForm(tester, picked: now.add(const Duration(hours: 1)));
    await tester.enterText(name, 'BCA');
    await tester.tap(find.byKey(const Key('opening-date')));
    await tester.pumpAndSettle();

    expect(find.text('Waktu tidak boleh di masa depan.'), findsOneWidget);
    expect(enabled(tester), isFalse);
  });

  testWidgets('Simpan is disabled while saving', (tester) async {
    final hold = Completer<void>();
    var calls = 0;
    await pumpForm(
      tester,
      onSubmit: (_) {
        calls++;
        return hold.future;
      },
    );
    await tester.enterText(name, 'BCA');
    await tester.pump();

    await tester.tap(submit);
    await tester.tap(submit);
    await tester.pump();
    await tester.tap(submit);
    expect(calls, 1);
    expect(enabled(tester), isFalse);

    // Saved: the screen is about to close, so a late tap must not save again.
    hold.complete();
    await tester.pumpAndSettle();
    expect(enabled(tester), isFalse);
  });

  testWidgets('editing prefills and keeps what is not changed', (tester) async {
    final initial = testWallet(
      name: 'GoPay',
      kind: WalletKind.ewallet,
      openingBalance: 1500000,
      openingBalanceAt: DateTime.utc(2026, 12, 1, 3, 15),
      balance: 900000,
    );
    WalletDraft? saved;
    await pumpForm(
      tester,
      initial: initial,
      onSubmit: (draft) async => saved = draft,
    );

    expect(find.text('GoPay'), findsOneWidget);
    expect(find.text('Saldo awal'), findsOneWidget);
    expect(find.text('1.500.000'), findsOneWidget);
    expect(find.text(formatDateTime(initial.openingBalanceAt)), findsOneWidget);

    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(
      saved,
      WalletDraft(
        name: 'GoPay',
        kind: WalletKind.ewallet,
        openingBalance: 1500000,
        openingBalanceAt: initial.openingBalanceAt,
      ),
    );
  });

  testWidgets('a rejected save shows why and can be retried', (tester) async {
    await pumpForm(
      tester,
      onSubmit: (_) async => throw const AppFailure('Pesan uji'),
    );
    await tester.enterText(name, 'BCA');
    await tester.pump();
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(find.text('Pesan uji'), findsOneWidget);
    expect(enabled(tester), isTrue);
  });

  testWidgets('sheet mode: Simpan sits in the header and follows the form', (
    tester,
  ) async {
    await pumpSheet(tester);
    expect(find.widgetWithText(SheetPage, 'Dompet baru'), findsOneWidget);
    expect(tester.getTopLeft(submit).dy, lessThan(tester.getTopLeft(name).dy));
    expect(enabled(tester), isFalse);

    await tester.enterText(name, 'BCA');
    await tester.pump();
    expect(enabled(tester), isTrue);
  });

  testWidgets('sheet mode: a failed save shows why above the first cell', (
    tester,
  ) async {
    await pumpSheet(
      tester,
      onSubmit: (_) async => throw const AppFailure('Pesan uji'),
    );
    await tester.enterText(name, 'BCA');
    await tester.pump();
    await tester.tap(submit);
    await tester.pumpAndSettle();

    final error = find.byKey(const Key('wallet-form-error'));
    expect(tester.getTopLeft(error).dy, lessThan(tester.getTopLeft(name).dy));
    expect(enabled(tester), isTrue);
  });

  testWidgets('sheet mode: a failed save scrolls back to the error', (
    tester,
  ) async {
    useTextScale(tester, 2);
    final wallets = FakeWalletRepository()
      ..failNext = const AppFailure('Pesan uji');
    await pumpSheet(
      tester,
      onSubmit: wallets.create,
      size: const Size(360, 780),
    );
    await tester.enterText(name, 'BCA');
    await tester.pump();
    await scrollSheetToEnd(tester);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expectErrorShown(tester, 'wallet-form-error');
  });

  testWidgets('the kind and the header fit 360 dp at 200% text', (
    tester,
  ) async {
    useTextScale(tester, 2);
    WalletDraft? saved;
    await pumpSheet(
      tester,
      sheetTitle: 'Ubah dompet',
      initial: testWallet(),
      onSubmit: (draft) async => saved = draft,
      size: const Size(360, 800),
    );
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Tunai'));
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(saved!.kind, WalletKind.cash);
  });

  testWidgets('the keyboard keeps the balance field in view and Simpan on '
      'screen', (tester) async {
    // 500 dp less a 200-dp keyboard leaves 300: the field starts below that.
    await pumpSheet(tester, size: const Size(400, 500));
    tester.view.viewInsets = const FakeViewPadding(bottom: 200);
    await tester.pumpAndSettle();
    final balance = find.widgetWithText(TextField, 'Saldo saat ini');
    expect(tester.getRect(balance).bottom, greaterThan(300));

    // The field's centre is behind the keyboard, so focus it without a tap
    // position: showKeyboard is what a tap would lead to.
    await tester.showKeyboard(balance);
    await tester.pumpAndSettle();

    expect(tester.getRect(balance).bottom, lessThanOrEqualTo(300));
    expect(tester.getRect(submit).top, greaterThanOrEqualTo(0));
  });
}
