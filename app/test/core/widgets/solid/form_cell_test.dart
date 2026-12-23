import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/core/widgets/solid/form_cell.dart';
import 'package:danasense/core/widgets/solid/solid_surface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/theme_harness.dart';

void main() {
  testWidgets('a borderless cell-coloured box, radius 22', (tester) async {
    await pumpThemed(tester, const FormCell(children: [Text('A')]));
    final surface = tester.widget<SolidSurface>(find.byType(SolidSurface));
    expect(surface.color, AppColors.light.sheetCell);
    expect(surface.bordered, isFalse);
    expect(
      (surface.shape as RoundedSuperellipseBorder).borderRadius,
      const BorderRadius.all(Radius.circular(22)),
    );
    expect(find.byType(Divider), findsNothing);
  });

  testWidgets('1-dp separators between rows, indented 16', (tester) async {
    await pumpThemed(
      tester,
      const FormCell(children: [Text('A'), Text('B'), Text('C')]),
    );
    final dividers = tester.widgetList<Divider>(find.byType(Divider)).toList();
    expect(dividers, hasLength(2));
    for (final d in dividers) {
      expect((d.height, d.thickness, d.indent), (1.0, 1.0, 16.0));
      expect(d.color, AppColors.light.separator);
    }
  });

  testWidgets('dark: the dark cell colour', (tester) async {
    useDarkMode(tester);
    await pumpThemed(tester, const FormCell(children: [Text('A')]));
    expect(
      tester.widget<SolidSurface>(find.byType(SolidSurface)).color,
      AppColors.dark.sheetCell,
    );
  });

  testWidgets('high contrast: separators are firm', (tester) async {
    useHighContrast(tester);
    await pumpThemed(tester, const FormCell(children: [Text('A'), Text('B')]));
    expect(
      tester.widget<Divider>(find.byType(Divider)).color,
      AppColors.light.firmBorder,
    );
  });

  testWidgets('cellFieldDecoration shows its error text', (tester) async {
    await pumpThemed(
      tester,
      FormCell(
        children: [
          TextField(
            maxLength: 40,
            decoration: cellFieldDecoration(
              labelText: 'Nama',
              errorText: 'Nama wajib diisi',
              counterText: '',
            ),
          ),
        ],
      ),
    );
    expect(find.text('Nama wajib diisi'), findsOneWidget);
    expect(find.text('0/40'), findsNothing);
  });
}
