import 'package:danasense/core/errors.dart';
import 'package:flutter_test/flutter_test.dart';

/// A refusal with the database's error [code], and the text the app has for it.
Matcher fails(String code) => throwsA(
  isA<AppFailure>()
      .having((failure) => failure.code, 'code', code)
      .having(
        (failure) => failure.message,
        'message',
        isNot('Terjadi kesalahan. Coba lagi.'),
      ),
);
