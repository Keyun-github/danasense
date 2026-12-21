import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('every bundled weight loads', (tester) async {
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
      final data = await tester.runAsync(
        () => rootBundle.load(
          'assets/fonts/plus_jakarta_sans/PlusJakartaSans-$w.ttf',
        ),
      );
      expect(data!.lengthInBytes, greaterThan(100000), reason: w);
    }
  });
}
