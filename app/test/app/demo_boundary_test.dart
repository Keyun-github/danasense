import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The Android app must not grow or change because of the web demo.
void main() {
  final directive = RegExp(r'''^\s*(import|export|part)\s+['"]([^'"]+)''');

  Iterable<File> dartFiles() =>
      Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'));

  test('nothing in the real app imports the demo', () {
    final offenders = <String>[];
    var checked = 0;
    for (final file in dartFiles()) {
      if (file.path.startsWith('lib/demo/')) continue;
      if (file.path == 'lib/main_demo.dart') continue;
      checked++;
      for (final line in file.readAsLinesSync()) {
        final target = directive.firstMatch(line)?[2];
        if (target != null &&
            (target.split('/').contains('demo') ||
                target.endsWith('main_demo.dart'))) {
          offenders.add('${file.path}: $line');
        }
      }
    }
    expect(checked, greaterThan(50));
    expect(offenders, isEmpty);
  });

  test('main.dart does not know the demo', () {
    expect(
      File('lib/main.dart').readAsStringSync().toLowerCase(),
      isNot(contains('demo')),
    );
  });
}
