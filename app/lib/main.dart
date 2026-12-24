import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter/services.dart' show SystemChrome, SystemUiMode;
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
import 'app/config.dart';
import 'core/theme/font_licenses.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/budgets/data/budget_repository.dart';
import 'features/budgets/data/supabase_budget_repository.dart';
import 'features/categories/data/category_repository.dart';
import 'features/categories/data/supabase_category_repository.dart';
import 'features/export/data/file_saver.dart';
import 'features/reports/data/report_repository.dart';
import 'features/reports/data/supabase_report_repository.dart';
import 'features/scan/data/device_photo_source.dart';
import 'features/scan/data/receipt_photo_source.dart';
import 'features/scan/data/scan_repository.dart';
import 'features/scan/data/shared_photo_source.dart';
import 'features/scan/data/supabase_scan_repository.dart';
import 'features/transactions/data/supabase_transaction_repository.dart';
import 'features/transactions/data/transaction_repository.dart';
import 'features/wallets/data/supabase_wallet_repository.dart';
import 'features/wallets/data/wallet_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicenses();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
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

  final client = Supabase.instance.client;
  runApp(
    ProviderScope(
      // A failed load shows "Coba lagi" instead of retrying silently.
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(
          SupabaseGoogleAuthRepository(
            auth: client.auth,
            googleSignIn: GoogleSignIn.instance,
          ),
        ),
        walletRepositoryProvider.overrideWithValue(
          SupabaseWalletRepository(client),
        ),
        categoryRepositoryProvider.overrideWithValue(
          SupabaseCategoryRepository(client),
        ),
        transactionRepositoryProvider.overrideWithValue(
          SupabaseTransactionRepository(client),
        ),
        budgetRepositoryProvider.overrideWithValue(
          SupabaseBudgetRepository(client),
        ),
        reportRepositoryProvider.overrideWithValue(
          SupabaseReportRepository(client),
        ),
        fileSaverProvider.overrideWithValue(const ChannelFileSaver()),
        scanRepositoryProvider.overrideWithValue(
          SupabaseScanRepository(client),
        ),
        receiptPhotoSourceProvider.overrideWithValue(DevicePhotoSource()),
        sharedPhotoSourceProvider.overrideWithValue(ChannelSharedPhotoSource()),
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
