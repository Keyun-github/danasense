/// Build-time configuration, passed with
/// `flutter run --dart-define-from-file=env/dev.json`.
///
/// Only public values belong here (Supabase URL + publishable key, Google
/// Web Client ID). Secrets such as GEMINI_API_KEY live in Supabase secrets and
/// never in the app.
class AppConfig {
  const AppConfig({
    required this.supabaseUrl,
    required this.supabasePublishableKey,
    required this.googleWebClientId,
    this.googleIosClientId,
  });

  factory AppConfig.fromEnvironment() {
    const iosClientId = String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');
    return const AppConfig(
      supabaseUrl: String.fromEnvironment('SUPABASE_URL'),
      supabasePublishableKey: String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY'),
      googleWebClientId: String.fromEnvironment('GOOGLE_WEB_CLIENT_ID'),
      googleIosClientId: iosClientId == '' ? null : iosClientId,
    );
  }

  final String supabaseUrl;
  final String supabasePublishableKey;

  /// OAuth client of type "Web application" in Google Cloud. Android uses it
  /// as `serverClientId` so the ID token is issued for Supabase.
  final String googleWebClientId;

  /// OAuth client of type "iOS". Only needed once the iOS port starts.
  final String? googleIosClientId;

  /// Names of required values that are missing.
  List<String> get missingKeys => [
        if (supabaseUrl.isEmpty) 'SUPABASE_URL',
        if (supabasePublishableKey.isEmpty) 'SUPABASE_PUBLISHABLE_KEY',
        if (googleWebClientId.isEmpty) 'GOOGLE_WEB_CLIENT_ID',
      ];
}
