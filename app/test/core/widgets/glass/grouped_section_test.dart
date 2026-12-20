import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/core/widgets/glass/glass_surface.dart';
import 'package:danasense/core/widgets/glass/grouped_section.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/theme_harness.dart';

void main() {
  testWidgets('a frost box with inset separators between rows', (tester) async {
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
    expect(
      tester.widget<GlassSurface>(find.byType(GlassSurface)).level,
      GlassLevel.frost,
    );
  });

  testWidgets('one row has no separator', (tester) async {
    await pumpThemed(tester, const GroupedSection(children: [Text('A')]));
    expect(find.byType(Divider), findsNothing);
  });

  testWidgets('separators are hairlines normally', (tester) async {
    await pumpThemed(
      tester,
      const GroupedSection(children: [Text('A'), Text('B')]),
    );
    final d = tester.widget<Divider>(find.byType(Divider));
    expect(d.thickness, 0.5);
    expect(d.color, isNull);
  });

  testWidgets('high contrast: separators are firmer', (tester) async {
    useHighContrast(tester);
    await pumpThemed(
      tester,
      const GroupedSection(children: [Text('A'), Text('B')]),
    );
    final d = tester.widget<Divider>(find.byType(Divider));
    expect(d.thickness, 1);
    expect(d.height, 1);
    expect(d.color, AppColors.light.solidBorder);
  });
}
