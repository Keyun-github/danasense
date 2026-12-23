import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/solid/round_icon_button.dart';
import '../data/auth_repository.dart';

/// Title row action. The router returns to the sign-in screen by itself.
class SignOutButton extends ConsumerWidget {
  const SignOutButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return RoundIconButton(
      key: const Key('sign-out'),
      icon: Icons.logout_rounded,
      tooltip: 'Keluar',
      onPressed: () => ref.read(authRepositoryProvider).signOut(),
    );
  }
}
