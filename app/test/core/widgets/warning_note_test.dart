import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/core/widgets/warning_note.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/theme_harness.dart';

void main() {
  for (final dark in [false, true]) {
    testWidgets('an icon and the text, dark: $dark', (tester) async {
      if (dark) useDarkMode(tester);
      await pumpThemed(tester, const WarningNote('Periksa total ini.'));
      final colors = dark ? AppColors.dark : AppColors.light;
      expect(find.text('Periksa total ini.'), findsOneWidget);
      final icon = tester.widget<Icon>(
        find.byIcon(Icons.warning_amber_rounded),
      );
      expect(icon.color, colors.warning);
      expect(
        tester.widget<Text>(find.text('Periksa total ini.')).style!.color,
        colors.warning,
      );
    });
  }

  testWidgets('long text at 200% wraps inside a 320 px screen', (tester) async {
    useTextScale(tester, 2);
    await pumpThemed(
      tester,
      const WarningNote('Struk ini mungkin sudah dicatat.'),
      size: const Size(320, 640),
    );
    expect(tester.takeException(), isNull);
  });
}
