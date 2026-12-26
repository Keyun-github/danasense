import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/demo_mode.dart';
import '../../../core/widgets/glass/glass_menu.dart';
import '../../../core/widgets/solid/round_icon_button.dart';
import '../../export/presentation/export_csv.dart';
import '../data/auth_repository.dart';

enum _Action { exportCsv, openSource, signOut }

/// A round "Akun" button that opens a small menu with "Ekspor CSV" and
/// "Keluar". The router returns to the sign-in screen by itself once signed out.
/// The web demo has no sign-in, so there it links to the code instead.
class AccountButton extends ConsumerStatefulWidget {
  const AccountButton({super.key});

  @override
  ConsumerState<AccountButton> createState() => _AccountButtonState();
}

class _AccountButtonState extends ConsumerState<AccountButton> {
  bool _exporting = false;

  Future<void> _export() async {
    setState(() => _exporting = true);
    await exportCsv(context, ref);
    if (mounted) setState(() => _exporting = false);
  }

  @override
  Widget build(BuildContext context) {
    final demo = ref.watch(demoModeProvider);
    // The Builder gives the menu the button's own box to anchor to.
    return Builder(
      builder: (buttonContext) => RoundIconButton(
        icon: Icons.person_outline_rounded,
        tooltip: 'Akun',
        onPressed: () async {
          final box = buttonContext.findRenderObject()! as RenderBox;
          final anchor = box.localToGlobal(Offset.zero) & box.size;
          final picked = await showGlassMenu<_Action>(
            buttonContext,
            anchor: anchor,
            items: [
              // The "save as" screen is only connected on Android. In the demo
              // the browser downloads the file.
              if (demo != null ||
                  defaultTargetPlatform == TargetPlatform.android)
                GlassMenuItem(
                  value: _Action.exportCsv,
                  label: 'Ekspor CSV',
                  enabled: !_exporting,
                ),
              if (demo != null)
                const GlassMenuItem(
                  value: _Action.openSource,
                  label: 'Lihat kode di GitHub',
                )
              else
                const GlassMenuItem(value: _Action.signOut, label: 'Keluar'),
            ],
          );
          if (!mounted) return;
          switch (picked) {
            case _Action.exportCsv:
              await _export();
            case _Action.openSource:
              demo?.openSource();
            case _Action.signOut:
              await ref.read(authRepositoryProvider).signOut();
            case null:
          }
        },
      ),
    );
  }
}
