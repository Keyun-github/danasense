import 'package:danasense/core/errors.dart';
import 'package:danasense/features/auth/data/auth_repository.dart';
import 'package:danasense/features/wallets/application/wallets_controller.dart';
import 'package:danasense/features/wallets/data/wallet_repository.dart';
import 'package:danasense/features/wallets/domain/wallet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_wallet_repository.dart';
import '../../helpers/fixtures.dart';

void main() {
  ProviderContainer containerWith(
    FakeWalletRepository wallets, {
    FakeAuthRepository? auth,
  }) {
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(
          auth ?? FakeAuthRepository(signedIn: true),
        ),
        walletRepositoryProvider.overrideWithValue(wallets),
      ],
    );
    addTearDown(container.dispose);
    container.listen(walletsProvider, (_, _) {});
    return container;
  }

  final draft = WalletDraft(
    name: 'Jago',
    kind: WalletKind.bank,
    openingBalance: 250000,
    openingBalanceAt: DateTime(2026, 12, 19, 14, 30),
  );

  test('signed out: empty, and the repository is not called', () async {
    final wallets = FakeWalletRepository(initial: [testWallet()])
      ..listError = const AppFailure('tidak boleh dipanggil');
    final container = containerWith(wallets, auth: FakeAuthRepository());

    expect(await container.read(walletsProvider.future), isEmpty);
    expect(wallets.calls, isEmpty);
  });

  test('create saves the draft and reloads', () async {
    final wallets = FakeWalletRepository(initial: [testWallet()]);
    final container = containerWith(wallets);
    await container.read(walletsProvider.future);

    await container.read(walletsProvider.notifier).create(draft);

    expect(wallets.lastDraft, draft);
    expect(container.read(walletsProvider).requireValue.map((w) => w.name), [
      'BCA',
      'Jago',
    ]);
  });

  test('a rejected write throws and keeps the list', () async {
    const failure = AppFailure('ditolak', code: 'DS102');
    final wallets = FakeWalletRepository(initial: [testWallet()]);
    final container = containerWith(wallets);
    final before = await container.read(walletsProvider.future);

    wallets.failNext = failure;
    await expectLater(
      container.read(walletsProvider.notifier).setArchived('w1', true),
      throwsA(failure),
    );

    expect(container.read(walletsProvider).requireValue, before);
  });

  test('setPrimary, update and delete reach the repository', () async {
    final wallets = FakeWalletRepository(
      initial: [
        testWallet(isPrimary: true),
        testWallet(id: 'w2', name: 'GoPay'),
      ],
    );
    final container = containerWith(wallets);
    final controller = container.read(walletsProvider.notifier);

    await controller.setPrimary('w2');
    await controller.edit('w1', draft);
    await controller.delete('w1');

    expect(wallets.calls, ['setPrimary:w2', 'update:w1', 'delete:w1']);
    expect(
      container.read(walletsProvider).requireValue.single.isPrimary,
      isTrue,
    );
  });

  test(
    'a saved write whose reload fails is not reported as a failed write',
    () async {
      final wallets = FakeWalletRepository();
      final container = containerWith(wallets);
      await container.read(walletsProvider.future);

      wallets.listError = const AppFailure('Tidak ada koneksi internet.');
      await container.read(walletsProvider.notifier).create(draft);

      expect(wallets.calls, ['create:Jago']);
      expect(container.read(walletsProvider).hasError, isTrue);
    },
  );

  test('lists reload when the user changes, not on every auth event', () async {
    final auth = FakeAuthRepository(signedIn: true);
    var builds = 0;
    final container = containerWith(FakeWalletRepository(), auth: auth);
    container.listen(walletsProvider, (_, next) {
      if (next.isLoading) builds++;
    });
    await container.read(walletsProvider.future);

    auth.emitChange();
    await pumpEventQueue();
    expect(builds, 0);

    await auth.signOut();
    await pumpEventQueue();
    expect(builds, 1);
  });
}
