import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/core/widgets/solid/round_icon_button.dart';
import 'package:danasense/core/widgets/solid/solid_surface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/theme_harness.dart';

void main() {
  testWidgets('a 48-dp target with a 44-dp solid circle and a tooltip', (
    tester,
  ) async {
    var taps = 0;
    await pumpThemed(
      tester,
      Center(
        child: RoundIconButton(
          icon: Icons.add_rounded,
          tooltip: 'Tambah transaksi',
          onPressed: () => taps++,
        ),
      ),
    );
    expect(tester.getSize(find.byType(RoundIconButton)), const Size(48, 48));
    expect(tester.getSize(find.byType(SolidSurface)), const Size(44, 44));
    expect(
      tester.widget<SolidSurface>(find.byType(SolidSurface)).color,
      AppColors.light.roundButton,
    );
    expect(find.byType(BackdropFilter), findsNothing);
    await tester.tap(find.byTooltip('Tambah transaksi'));
    expect(taps, 1);
  });

  testWidgets('a custom colour tints the icon', (tester) async {
    await pumpThemed(
      tester,
      Center(
        child: RoundIconButton(
          icon: Icons.delete_outline_rounded,
          tooltip: 'Hapus',
          color: Colors.red,
          onPressed: () {},
        ),
      ),
    );
    final icon = tester.widget<Icon>(find.byIcon(Icons.delete_outline_rounded));
    final button = tester.widget<IconButton>(find.byType(IconButton));
    expect(button.color ?? icon.color, Colors.red);
  });
}
