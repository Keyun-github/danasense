import 'package:danasense/core/widgets/trailing_amount.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/theme_harness.dart';

void main() {
  testWidgets('amounts use tabular figures and the given color', (
    tester,
  ) async {
    await pumpThemed(
      tester,
      const TrailingAmount('Rp25.000', color: Color(0xFF123456)),
    );
    final style = tester.widget<Text>(find.text('Rp25.000')).style!;
    expect(style.fontFeatures, contains(const FontFeature.tabularFigures()));
    expect(style.color, const Color(0xFF123456));
  });
}
