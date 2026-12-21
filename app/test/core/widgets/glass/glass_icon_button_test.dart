import 'package:danasense/core/widgets/glass/glass_icon_button.dart';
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
        child: GlassIconButton(
          icon: Icons.add_rounded,
          tooltip: 'Tambah transaksi',
          onPressed: () => taps++,
        ),
      ),
    );
    expect(tester.getSize(find.byType(GlassIconButton)), const Size(48, 48));
    expect(tester.getSize(find.byType(SolidSurface)), const Size(44, 44));
    expect(find.byType(BackdropFilter), findsNothing);
    await tester.tap(find.byTooltip('Tambah transaksi'));
    expect(taps, 1);
  });
}
