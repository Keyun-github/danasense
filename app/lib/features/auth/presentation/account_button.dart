import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/glass/glass_menu.dart';
import '../../../core/widgets/solid/round_icon_button.dart';
import '../data/auth_repository.dart';

/// A round "Akun" button that opens a small menu with "Keluar". The router
/// returns to the sign-in screen by itself once signed out.
class AccountButton extends ConsumerWidget {
  const AccountButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The Builder gives the menu the button's own box to anchor to.
    return Builder(
      builder: (buttonContext) => RoundIconButton(
        icon: Icons.person_outline_rounded,
        tooltip: 'Akun',
        onPressed: () async {
          final box = buttonContext.findRenderObject()! as RenderBox;
          final anchor = box.localToGlobal(Offset.zero) & box.size;
          final picked = await showGlassMenu<bool>(
            buttonContext,
            anchor: anchor,
            items: const [GlassMenuItem(value: true, label: 'Keluar')],
          );
          if (picked ?? false) {
            await ref.read(authRepositoryProvider).signOut();
          }
        },
      ),
    );
  }
}
