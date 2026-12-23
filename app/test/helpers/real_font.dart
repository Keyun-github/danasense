import 'package:danasense/core/theme/app_typography.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Loads the app font. The default test font is 1 em per glyph, far wider than
/// the app font. A loaded font stays loaded for the rest of the test file, so
/// use this from a file of its own or from a last group.
Future<void> loadAppFont() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final loader = FontLoader(AppTypography.family);
  for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    loader.addFont(
      rootBundle.load(
        'assets/fonts/plus_jakarta_sans/PlusJakartaSans-$weight.ttf',
      ),
    );
  }
  await loader.load();
}

/// Each word shown starts and ends on the same line. A word cut off by the
/// ellipsis has no boxes; [shown] says how many words must be on screen.
void expectWholeWords(WidgetTester tester, String label, {int? shown}) {
  final text = tester.renderObject<RenderParagraph>(find.text(label));
  final words = RegExp(r'\S+').allMatches(label).toList();
  for (final word in words.take(shown ?? words.length)) {
    List<TextBox> boxes(int offset) => text.getBoxesForSelection(
      TextSelection(baseOffset: offset, extentOffset: offset + 1),
    );
    final first = boxes(word.start);
    final last = boxes(word.end - 1);
    expect(first, isNotEmpty, reason: '${word[0]} is cut off');
    expect(last, isNotEmpty, reason: '${word[0]} is cut off');
    expect(last.first.top, first.first.top, reason: '${word[0]} is split');
  }
}
