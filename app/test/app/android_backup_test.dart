import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _main = 'android/app/src/main';

/// The sign-in must not travel to Google Drive or to another phone.
void main() {
  const modes = ['cloud-backup', 'device-transfer', 'cross-platform-transfer'];
  const domains = [
    'root',
    'file',
    'database',
    'sharedpref',
    'external',
    'device_root',
    'device_file',
    'device_database',
    'device_sharedpref',
  ];

  test('Android backs nothing up', () {
    final manifest = File('$_main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, contains('android:allowBackup="false"'));
    expect(
      manifest,
      contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
    );
  });

  // A missing section means: copy everything.
  for (final mode in modes) {
    test('$mode takes nothing along', () {
      final rules = File('$_main/res/xml/data_extraction_rules.xml')
          .readAsStringSync();
      final section = RegExp(
        '<$mode[^>]*>(.*?)</$mode>',
        dotAll: true,
      ).firstMatch(rules)!;
      for (final domain in domains) {
        expect(
          section[1],
          contains('<exclude domain="$domain" path="." />'),
          reason: domain,
        );
      }
      expect(section[1], isNot(contains('<include')));
    });
  }
}
