import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// A title on up to two lines. It shrinks as far as needed to keep its longest
/// word whole. It also gives up size, but never below [minScale] times its
/// normal size, to show the whole title in the space it has before it resorts
/// to the ellipsis.
class FittedTitle extends StatelessWidget {
  const FittedTitle(
    this.title, {
    super.key,
    required this.style,
    this.textAlign,
    this.minScale = 1,
  });

  final String title;
  final TextStyle style;
  final TextAlign? textAlign;
  final double minScale;

  /// The scale that shows the title inside [space].
  double _fit(BuildContext context, BoxConstraints space) {
    var drawn = DefaultTextStyle.of(context).style.merge(style);
    if (MediaQuery.boldTextOf(context)) {
      drawn = drawn.merge(const TextStyle(fontWeight: FontWeight.bold));
    }
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      locale: Localizations.maybeLocaleOf(context),
    );
    void layout(String text, double factor, {double width = double.infinity}) {
      painter
        ..text = TextSpan(text: text, style: drawn)
        ..textScaler = TextScaler.linear(factor)
        ..layout(maxWidth: width);
    }

    final size = style.fontSize!;
    var factor = MediaQuery.textScalerOf(context).scale(size) / size;

    var widest = 0.0;
    for (final word in title.split(RegExp(r'\s+'))) {
      layout(word, factor);
      widest = math.max(widest, painter.width);
    }
    if (widest > space.maxWidth) factor *= space.maxWidth / widest;

    painter.maxLines = 2;
    while (factor > minScale) {
      layout(title, factor, width: space.maxWidth);
      if (!painter.didExceedMaxLines && painter.height <= space.maxHeight) {
        break;
      }
      factor = math.max(minScale, factor * 0.95);
    }
    painter.dispose();
    return factor;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => Text(
        title,
        style: style,
        textAlign: textAlign,
        textScaler: TextScaler.linear(_fit(context, constraints)),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
