import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/auth/application/current_user.dart';
import '../features/categories/application/categories_controller.dart';
import '../features/categories/domain/category.dart';
import '../features/wallets/application/wallets_controller.dart';

/// What [userId] has set up so far. Decides between onboarding and the app,
/// and whether Scan is unlocked.
class SetupStatus {
  const SetupStatus({
    required this.userId,
    required this.hasActiveWallet,
    required this.hasActiveExpenseCategory,
  });

  final String? userId;
  final bool hasActiveWallet;
  final bool hasActiveExpenseCategory;

  bool get isComplete => hasActiveWallet && hasActiveExpenseCategory;

  @override
  bool operator ==(Object other) =>
      other is SetupStatus &&
      other.userId == userId &&
      other.hasActiveWallet == hasActiveWallet &&
      other.hasActiveExpenseCategory == hasActiveExpenseCategory;

  @override
  int get hashCode =>
      Object.hash(userId, hasActiveWallet, hasActiveExpenseCategory);
}

/// Follows the loaded wallets and categories, so it updates after every write.
final setupStatusProvider = FutureProvider<SetupStatus>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  final wallets = ref.watch(walletsProvider.future);
  final categories = ref.watch(categoriesProvider.future);
  await Future.wait([wallets, categories]);
  return SetupStatus(
    userId: userId,
    hasActiveWallet: (await wallets).any((w) => !w.archived),
    hasActiveExpenseCategory: (await categories).any(
      (c) => !c.archived && c.type == CategoryType.expense,
    ),
  );
});

/// After a failed load the old value may be outdated, so it is unknown.
SetupStatus? knownSetup(AsyncValue<SetupStatus> setup) =>
    setup.hasError ? null : setup.value;
