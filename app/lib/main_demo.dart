import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'core/theme/font_licenses.dart';
import 'demo/browser.dart';
import 'demo/demo_app.dart';

/// The web demo for the portfolio. `tools/demo/build.sh` builds it; the Android
/// app starts in `main.dart` and has none of this.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicenses();
  await initializeDateFormatting('id_ID');
  runApp(
    await buildDemoApp(
      clock: DateTime.now,
      files: const BrowserFileSaver(),
      openSource: openSourcePage,
    ),
  );
}
