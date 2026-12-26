import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import 'demo_mode.dart';
import 'router.dart';
import 'shared_photo_gate.dart';

class DanaSenseApp extends ConsumerWidget {
  const DanaSenseApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'DanaSense',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(Brightness.light),
      darkTheme: buildAppTheme(Brightness.dark),
      themeMode: ThemeMode.system,
      locale: const Locale('id', 'ID'),
      supportedLocales: const [Locale('id', 'ID')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      // On a laptop the months of Riwayat are out of reach without this.
      scrollBehavior: ref.watch(demoModeProvider) == null
          ? null
          : const MaterialScrollBehavior().copyWith(
              dragDevices: PointerDeviceKind.values.toSet(),
            ),
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => SharedPhotoGate(child: child!),
    );
  }
}
