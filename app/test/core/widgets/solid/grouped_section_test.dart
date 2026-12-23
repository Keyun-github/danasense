import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/core/widgets/solid/grouped_section.dart';
import 'package:danasense/core/widgets/solid/solid_surface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/theme_harness.dart';

void main() {
  testWidgets('a solid box with inset separators between rows', (tester) async {
    await pumpThemed(
      tester,
      GroupedSection(
        separatorIndent: 66,
        children: const [Text('A'), Text('B'), Text('C')],
      ),
    );
    final dividers = tester.widgetList<Divider>(find.byType(Divider)).toList();
    expect(dividers, hasLength(2));
    expect(dividers.every((d) => d.indent == 66), isTrue);
    expect(find.byType(SolidSurface), findsOneWidget);
  });

  testWidgets('separatorIndentFor sets each separator', (tester) async {
    await pumpThemed(
      tester,
      GroupedSection(
        separatorIndent: 66,
        separatorIndentFor: (i) => i * 10.0,
        children: const [Text('A'), Text('B'), Text('C')],
      ),
    );
    final dividers = tester.widgetList<Divider>(find.byType(Divider));
    expect([for (final d in dividers) d.indent], [10, 20]);
  });

  testWidgets('one row has no separator', (tester) async {
    await pumpThemed(tester, const GroupedSection(children: [Text('A')]));
    expect(find.byType(Divider), findsNothing);
  });

  testWidgets('a bordered card with 1-dp separators', (tester) async {
    await pumpThemed(
      tester,
      const GroupedSection(children: [Text('A'), Text('B')]),
    );
    expect(
      tester.widget<SolidSurface>(find.byType(SolidSurface)).bordered,
      isTrue,
    );
    final d = tester.widget<Divider>(find.byType(Divider));
    expect(d.thickness, 1);
    expect(d.height, 1);
    expect(d.color, AppColors.light.separator);
  });

  testWidgets('high contrast: separators are firm', (tester) async {
    useHighContrast(tester);
    await pumpThemed(
      tester,
      const GroupedSection(children: [Text('A'), Text('B')]),
    );
    final d = tester.widget<Divider>(find.byType(Divider));
    expect(d.thickness, 1);
    expect(d.color, AppColors.light.firmBorder);
  });
}
