import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/auth_repository.dart';

/// Id of the signed-in user, or null. Changes only when the user does, so
/// events such as token refreshes do not reload the user's data.
final currentUserIdProvider = NotifierProvider<CurrentUserId, String?>(
  CurrentUserId.new,
);

class CurrentUserId extends Notifier<String?> {
  @override
  String? build() {
    final auth = ref.watch(authRepositoryProvider);
    final subscription = auth.changes.listen(
      (_) => state = auth.currentUserId,
      // Supabase reports failed token refreshes here; the user is unchanged.
      onError: (Object _) {},
    );
    ref.onDispose(subscription.cancel);
    return auth.currentUserId;
  }
}
