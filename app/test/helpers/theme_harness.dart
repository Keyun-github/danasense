import 'package:danasense/core/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Pumps [child] in a themed [MaterialApp] that follows the test platform's
/// brightness, like the real app does.
Future<void> pumpThemed(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(400, 800),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(Brightness.light),
      darkTheme: buildAppTheme(Brightness.dark),
      themeMode: ThemeMode.system,
      home: Scaffold(body: child),
    ),
  );
}

void useDarkMode(WidgetTester tester) {
  tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
}

/// Keeps the other accessibility flag when both are used in one test.
void _setFeatures(
  WidgetTester tester, {
  bool? highContrast,
  bool? disableAnimations,
}) {
  final current = tester.platformDispatcher.accessibilityFeatures;
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(
        highContrast: highContrast ?? current.highContrast,
        disableAnimations: disableAnimations ?? current.disableAnimations,
      );
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

void useHighContrast(WidgetTester tester) =>
    _setFeatures(tester, highContrast: true);

void useReduceMotion(WidgetTester tester) =>
    _setFeatures(tester, disableAnimations: true);

void useTextScale(WidgetTester tester, double scale) {
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// A system navigation inset, as on a phone with a 3-button bar.
void useBottomInset(WidgetTester tester, double inset) {
  tester.view.padding = FakeViewPadding(bottom: inset);
  tester.view.viewPadding = FakeViewPadding(bottom: inset);
  addTearDown(tester.view.resetPadding);
  addTearDown(tester.view.resetViewPadding);
}
