import 'package:danasense/core/theme/app_colors.dart';
import 'package:danasense/core/theme/app_typography.dart';
import 'package:danasense/core/widgets/big_amount.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/theme_harness.dart';

void main() {
  testWidgets('Rp is smaller and dimmer; the text reads as formatRupiah', (
    tester,
  ) async {
    await pumpThemed(
      tester,
      BigAmount(
        12450000,
        textKey: const Key('n'),
        style: AppTypography.heroAmount,
        color: AppColors.light.ink,
        currencyStyle: AppTypography.heroCurrency,
        currencyColor: AppColors.light.ink2,
      ),
    );
    final text = tester.widget<Text>(find.byKey(const Key('n')));
    expect(text.textSpan!.toPlainText(), 'Rp12.450.000');
    final spans = (text.textSpan! as TextSpan).children!.cast<TextSpan>();
    expect(spans.first.text, 'Rp');
    expect(spans.first.style!.fontSize, 22);
    expect(spans.first.style!.color, AppColors.light.ink2);
    expect(spans.last.style!.fontSize, 44);
    expect(spans.last.style!.color, AppColors.light.ink);
    expect(
      spans.last.style!.fontFeatures,
      contains(const FontFeature.tabularFigures()),
    );
  });

  testWidgets('a negative amount keeps its minus before Rp', (tester) async {
    await pumpThemed(
      tester,
      BigAmount(
        -50000,
        textKey: const Key('n'),
        style: AppTypography.heroAmount,
        color: AppColors.light.ink,
        currencyStyle: AppTypography.heroCurrency,
      ),
    );
    final text = tester.widget<Text>(find.byKey(const Key('n')));
    expect(text.textSpan!.toPlainText(), '-Rp50.000');
    final spans = (text.textSpan! as TextSpan).children!.cast<TextSpan>();
    expect(spans.first.text, '-Rp');
  });

  testWidgets('15 digits shrink to fit 300 dp', (tester) async {
    await pumpThemed(
      tester,
      Center(
        child: SizedBox(
          width: 300,
          child: BigAmount(
            999999999999999,
            textKey: const Key('n'),
            style: AppTypography.heroAmount,
            color: AppColors.light.ink,
            currencyStyle: AppTypography.heroCurrency,
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(
      tester.getRect(find.byKey(const Key('n'))).width,
      lessThanOrEqualTo(300),
    );
  });
}
