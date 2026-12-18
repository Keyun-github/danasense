import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
import 'app/config.dart';
import 'features/auth/data/auth_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');

  final config = AppConfig.fromEnvironment();
  if (config.missingKeys.isNotEmpty) {
    runApp(_MissingConfigApp(missing: config.missingKeys));
    return;
  }

  await Supabase.initialize(
    url: config.supabaseUrl,
    publishableKey: config.supabasePublishableKey,
  );
  await SupabaseGoogleAuthRepository.initializeGoogle(
    webClientId: config.googleWebClientId,
    iosClientId: config.googleIosClientId,
  );

  runApp(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(
          SupabaseGoogleAuthRepository(
            auth: Supabase.instance.client.auth,
            googleSignIn: GoogleSignIn.instance,
          ),
        ),
      ],
      child: const DanaSenseApp(),
    ),
  );
}

/// Shown when the app was started without `--dart-define-from-file`.
class _MissingConfigApp extends StatelessWidget {
  const _MissingConfigApp({required this.missing});
  final List<String> missing;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Konfigurasi belum lengkap: ${missing.join(', ')}.\n\n'
              'Jalankan dengan:\n'
              'flutter run --dart-define-from-file=env/dev.json',
            ),
          ),
        ),
      ),
    );
  }
}
