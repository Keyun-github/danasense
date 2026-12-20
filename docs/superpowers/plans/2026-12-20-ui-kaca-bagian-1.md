# UI kaca Bagian 1 — Theme, glass components, tab bar, Riwayat — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The app follows the phone's light/dark setting with the Apple-style glass look: Inter type, the
two-tone ambient gradient, shared glass components, a floating glass tab bar, and a restyled Riwayat. The
other screens pick up the new theme but keep their layout until Part 2.

**Architecture:** Approach A of the spec: Material widgets stay (the tests find them) and are restyled
through one `ThemeData` per brightness, built from the spec's tokens (an `AppColors` theme extension and an
Inter type scale). New glass widgets live in `app/lib/core/widgets/glass/`. One `GlassSurface` draws all
three glass levels and is the only place that decides fill, blur, and high contrast. Riwayat moves onto a
`LargeTitleScaffold` (a sliver list with a collapsing glass bar), and a glass menu route replaces its
dropdowns.

**Tech Stack:** Flutter 3.50.3 / Dart 3.14.3, `material_ui` 1.5, Riverpod 3, go_router 18. Inter 4.1 static
TTFs are bundled as assets. No new packages.

**Spec:** `docs/superpowers/specs/2026-12-20-desain-ui-kaca-design.md`. This plan is Part 1 of §10 and
covers:
- §6 in full;
- §7 items 1–7;
- §8.1 items 2–3 and §8.3;
- §9;
- the §10 tests.

§7 items 8–9, §8.1 items 1 and 4, §8.2, and §8.4–§8.8 belong to Part 2.

## Global Constraints

- **Flutter and imports.** Flutter 3.50.3 stable (Dart 3.14.3). Material is imported only from
  `package:material_ui/material_ui.dart`; `dart:ui` only for `ImageFilter`.
- **No new packages.** Icons are Material `*_outlined` / `*_rounded` variants (§6.6).
- **Token values.** Values are exactly those in spec §6.1–§6.5. Values this plan adds where the spec is
  silent are marked **(plan)**.
- **Texts.** UI text is Indonesian and no existing title, label, or message changes. The only new text in
  Part 1 is the tooltip "Tambah transaksi" (§8.3).
- **Theme mode.** `MaterialApp` gets `theme`, `darkTheme`, and `themeMode: ThemeMode.system`.
- **Blur.** Real blur (`BackdropFilter`) is used only on the tab bar, the compact title bar, and the glass
  menu. Every other glass surface in Part 1 is unblurred (§6.3, performance rule).
- **Accessibility settings.** With high contrast (`MediaQuery.highContrastOf`), every glass surface is solid
  and unblurred. With reduce motion (`MediaQuery.disableAnimationsOf`), there are no fades or scales.
- **Tap targets.** Every icon button has a tooltip, and every touch target is at least 48 dp.
- **Width.** Content stays in `ContentWidth` (max 720 dp).
- **Money.** Money stays `int` and is shown through `formatRupiah` with tabular figures.
- **Done means green.** Commands run from `app/`. A task is done only when `flutter analyze` prints
  "No issues found!" and `flutter test` prints "All tests passed!".
- **Commits.** Work on branch `claude/zen-bohr-lcm299`, one commit per task, naming its paths. End each
  commit message with the two attribution lines from the session instructions. Never put a model name in
  a commit or a file. Task 8 pushes to that branch and to `development`.
- **Existing tests.** If the new type sizes only push a widget outside a test's 400×800 surface, enlarge
  that test's `size`. Never do this for a test about small phones or large text; fix the layout instead.
  Log each such change as a ledger ruling.

## Review Focus

1. **Text at 200% on a 360-dp phone.**
   - The Riwayat header, month capsule, chips, rows, and a `Rp999.999.999.999.999` amount must render with
     no overflow errors.
   - The large title may wrap to two lines.
   - Test: Task 7.
2. **A 48-dp system navigation inset.**
   - The last Riwayat row must stay reachable above the floating bar.
   - So must the FABs and last rows on Beranda, Kategori, and Dompet.
   - Tests: Tasks 5 and 7.
3. **High contrast with the compact bar and a menu showing.**
   - There is no `BackdropFilter` anywhere, and the surfaces are opaque.
   - Tests: Tasks 2, 4, and 7.
4. **Dark mode.**
   - Amounts use the dark tokens: expense `#F5F5F7`, income `#30D158`, transfer `#A1A1A6`.
   - Status-bar icons turn light.
   - Tests: Tasks 1, 6, and 7.
5. **A filter menu near the bottom edge, or with a long list.**
   - The menu flips above the chip, or scrolls within 400 dp, and opens at the selected item.
   - It never goes off-screen.
   - Tapping outside leaves the filter unchanged.
   - Tests: Task 4.

## Not in this part

- **Other screens.** Beranda, Dompet, Kategori, all forms, template, onboarding, sign-in, and loading keep
  their layout. They only get the theme, plus extra bottom room for the floating bar (Task 5).
- **Part 2 components.** Sheet-style pages, picker rows, the Akun menu, glass menus on ⋯ buttons, and the
  sheet page transition.
- **After Task 8, stop.** The user runs Part 1 on their phone (§10) before Part 2 is planned.

## File structure

```
app/assets/fonts/inter/            Inter 4.1: 9 static TTFs + LICENSE.txt (SIL OFL 1.1)
app/lib/core/theme/
  app_colors.dart                  AppColors (ThemeExtension): every color token, light and dark
  app_typography.dart              AppTypography: the §6.4 type scale, money()
  app_theme.dart                   buildAppTheme(Brightness), overlayStyleFor(Brightness)
  font_licenses.dart               registerFontLicenses()
app/lib/core/widgets/glass/
  ambient_background.dart          AmbientBackground: canvas + two-tone gradient
  glass_surface.dart               GlassLevel, GlassSurface
  glass_icon_button.dart           GlassIconButton
  grouped_section.dart             GroupedSection
  glass_menu.dart                  GlassMenuItem, showGlassMenu()
  glass_choice_chip.dart           GlassChoiceChip (filter chip that opens the glass menu)
  large_title_scaffold.dart        LargeTitleScaffold
app/lib/app/shell.dart             floating glass tab bar around NavigationBar
app/test/helpers/theme_harness.dart  pumpThemed() and the use*() switches for tests
```

Modified:
- `pubspec.yaml`, `main.dart`, and `app/app.dart`;
- `core/widgets/trailing_amount.dart`;
- `transactions/domain/history.dart` and `transactions/presentation/riwayat_screen.dart`;
- the bottom padding of `home_screen.dart`, `dompet_screen.dart`, and `kategori_screen.dart`;
- the tests named in each task, and `CLAUDE.md`.

---

### Task 1: Theme from the spec's tokens, with Inter

**Files:**
- Create: `app/assets/fonts/inter/` with:
  - `Inter-Regular.ttf`, `Inter-Medium.ttf`, `Inter-SemiBold.ttf`, `Inter-Bold.ttf`;
  - `InterDisplay-Light.ttf`, `InterDisplay-Regular.ttf`, `InterDisplay-Medium.ttf`,
    `InterDisplay-SemiBold.ttf`, `InterDisplay-Bold.ttf`;
  - `LICENSE.txt`.
- Create: `app/lib/core/theme/app_colors.dart`, `app_typography.dart`, `app_theme.dart`,
  `font_licenses.dart`
- Modify: `app/pubspec.yaml`, `app/lib/app/app.dart`, `app/lib/main.dart`,
  `app/lib/core/widgets/trailing_amount.dart`
- Test: `app/test/core/theme/app_theme_test.dart` (new), `app/test/core/trailing_amount_test.dart` (new),
  `app/test/helpers/theme_harness.dart` (new), `app/test/app/router_test.dart` (two tests added)

**Interfaces:**
- Produces: `class AppColors extends ThemeExtension<AppColors>`.
  - It has these `Color` fields: `canvas`, `ink`, `ink2`, `ink3`, `separator`, `accent`, `onAccent`,
    `accentSoft`, `tabPill`, `segmentTrack`, `sheetCell`, `income`, `danger`, `scrim`, `gradientA`,
    `gradientB`, `glassFill`, `glassBorder`, `strongFill`, `strongBorder`, `frostFill`, `frostBorder`,
    `solidSurface`, `solidBorder`, `shadow`.
  - It has `static const AppColors light` and `dark`, and `static AppColors of(BuildContext context)`.
  - `copyWith` and `lerp` (`lerp` returns `t < 0.5 ? this : other`), plus value equality over all fields.
- Produces: `abstract final class AppTypography`.
  - `static const String text = 'Inter'` and `display = 'InterDisplay'`.
  - Static `TextStyle` getters, without color: `largeTitle`, `heroAmount`, `heroCurrency`, `cardAmount`,
    `section`, `group`, `body`, `rowTitle`, `caption`, `tabLabel`, `smallDate`, `button`.
  - `static TextStyle money(TextStyle style)`, which adds `FontFeature.tabularFigures()`.
- Produces: `ThemeData buildAppTheme(Brightness brightness)` and
  `SystemUiOverlayStyle overlayStyleFor(Brightness brightness)`.
- Produces: `void registerFontLicenses()`.
- Produces (tests):
  - `Future<void> pumpThemed(WidgetTester tester, Widget child, {Size size = const Size(400, 800)})`
    pumps `MaterialApp(theme:, darkTheme:, themeMode: ThemeMode.system, home: Scaffold(body: child))`.
  - Switches, each of which registers its own teardown: `useDarkMode(tester)`,
    `useHighContrast(tester)`, `useReduceMotion(tester)`, `useTextScale(tester, double)`, and
    `useBottomInset(tester, double)` (which sets both `tester.view.padding` and `viewPadding`).

**Token values:**
- **§6.1 colors.** `canvas` through `scrim` are the §6.1 rows in table order: base background, main text,
  second text, decoration, separator, accent, text on accent, soft accent, active tab pill, segmented
  track, sheet cell, income, delete/error, and the scrim behind menus. Use
  `Color.fromRGBO(...)` for the rgba rows.
- **§6.2 and §6.3.** `gradientA` and `gradientB` come from §6.2. `glassFill`/`glassBorder`, `strongFill`,
  and `frostFill` come from §6.3.
- **(plan) values:**

  | Field | Light | Dark |
  |---|---|---|
  | `strongBorder`, `frostBorder` | white 60% | white 10% |
  | `solidSurface` | `#FFFFFF` | `#1C1C1E` |
  | `solidBorder` | `rgba(60,60,67,0.45)` | `rgba(235,235,245,0.35)` |
  | `shadow` | black 12% | black 50% |

**Type scale:**
- `largeTitle`, `heroAmount`, `cardAmount`, `section`, `group`, `body`, `rowTitle`, `caption`, `tabLabel`,
  and `smallDate` are the §6.4 rows. `height` is line height ÷ size, and `letterSpacing` is the tracking
  value.
- Sizes ≥ 20 use family `InterDisplay`; the rest use `Inter`.
- **(plan):** `heroCurrency` is 26/32, weight 300, InterDisplay. `button` is 17/22, weight 600,
  letterSpacing −0.2, Inter.

**Theme (`buildAppTheme`):**
- `useMaterial3: true` and `fontFamily: 'Inter'`.
- `scaffoldBackgroundColor: canvas`.
- `canvasColor: solidSurface`, which colors the dropdown menus still used on other screens.
- `splashFactory: NoSplash.splashFactory`, `highlightColor: tabPill`, and `extensions: [colors]`.

**`ColorScheme` mapping:**

| ColorScheme role | Token |
|---|---|
| primary / onPrimary | accent / onAccent |
| primaryContainer / onPrimaryContainer | accentSoft / ink |
| secondary / onSecondary | ink2 / onAccent |
| secondaryContainer / onSecondaryContainer | tabPill / ink |
| tertiary | income |
| error | danger |
| onError | white in light, black in dark |
| surface / onSurface / onSurfaceVariant | canvas / ink / ink2 |
| outline / outlineVariant | ink3 / separator |
| inverseSurface / onInverseSurface | ink / canvas |
| surfaceTint | transparent |

Surface containers **(plan)**:

| Container | Light | Dark |
|---|---|---|
| surfaceContainerLowest | `#FFFFFF` | `#0C0C0E` |
| surfaceContainerLow | `#FAFAFC` | `#1C1C1E` |
| surfaceContainer | `#FFFFFF` | `#1C1C1E` |
| surfaceContainerHigh | `#F7F7FA` | `#2C2C2E` |
| surfaceContainerHighest | `#EDEDF2` | `#3A3A3C` |

**`textTheme`:** start from the brightness's M3 text theme, then `.apply(fontFamily: 'Inter',
bodyColor: ink, displayColor: ink)`, then:

| TextTheme slot | Style |
|---|---|
| displayLarge | heroAmount |
| headlineLarge | largeTitle |
| headlineSmall | cardAmount |
| titleLarge | section |
| titleMedium | rowTitle |
| titleSmall | group |
| bodyLarge | body |
| bodyMedium **(plan)** | 15/20, weight 400, −0.1 |
| bodySmall | caption in ink2 |
| labelLarge | button |
| labelMedium | smallDate |
| labelSmall | tabLabel |

`displayMedium`, `displaySmall`, and `headlineMedium` keep the M3 sizes but use family InterDisplay.

**Component themes (sizes and shapes from §6.5):**
- **AppBar:**
  - background `canvas`, `surfaceTintColor` transparent, `scrolledUnderElevation: 0`;
  - foreground `ink`, `centerTitle: true`;
  - title is `button` in ink;
  - `systemOverlayStyle: overlayStyleFor(brightness)`.
- **Filled button:** `StadiumBorder`, minimum height 50, background accent, foreground onAccent, text
  `button`.
- **Outlined button:** `StadiumBorder`, minimum height 50, foreground ink, side `separator`.
- **Text button:** foreground ink, text `button`. **Icon button:** foreground ink.
- **Inputs:** `filled: true`, `fillColor: sheetCell`, and `OutlineInputBorder` with radius 16 and
  `BorderSide.none` for every state except error, which uses `danger`.
- **SegmentedButton:**
  - selected background `glassFill`, unselected `segmentTrack`;
  - `side: BorderSide.none`, `StadiumBorder`;
  - `selectedIcon: SizedBox.shrink()`.
- **PopupMenu:** color `solidSurface`, radius 26.
- **Dialog:** background `solidSurface`, radius 26.
- **SnackBar:**
  - `behavior: floating`, background ink, content in onAccent at 15/20;
  - radius 22, `insetPadding: EdgeInsets.fromLTRB(16, 0, 16, 12)`.
- **ExpansionTile:** shape and collapsedShape `Border()`, icon color ink2.
- **ListTile:** icon color ink2.
- **ProgressIndicator:** color ink2, `circularTrackColor` transparent, `strokeWidth: 2.5`.
- **Divider:** color `separator`, thickness 0.5, space 0.5.
- **NavigationBar:**
  - height 62, background transparent, elevation 0, surfaceTint and shadow transparent;
  - `indicatorColor: tabPill`, `indicatorShape: StadiumBorder()`, `labelBehavior: alwaysShow`;
  - labels are `tabLabel` in ink2, or weight 600 in ink when selected;
  - icons are 24 dp in ink2, or ink when selected.

**`overlayStyleFor(b)`:** transparent status and navigation bars, icons dark in light mode and light in
dark mode, and `systemNavigationBarContrastEnforced: false`.

- [ ] **Step 1: Flutter and a green baseline.** `flutter --version` must show 3.50.3. If it doesn't,
  install it:
  ```bash
  curl -sSfL https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_3.50.3-stable.tar.xz | tar -xJ -C $HOME
  export PATH=$HOME/flutter/bin:$PATH
  ```
  Then run `cd app && flutter pub get && flutter test`. Expected: "All tests passed!" (249 tests when this
  plan was written).

- [ ] **Step 2: Fonts.**
  - Download `https://github.com/rsms/inter/releases/download/v4.1/Inter-4.1.zip` into a fresh scratch
    directory. Expected sha256: `9883fdd4a49d4fb66bd8177ba6625ef9a64aa45899767dde3d36aa425756b11e`.
  - Copy the nine files from `extras/ttf/` and `LICENSE.txt` into `app/assets/fonts/inter/`.
  - In `pubspec.yaml`, add family `Inter` (Regular 400, Medium 500, SemiBold 600, Bold 700) and family
    `InterDisplay` (Light 300, Regular 400, Medium 500, SemiBold 600, Bold 700).
  - Add the asset `assets/fonts/inter/LICENSE.txt`.

- [ ] **Step 3: Write the failing tests.**

```dart
// app/test/core/theme/app_theme_test.dart
test('light theme carries the light tokens', () {
  final theme = buildAppTheme(Brightness.light);
  expect(theme.extension<AppColors>(), AppColors.light);
  expect(theme.scaffoldBackgroundColor, const Color(0xFFF2F2F7));
  expect(theme.colorScheme.primary, const Color(0xFF1D1D1F));
  expect(theme.colorScheme.onPrimary, const Color(0xFFFFFFFF));
  expect(theme.colorScheme.error, const Color(0xFFC4001A));
  expect(AppColors.light.income, const Color(0xFF1F7A35));
});
test('dark theme carries the dark tokens', () {
  final theme = buildAppTheme(Brightness.dark);
  expect(theme.extension<AppColors>(), AppColors.dark);
  expect(theme.scaffoldBackgroundColor, const Color(0xFF000000));
  expect(theme.colorScheme.primary, const Color(0xFFF5F5F7));
  expect(theme.colorScheme.onPrimary, const Color(0xFF000000));
  expect(theme.colorScheme.error, const Color(0xFFFF6961));
  expect(AppColors.dark.income, const Color(0xFF30D158));
});
test('type scale follows the spec', () {
  final t = buildAppTheme(Brightness.light).textTheme;
  expect(t.headlineLarge!.fontSize, 34);
  expect(t.headlineLarge!.height, closeTo(41 / 34, 0.001));
  expect(t.headlineLarge!.fontWeight, FontWeight.w700);
  expect(t.headlineLarge!.letterSpacing, -0.9);
  expect(t.headlineLarge!.fontFamily, 'InterDisplay');
  expect(t.displayLarge!.fontSize, 52);
  expect(t.displayLarge!.fontWeight, FontWeight.w300);
  expect(t.bodyLarge!.fontSize, 17);
  expect(t.bodyLarge!.fontFamily, 'Inter');
  expect(t.bodyLarge!.color, AppColors.light.ink);
  expect(t.bodySmall!.fontSize, 13);
  expect(t.bodySmall!.color, AppColors.light.ink2);
  expect(t.labelSmall!.fontSize, 11);
});
test('money style uses tabular figures', () {
  expect(AppTypography.money(AppTypography.body).fontFeatures,
      contains(const FontFeature.tabularFigures()));
});
testWidgets('the Inter license is registered', (tester) async {
  registerFontLicenses();
  final entries = await tester.runAsync(() => LicenseRegistry.licenses.toList());
  final inter = entries!.where((e) => e.packages.contains('Inter')).toList();
  expect(inter, hasLength(1));
  expect(inter.single.paragraphs.map((p) => p.text).join(' '),
      contains('SIL Open Font License'));
});

// app/test/core/trailing_amount_test.dart
testWidgets('amounts use tabular figures and the given color', (tester) async {
  await pumpThemed(tester, const TrailingAmount('Rp25.000', color: Color(0xFF123456)));
  final style = tester.widget<Text>(find.text('Rp25.000')).style!;
  expect(style.fontFeatures, contains(const FontFeature.tabularFigures()));
  expect(style.color, const Color(0xFF123456));
});

// app/test/app/router_test.dart (added)
testWidgets('the theme follows a dark phone', (tester) async {
  useDarkMode(tester);
  await pumpApp(tester, wallets: someWallet(), categories: someCategory());
  final context = tester.element(find.byType(NavigationBar));
  expect(Theme.of(context).brightness, Brightness.dark);
  expect(AppColors.of(context), AppColors.dark);
});
testWidgets('and a light phone', (tester) async {
  await pumpApp(tester, wallets: someWallet(), categories: someCategory());
  expect(AppColors.of(tester.element(find.byType(NavigationBar))), AppColors.light);
});
```

- [ ] **Step 4: Run them.** Run `flutter test test/core/theme test/core/trailing_amount_test.dart
  test/app/router_test.dart`. Expected: compile errors, because `buildAppTheme`, `AppColors`, and
  `pumpThemed` are not defined.
- [ ] **Step 5: Implement.**
  - Write `AppColors`, `AppTypography`, `buildAppTheme`, `overlayStyleFor`, and `registerFontLicenses`.
    `registerFontLicenses` adds a `LicenseEntryWithLineBreaks(['Inter'], text)` read from
    `assets/fonts/inter/LICENSE.txt`.
  - `TrailingAmount` styles its text with `AppTypography.money(bodyLarge)` plus the color.
  - `app.dart` uses `theme`/`darkTheme`/`themeMode` and drops the teal seed.
  - In `main.dart`, call `registerFontLicenses()` and
    `SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge)` after `ensureInitialized`.
  - Write `theme_harness.dart`.
- [ ] **Step 6: Run the new tests.** Same command as Step 4. Expected: PASS.
- [ ] **Step 7: Run the whole suite.** Run `flutter analyze && flutter test`. Expected: "No issues found!"
  and "All tests passed!". Treat any failure caused by the new sizes as the Global Constraints say.
- [ ] **Step 8: Commit.** Commit `app/assets/fonts`, `app/pubspec.yaml`, `app/lib/core/theme`,
  `app/lib/app/app.dart`, `app/lib/main.dart`, `app/lib/core/widgets/trailing_amount.dart`, and the test
  files with the message "App: light and dark theme from the glass design tokens, with Inter".

---

### Task 2: Ambient background and glass surface

**Files:**
- Create: `app/lib/core/widgets/glass/ambient_background.dart`, `glass_surface.dart`
- Test: `app/test/core/widgets/glass/ambient_background_test.dart`, `glass_surface_test.dart`

**Interfaces:**
- Consumes: `AppColors.of(context)` (Task 1).
- Produces: `enum GlassLevel { glass, strong, frost }`.
- Produces: `GlassSurface({Key? key, required Widget child, GlassLevel level = GlassLevel.glass,
  bool blur = false, bool floating = false, OutlinedBorder shape = const RoundedSuperellipseBorder(
  borderRadius: BorderRadius.all(Radius.circular(24)))})`.
- Produces: `AmbientBackground({Key? key, required Widget child})`.

**GlassSurface, from the outside in:**
1. **Shadow.** Only when `floating` and not high contrast: `DecoratedBox(ShapeDecoration(shape:,
   shadows: [BoxShadow(color: shadow, blurRadius: 30, offset: Offset(0, 10))]))` **(plan)**.
2. **Clip** to `shape`. Use the cheapest matching clip: `ClipRSuperellipse` for
   `RoundedSuperellipseBorder`, `ClipOval` for `CircleBorder`, `ClipRRect` for `StadiumBorder` and
   rectangles, and `ClipPath(ShapeBorderClipper)` otherwise.
3. **Blur.** Only when `blur` and not high contrast: `BackdropFilter(filter: ImageFilter.compose(
   outer: ColorFilter.matrix(saturation(1.8)), inner: ImageFilter.blur(sigmaX: σ, sigmaY: σ)))`. σ is 22
   for glass, 40 for strong, and 24 for frost.
4. **Fill.** `DecoratedBox(key: const ValueKey('glass-fill'), decoration: ShapeDecoration(color: fill,
   shape: shape.copyWith(side: BorderSide(color: border, width: 0.5,
   strokeAlign: BorderSide.strokeAlignInside))))`.
   - fill/border come from the level: glassFill/glassBorder, strongFill/strongBorder, or
     frostFill/frostBorder.
   - With high contrast: fill `solidSurface`, border `solidBorder`, width 1.
5. **Top highlight.** Light mode, glass level, not high contrast only: a `DecoratedBox` with a
   `LinearGradient` from white 35% to white 0%, stops `[0, 0.35]` **(plan)**.
6. `child`.

The saturation matrix (luminance weights r = 0.2126, g = 0.7152, b = 0.0722, saturation s):

```
[r(1−s)+s, g(1−s),   b(1−s),   0, 0,
 r(1−s),   g(1−s)+s, b(1−s),   0, 0,
 r(1−s),   g(1−s),   b(1−s)+s, 0, 0,
 0,        0,        0,        1, 0]
```

**AmbientBackground:** a `Stack` of three layers.
1. `ColoredBox(canvas)` filling the area.
2. A `Positioned(top: 0, left: 0, right: 0, height: 520)` inside `RepaintBoundary` and `IgnorePointer`.
   It holds a `ShaderMask` (dstIn, white from 0 to 0.45 fading to transparent at 1.0) over two stacked
   `DecoratedBox(BoxDecoration(gradient: RadialGradient(...)))`:
   - `gradientA`: center `Alignment(-0.7, -1.0)`, radius 1.1, colors `[gradientA,
     gradientA.withValues(alpha: 0)]`;
   - `gradientB`: center `Alignment(0.8, -0.9)`, radius 1.0, colors likewise.
3. `child` on top.

The gradient stays put while the content scrolls (spec §11 lets the builder choose).

- [ ] **Step 1: Write the failing tests.**

```dart
// glass_surface_test.dart
ShapeDecoration fill(WidgetTester t) =>
    t.widget<DecoratedBox>(find.byKey(const ValueKey('glass-fill'))).decoration as ShapeDecoration;
Widget box({GlassLevel level = GlassLevel.glass, bool blur = false, bool floating = false}) =>
    Center(child: GlassSurface(level: level, blur: blur, floating: floating,
        child: const SizedBox(width: 100, height: 50)));

testWidgets('blur: true blurs what is behind', (tester) async {
  await pumpThemed(tester, box(blur: true));
  expect(find.descendant(of: find.byType(GlassSurface), matching: find.byType(BackdropFilter)),
      findsOneWidget);
});
testWidgets('blur: false paints the same fill without blur', (tester) async {
  await pumpThemed(tester, box());
  expect(find.byType(BackdropFilter), findsNothing);
  expect(fill(tester).color, AppColors.light.glassFill);
  expect((fill(tester).shape as OutlinedBorder).side.color, AppColors.light.glassBorder);
});
testWidgets('each level has its own fill', (tester) async {
  await pumpThemed(tester, box(level: GlassLevel.strong));
  expect(fill(tester).color, AppColors.light.strongFill);
  await pumpThemed(tester, box(level: GlassLevel.frost));
  expect(fill(tester).color, AppColors.light.frostFill);
});
testWidgets('dark mode uses the dark fill', (tester) async {
  useDarkMode(tester);
  await pumpThemed(tester, box());
  expect(fill(tester).color, AppColors.dark.glassFill);
});
testWidgets('high contrast: solid, no blur, firmer border', (tester) async {
  useHighContrast(tester);
  await pumpThemed(tester, box(blur: true, floating: true));
  expect(find.byType(BackdropFilter), findsNothing);
  expect(fill(tester).color, AppColors.light.solidSurface);
  expect(fill(tester).color!.a, 1.0);
  expect((fill(tester).shape as OutlinedBorder).side.width, 1);
});
testWidgets('floating adds a soft shadow', (tester) async {
  await pumpThemed(tester, box(floating: true));
  final shadows = tester.widgetList<DecoratedBox>(find.descendant(
      of: find.byType(GlassSurface), matching: find.byType(DecoratedBox)))
      .map((b) => b.decoration).whereType<ShapeDecoration>()
      .expand((d) => d.shadows ?? const <BoxShadow>[]);
  expect(shadows, isNotEmpty);
});

// ambient_background_test.dart
List<Color> gradientStarts(WidgetTester t) => t.widgetList<DecoratedBox>(find.descendant(
    of: find.byType(AmbientBackground), matching: find.byType(DecoratedBox)))
    .map((b) => (b.decoration as BoxDecoration).gradient).whereType<RadialGradient>()
    .map((g) => g.colors.first).toList();

testWidgets('light: canvas and the two light gradient colors', (tester) async {
  await pumpThemed(tester, const AmbientBackground(child: SizedBox.expand()));
  expect(gradientStarts(tester), [AppColors.light.gradientA, AppColors.light.gradientB]);
  expect(find.byWidgetPredicate((w) => w is ColoredBox && w.color == AppColors.light.canvas),
      findsOneWidget);
});
testWidgets('dark: the dark gradient colors', (tester) async {
  useDarkMode(tester);
  await pumpThemed(tester, const AmbientBackground(child: SizedBox.expand()));
  expect(gradientStarts(tester), [AppColors.dark.gradientA, AppColors.dark.gradientB]);
});
testWidgets('the child gets the taps', (tester) async {
  var taps = 0;
  await pumpThemed(tester, AmbientBackground(
      child: Center(child: TextButton(onPressed: () => taps++, child: const Text('Uji')))));
  await tester.tap(find.text('Uji'));
  expect(taps, 1);
});
```

- [ ] **Step 2: Run them.** Run `flutter test test/core/widgets/glass`. Expected: compile errors, because
  `GlassSurface` and `AmbientBackground` are not defined.
- [ ] **Step 3: Implement** both widgets as described above.
- [ ] **Step 4: Check.** Run `flutter test test/core/widgets/glass`, then `flutter analyze && flutter test`.
  Expected: everything passes.
- [ ] **Step 5: Commit.** Commit `app/lib/core/widgets/glass` and `app/test/core/widgets/glass` with the
  message "App: glass surface and ambient gradient".

---

### Task 3: Glass icon button and grouped section

**Files:**
- Create: `app/lib/core/widgets/glass/glass_icon_button.dart`, `grouped_section.dart`
- Test: `app/test/core/widgets/glass/glass_icon_button_test.dart`, `grouped_section_test.dart`

**Interfaces:**
- Consumes: `GlassSurface`, `GlassLevel` (Task 2).
- Produces: `GlassIconButton({Key? key, required IconData icon, required String tooltip,
  required VoidCallback? onPressed})`.
  - It is a 48×48 `Stack`: a centered 44×44 `GlassSurface(shape: CircleBorder())` without blur, and an
    `IconButton` on top with `tooltip`, an icon of size 22, and
    `style: IconButton.styleFrom(fixedSize: Size.square(48))`.
- Produces: `GroupedSection({Key? key, required List<Widget> children, double separatorIndent = 16,
  EdgeInsetsGeometry margin = const EdgeInsets.symmetric(horizontal: 16)})`.
  - It is `Padding(margin)` → `GlassSurface(level: frost)` with radius 24 →
    `Material(type: MaterialType.transparency)` → `Column`.
  - The children are interleaved with `Divider(height: 0.5, thickness: 0.5, indent: separatorIndent)`.

- [ ] **Step 1: Write the failing tests.**

```dart
testWidgets('a 48-dp target with a 44-dp glass circle and a tooltip', (tester) async {
  var taps = 0;
  await pumpThemed(tester, Center(child: GlassIconButton(
      icon: Icons.add_rounded, tooltip: 'Tambah transaksi', onPressed: () => taps++)));
  expect(tester.getSize(find.byType(GlassIconButton)), const Size(48, 48));
  expect(tester.getSize(find.byType(GlassSurface)), const Size(44, 44));
  expect(find.byType(BackdropFilter), findsNothing);
  await tester.tap(find.byTooltip('Tambah transaksi'));
  expect(taps, 1);
});
testWidgets('a frost box with inset separators between rows', (tester) async {
  await pumpThemed(tester, GroupedSection(separatorIndent: 66,
      children: const [Text('A'), Text('B'), Text('C')]));
  final dividers = tester.widgetList<Divider>(find.byType(Divider)).toList();
  expect(dividers, hasLength(2));
  expect(dividers.every((d) => d.indent == 66), isTrue);
  expect(tester.widget<GlassSurface>(find.byType(GlassSurface)).level, GlassLevel.frost);
});
testWidgets('one row has no separator', (tester) async {
  await pumpThemed(tester, const GroupedSection(children: [Text('A')]));
  expect(find.byType(Divider), findsNothing);
});
```

- [ ] **Step 2: Run them.** Run `flutter test test/core/widgets/glass`. Expected: compile errors for the two
  new widgets.
- [ ] **Step 3: Implement** both widgets.
- [ ] **Step 4: Check.** Run `flutter analyze && flutter test`. Expected: everything passes.
- [ ] **Step 5: Commit.** Commit the two files and their tests with the message "App: glass icon button and
  grouped section".

---

### Task 4: Glass menu and filter chip

**Files:**
- Create: `app/lib/core/widgets/glass/glass_menu.dart`, `glass_choice_chip.dart`
- Test: `app/test/core/widgets/glass/glass_menu_test.dart`, `glass_choice_chip_test.dart`

**Interfaces:**
- Consumes:
  - `GlassSurface` (Task 2) and `AppColors`/`AppTypography` (Task 1);
  - `Choice<T>` from `app/lib/core/widgets/choice_field.dart` (fields `value`, `label`, `trailing`,
    `depth`).
- Produces: `class GlassMenuItem<T>`, `const GlassMenuItem({required T value, required String label,
  String? trailing, int depth = 0, bool selected = false, bool destructive = false})`.
- Produces: `Future<T?> showGlassMenu<T>(BuildContext context, {required Rect anchor,
  required List<GlassMenuItem<T>> items, Widget? header})`.
  - `anchor` is in global coordinates.
  - The function pushes a `PopupRoute<T>` on the **root** navigator, so the scrim also covers the tab bar.
  - It resolves to the tapped item's value, or `null` if the menu is dismissed.
- Produces: `GlassChoiceChip<T extends Object>({Key? key, required String label, required T? value,
  required List<Choice<T>> choices, required ValueChanged<T> onChanged})`.
  - It has the same contract as `ChoiceField`.
  - It shows the chosen choice's `label`, or `label` when the value is not among the choices.
  - It is disabled when `choices` is empty.

**Menu route:**
- `barrierColor: scrim`, `barrierDismissible: true`, and `barrierLabel` from
  `MaterialLocalizations.modalBarrierDismissLabel`.
- Transition: fade plus scale from 0.96, `Curves.easeOutCubic`, 180 ms in and 120 ms out. It is
  `Duration.zero` when `MediaQuery.disableAnimationsOf` was true at show time.

**Menu layout (`CustomSingleChildLayout`):**
- The panel width is between `max(anchor.width, 220)` and `min(320, screen width − 32)`.
- Its maximum height is `min(400, screen height − padding.top − padding.bottom − 16)`.
- x is `anchor.left`, clamped to `[16, width − 16 − panelWidth]`.
- y is `anchor.bottom + 8` when the panel then ends above `height − padding.bottom − 8`. Otherwise it is
  `anchor.top − 8 − panelHeight`, clamped to at least `padding.top + 8`.

**Menu panel:**
- `GlassSurface(key: ValueKey('glass-menu'), level: strong, blur: true, floating: true)` with radius 26.
- Optional `header` followed by a `Divider`.
- A `ListView` with a fixed `itemExtent` of `max(48, textScaler.scale(22) + 16)` and 6 dp vertical
  padding.
- Its `ScrollController` starts at `max(0, (selectedIndex − 2) × itemExtent)`, so the selected item is
  visible.

**Menu item:**
- An `InkWell` that pops with the item's value.
- Left padding is `16 + 20 × depth`; right padding is 16.
- The label is in `body`, ink (or `danger` if destructive), one line with an ellipsis.
- An optional `trailing` is in `money(caption)` ink2. A selected item ends with
  `Icon(Icons.check_rounded, size: 20)`.
- `Semantics(button: true, selected: selected)`.

**Chip:**
- A 48-dp-tall tap area around a 44-dp `GlassSurface(shape: StadiumBorder())` without blur.
- Horizontal padding 16. A `Row(mainAxisSize: min)` holds:
  - the label text at 15/20, weight 500, one line with an ellipsis, inside `Flexible`;
  - a 4-dp gap;
  - `Icon(Icons.keyboard_arrow_down_rounded, size: 18)` in ink2.
- `Semantics(button: true, label: label)`.
- On tap, it computes its global rect, calls `showGlassMenu`, and calls `onChanged` with a non-null
  result.

- [ ] **Step 1: Write the failing tests.** Start with `glass_menu_test.dart` and its local helper
  `Future<void> open(WidgetTester tester, {required Offset anchorAt, int count = 2, int? selected,
  bool destructiveLast = false, bool settle = true})`.
  - The helper pumps (with `pumpThemed`) a 120×44 `TextButton` centered at `anchorAt`. Tapping it calls
    `showGlassMenu<int>` with the button's global rect as `anchor`, saves that rect in `anchorRect`, and
    stores the outcome in `result`.
  - Items: with `count == 2`, 'Satu' (value 1) and 'Dua' (value 2). Otherwise 'Item i' (value i) for
    i in 0..count−1.
  - The item whose value is `selected` gets `selected: true`. `destructiveLast` appends
    `GlassMenuItem(value: -1, label: 'Hapus', destructive: true)`.
  - The helper taps the button, then runs `pumpAndSettle` (or a single `pump` when `settle` is false).

```dart
testWidgets('opens below the anchor and returns the tapped value', (tester) async {
  // anchor: a button at the top of the screen; items 'Satu', 'Dua'
  await open(tester, anchorAt: const Offset(200, 100));
  final panel = tester.getRect(find.byKey(const ValueKey('glass-menu')));
  expect(panel.top, greaterThanOrEqualTo(anchorRect.bottom));
  await tester.tap(find.text('Dua'));
  await tester.pumpAndSettle();
  expect(result, 2);
  expect(find.byKey(const ValueKey('glass-menu')), findsNothing);
});
testWidgets('near the bottom it opens above the anchor', (tester) async {
  await open(tester, anchorAt: const Offset(200, 760));
  expect(tester.getRect(find.byKey(const ValueKey('glass-menu'))).bottom,
      lessThanOrEqualTo(anchorRect.top));
});
testWidgets('tapping outside closes it with null', (tester) async {
  await open(tester, anchorAt: const Offset(200, 100));
  await tester.tapAt(const Offset(10, 790));
  await tester.pumpAndSettle();
  expect(result, isNull);
  expect(find.text('Satu'), findsNothing);
});
testWidgets('a long list stays within 400 dp and opens at the selected item', (tester) async {
  await open(tester, anchorAt: const Offset(200, 100), count: 30, selected: 25);
  final panel = tester.getRect(find.byKey(const ValueKey('glass-menu')));
  expect(panel.height, lessThanOrEqualTo(400));
  expect(panel.contains(tester.getCenter(find.text('Item 25'))), isTrue);
  await tester.tap(find.text('Item 25'));
  await tester.pumpAndSettle();
  expect(result, 25);
});
testWidgets('selected shows a check; destructive uses the danger color', (tester) async {
  await open(tester, anchorAt: const Offset(200, 100), selected: 1, destructiveLast: true);
  expect(find.byIcon(Icons.check_rounded), findsOneWidget);
  expect(tester.widget<Text>(find.text('Hapus')).style!.color, AppColors.light.danger);
});
testWidgets('the panel is blurred glass; high contrast makes it solid', (tester) async {
  await open(tester, anchorAt: const Offset(200, 100));
  expect(find.descendant(of: find.byKey(const ValueKey('glass-menu')),
      matching: find.byType(BackdropFilter)), findsOneWidget);
  await tester.tapAt(const Offset(10, 790));
  await tester.pumpAndSettle();
  useHighContrast(tester);
  await open(tester, anchorAt: const Offset(200, 100));
  expect(find.byType(BackdropFilter), findsNothing);
});
testWidgets('reduce motion: fully shown after one frame', (tester) async {
  useReduceMotion(tester);
  await open(tester, anchorAt: const Offset(200, 100), settle: false);
  await tester.pump();
  expect(tester.getRect(find.byKey(const ValueKey('glass-menu'))).width, greaterThanOrEqualTo(220));
  expect(tester.widgetList<FadeTransition>(find.ancestor(
      of: find.byKey(const ValueKey('glass-menu')), matching: find.byType(FadeTransition)))
      .every((f) => f.opacity.value == 1), isTrue);
});
```

Then `glass_choice_chip_test.dart`.
- Its helper `pumpChip(tester, {required String? value, List<Choice<String>>? choices})` pumps a
  `Center` → `StatefulBuilder` holding the value.
- The `StatefulBuilder` holds `GlassChoiceChip<String>(key: const Key('chip'), label: 'Dompet', ...)`.
- Its `onChanged` sets the value and appends to `changes`.
- The default choices are the three in the first test.
- `choose(tester, key, option)` is copied from `riwayat_screen_test.dart`.

```dart
testWidgets('shows the chosen label; picking a choice calls onChanged', (tester) async {
  // choices: ('', 'Semua dompet'), ('w2', 'GoPay'), ('w3', 'Jago (diarsipkan)')
  await pumpChip(tester, value: '');
  expect(find.descendant(of: find.byKey(const Key('chip')), matching: find.text('Semua dompet')),
      findsOneWidget);
  await choose(tester, 'chip', 'GoPay');
  expect(changes, ['w2']);
  expect(find.descendant(of: find.byKey(const Key('chip')), matching: find.text('GoPay')),
      findsOneWidget);
});
testWidgets('the open menu marks the current choice', (tester) async {
  await pumpChip(tester, value: 'w2');
  await tester.tap(find.byKey(const Key('chip')));
  await tester.pumpAndSettle();
  expect(find.byIcon(Icons.check_rounded), findsOneWidget);
});
testWidgets('without choices it is disabled', (tester) async {
  await pumpChip(tester, value: null, choices: const []);
  await tester.tap(find.byKey(const Key('chip')));
  await tester.pumpAndSettle();
  expect(find.byKey(const ValueKey('glass-menu')), findsNothing);
});
testWidgets('the tap target is 48 dp tall', (tester) async {
  await pumpChip(tester, value: '');
  expect(tester.getSize(find.byKey(const Key('chip'))).height, 48);
});
```

- [ ] **Step 2: Run them.** Run `flutter test test/core/widgets/glass`. Expected: compile errors for
  `showGlassMenu` and `GlassChoiceChip`.
- [ ] **Step 3: Implement** the route, the layout delegate, the panel, the item, and the chip.
- [ ] **Step 4: Check.** Run `flutter analyze && flutter test`. Expected: everything passes.
- [ ] **Step 5: Commit.** Commit both files and their tests with the message "App: glass menu and filter
  chip".

---

### Task 5: Floating glass tab bar

**Files:**
- Modify: `app/lib/app/shell.dart`
- Modify (bottom room only): the `ListView` padding in `app/lib/features/home/home_screen.dart`,
  `app/lib/features/wallets/presentation/dompet_screen.dart`, and
  `app/lib/features/categories/presentation/kategori_screen.dart`
- Test: `app/test/app/shell_test.dart` (new)

**Interfaces:**
- Consumes: `GlassSurface` (Task 2) and `kMaxContentWidth` (`core/widgets/content_width.dart`).
- Produces: `AppShell` keeps its constructor. Its bar is a `GlassSurface` with key
  `const ValueKey('glass-tab-bar')` that contains the same `NavigationBar`, with the same
  `selectedIndex` and `onDestinationSelected`.

**Shell:**
- `Scaffold(extendBody: true, body: _LiftedInsets(child: shell), bottomNavigationBar: _GlassTabBar(...))`.
- `_LiftedInsets` raises the `viewPadding.bottom` of the `MediaQuery` it passes down to its
  `padding.bottom`. Inner Scaffolds place their FAB from `viewPadding`, so this lifts the FABs on Beranda,
  Kategori, and Dompet above the bar.
- `_GlassTabBar` is built like this:
  - `Padding(fromLTRB(16, 0, 16, 16 + MediaQuery.paddingOf(context).bottom))` → `Center` →
    `ConstrainedBox(maxWidth: kMaxContentWidth)`;
  - → `GlassSurface(key: ValueKey('glass-tab-bar'), blur: true, floating: true,
    shape: StadiumBorder())`;
  - → `MediaQuery.removePadding(removeBottom, removeLeft, removeRight)` →
    `MediaQuery.withClampedTextScaling(maxScaleFactor: 1.3)` → `NavigationBar`.
  - **(plan):** tab labels stop growing at 130%, as on iOS, because the 62-dp capsule cannot hold larger
    ones.
- Destinations: (`home_outlined`, `home_rounded`), (`receipt_long_outlined`, `receipt_long_rounded`),
  (`category_outlined`, `category_rounded`), and (`account_balance_wallet_outlined`,
  `account_balance_wallet_rounded`), as `icon` and `selectedIcon`. The labels are unchanged.
- **Other tabs:** add `MediaQuery.paddingOf(context).bottom` to the existing bottom padding of 88.

- [ ] **Step 1: Write the failing tests** in `shell_test.dart`, using `pumpApp` and the fixtures.

```dart
Finder bar() => find.byKey(const ValueKey('glass-tab-bar'));

testWidgets('a blurred glass capsule holds NavigationBar with four tabs', (tester) async {
  await pumpApp(tester, wallets: someWallet(), categories: someCategory());
  expect(find.descendant(of: bar(), matching: find.byType(NavigationBar)), findsOneWidget);
  expect(find.descendant(of: bar(), matching: find.byType(NavigationDestination)), findsNWidgets(4));
  expect(find.descendant(of: bar(), matching: find.byType(BackdropFilter)), findsOneWidget);
});
testWidgets('floats 16 dp from the sides and above the system inset', (tester) async {
  useBottomInset(tester, 48);
  await pumpApp(tester, wallets: someWallet(), categories: someCategory());
  final rect = tester.getRect(bar());
  expect(rect.left, 16);
  expect(rect.right, 400 - 16);
  expect(rect.bottom, 800 - 48 - 16);
  expect(rect.height, 62);
});
testWidgets('Beranda and Kategori buttons and the last wallet stay above the bar', (tester) async {
  useBottomInset(tester, 48);
  final many = FakeWalletRepository(initial: [
    testWallet(isPrimary: true),
    // Wallets sort by name, so pad the numbers to keep 'Dompet 14' last.
    for (var i = 2; i <= 14; i++)
      testWallet(id: 'w$i', name: 'Dompet ${i.toString().padLeft(2, '0')}'),
  ]);
  await pumpApp(tester, wallets: many, categories: someCategory());
  final top = tester.getRect(bar()).top;
  expect(tester.getRect(find.byType(FloatingActionButton)).bottom, lessThanOrEqualTo(top));
  await goTo(tester, 'Kategori');
  expect(tester.getRect(find.byType(FloatingActionButton)).bottom, lessThanOrEqualTo(top));
  await goTo(tester, 'Dompet');
  await tester.fling(find.byType(ListView), const Offset(0, -3000), 3000);
  await tester.pumpAndSettle();
  expect(tester.getRect(find.text('Dompet 14')).bottom, lessThanOrEqualTo(top));
});
testWidgets('large text does not overflow the bar', (tester) async {
  useTextScale(tester, 2.0);
  await pumpApp(tester, wallets: someWallet(), categories: someCategory(),
      size: const Size(360, 640));
  expect(tester.takeException(), isNull);
});
```

  Each test file's existing `goTo` helper taps the label inside `NavigationBar`; copy it.
- [ ] **Step 2: Run them.** Run `flutter test test/app/shell_test.dart`. Expected: FAIL, because there is
  no `glass-tab-bar` key.
- [ ] **Step 3: Implement** the shell and the three padding changes.
- [ ] **Step 4: Check.** Run `flutter analyze && flutter test`. Expected: everything passes. The existing
  tabs tests in `router_test.dart`, `dompet_screen_test.dart`, `kategori_screen_test.dart`, and
  `onboarding_test.dart` still find `NavigationBar`.
- [ ] **Step 5: Commit.** Commit `shell.dart`, the three screens, and `shell_test.dart` with the message
  "App: floating glass tab bar".

---

### Task 6: Large-title scaffold

**Files:**
- Create: `app/lib/core/widgets/glass/large_title_scaffold.dart`
- Test: `app/test/core/widgets/glass/large_title_scaffold_test.dart`

**Interfaces:**
- Consumes:
  - `AmbientBackground` and `GlassSurface` (Task 2);
  - `overlayStyleFor` and `AppTypography` (Task 1);
  - `ContentWidth`.
- Produces: `LargeTitleScaffold({Key? key, required String title, List<Widget> actions = const [],
  required List<Widget> slivers})`.

**Structure:**
- `AnnotatedRegion<SystemUiOverlayStyle>(value: overlayStyleFor(Theme.of(context).brightness))` →
  `Scaffold(backgroundColor: transparent)` → `AmbientBackground` → `Stack`.
- **First child of the `Stack`:** `ContentWidth` → `NotificationListener<ScrollUpdateNotification>` →
  `CustomScrollView` with these slivers:
  1. Header: `SliverPadding(top: paddingOf(context).top + 8)` around the title row. The title row is
     `Padding(horizontal: 20)` → `Row(crossAxisAlignment: center, spacing: 8)` holding
     `Expanded(Text(title, style: headlineLarge, maxLines: 2, overflow: ellipsis))` and then the
     `actions`.
  2. The `slivers`.
  3. `SliverToBoxAdapter(SizedBox(height: paddingOf(context).bottom + 24))`.
- **Second child:** the compact bar, built only while collapsed, inside an `AnimatedSwitcher` (150 ms
  fade, or `Duration.zero` with reduce motion).
  - Collapsed means the depth-0 vertical scroll offset is greater than 44 **(plan)**. Call `setState` only
    when that state changes.
  - The bar is `Positioned(top: 0, left: 0, right: 0)` →
    `GlassSurface(key: ValueKey('compact-title-bar'), blur: true, shape: RoundedRectangleBorder())` →
    `Padding(top: paddingOf(context).top)` → `SizedBox(height: 52)` → `Stack`:
    - `Center(Text(title, style: AppTypography.button in ink, maxLines: 1, overflow: ellipsis))`, with
      horizontal padding `16 + 52 × actions.length`;
    - `Align(centerRight)` holding the same `actions` with right padding 12.

- [ ] **Step 1: Write the failing tests.** Use a `LargeTitleScaffold(title: 'Riwayat', actions:
  [GlassIconButton(icon: Icons.add_rounded, tooltip: 'Tambah', onPressed: () {})], slivers:
  [SliverList.builder(itemCount: 40, itemBuilder: (_, i) => SizedBox(height: 60,
  child: Text('Baris $i')))])`.

```dart
Finder compact() => find.byKey(const ValueKey('compact-title-bar'));

testWidgets('large title and actions at the top, no compact bar', (tester) async {
  await pumpThemed(tester, page());
  expect(tester.widget<Text>(find.text('Riwayat')).style!.fontSize, 34);
  expect(find.byTooltip('Tambah'), findsOneWidget);
  expect(compact(), findsNothing);
});
testWidgets('scrolling past the title shows the blurred compact bar', (tester) async {
  await pumpThemed(tester, page());
  await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
  await tester.pumpAndSettle();
  expect(find.descendant(of: compact(), matching: find.byType(BackdropFilter)), findsOneWidget);
  final small = find.descendant(of: compact(), matching: find.text('Riwayat'));
  expect(tester.widget<Text>(small).style!.fontSize, 17);
  expect(find.descendant(of: compact(), matching: find.byTooltip('Tambah')), findsOneWidget);
  await tester.drag(find.byType(CustomScrollView), const Offset(0, 600));
  await tester.pumpAndSettle();
  expect(compact(), findsNothing);
});
testWidgets('the last row scrolls clear of the bottom inset', (tester) async {
  useBottomInset(tester, 100);
  await pumpThemed(tester, page());
  await tester.fling(find.byType(CustomScrollView), const Offset(0, -5000), 3000);
  await tester.pumpAndSettle();
  expect(tester.getRect(find.text('Baris 39')).bottom, lessThanOrEqualTo(800 - 100));
});
testWidgets('status bar icons follow the theme', (tester) async {
  AnnotatedRegion<SystemUiOverlayStyle> region() => tester.widget(find.descendant(
      of: find.byType(LargeTitleScaffold),
      matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>)).first);
  await pumpThemed(tester, page());
  expect(region().value.statusBarIconBrightness, Brightness.dark);
  useDarkMode(tester);
  await pumpThemed(tester, page());
  expect(region().value.statusBarIconBrightness, Brightness.light);
});
testWidgets('reduce motion: the compact bar shows without a fade', (tester) async {
  useReduceMotion(tester);
  await pumpThemed(tester, page());
  await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
  await tester.pump();
  await tester.pump();
  expect(tester.widgetList<FadeTransition>(find.ancestor(of: compact(),
      matching: find.byType(FadeTransition))).every((f) => f.opacity.value == 1), isTrue);
});
testWidgets('a long title at 200% wraps without overflow', (tester) async {
  useTextScale(tester, 2.0);
  await pumpThemed(tester, page(title: 'Riwayat transaksi bulan ini'), size: const Size(360, 640));
  expect(tester.takeException(), isNull);
});
```

- [ ] **Step 2: Run them.** Run `flutter test test/core/widgets/glass/large_title_scaffold_test.dart`.
  Expected: compile error, because `LargeTitleScaffold` is not defined.
- [ ] **Step 3: Implement** `LargeTitleScaffold`.
- [ ] **Step 4: Check.** Run `flutter analyze && flutter test`. Expected: everything passes.
- [ ] **Step 5: Commit.** Commit the file and its test with the message "App: large-title scaffold with a
  collapsing glass bar".

---

### Task 7: Riwayat in the new design

**Files:**
- Modify: `app/lib/features/transactions/domain/history.dart`,
  `app/lib/features/transactions/presentation/riwayat_screen.dart`
- Test: `app/test/features/transactions/history_test.dart`,
  `app/test/features/transactions/riwayat_screen_test.dart`,
  `app/test/features/transactions/transaction_form_screen_test.dart` (line 286)

**Interfaces:**
- Consumes: from Tasks 1–6:
  - `LargeTitleScaffold`, `GlassIconButton`, `GlassSurface`, `GroupedSection`, and `GlassChoiceChip`;
  - `AppColors` and `AppTypography`.
- Consumes: `categoryIcon(String?)` and `categoryColor(String?, Color)` from
  `features/categories/presentation/category_style.dart`.
- Produces: `describeTransaction(...)` now returns
  `({String title, String subtitle, String amount, String? wallet})`.
  - Expense and income: `subtitle` is the category name (or "Beberapa kategori"), and `wallet` is the
    wallet's name.
  - Transfer: title "A → B", subtitle "Pindah dana", and `wallet: null`.
  - `amount` is unchanged.
- Produces: each row has the key `ValueKey('transaction-<id>')`.

**Screen:** `LargeTitleScaffold(title: 'Riwayat')`.
- **Action:** `actions: [GlassIconButton(icon: Icons.add_rounded, tooltip: 'Tambah transaksi',
  onPressed: () => context.push(Routes.transaksiBaru))]`. The FAB is removed.
- **Sliver 1, the month capsule:** `Padding(fromLTRB(16, 8, 16, 0))` → a 48-dp `GlassSurface(shape:
  StadiumBorder())` holding a `Row`:
  - an `IconButton` with `chevron_left_rounded` and the tooltip 'Bulan sebelumnya';
  - `Expanded(Text(formatMonth(month), center, AppTypography.rowTitle` at weight 600`))`;
  - an `IconButton` with `chevron_right_rounded` and the tooltip 'Bulan berikutnya'.
- **Sliver 2, the filter chips:** `Padding(fromLTRB(16, 12, 16, 4))` → `Row(spacing: 8)` holding two
  `Flexible(GlassChoiceChip)` with keys `filter-wallet` (label 'Dompet') and `filter-category` (label
  'Kategori').
  - The choices and the fallback for deleted choices are unchanged.
  - The archived suffix " (diarsipkan)" and the category depth are unchanged.
- **Sliver 3, the content:**
  - **Error:** `SliverToBoxAdapter(_Message(..., 'Coba lagi'))`.
  - **Loading:** `SliverFillRemaining(hasScrollBody: false, child: Center(CircularProgressIndicator()))`.
  - **Empty month or no match:** `_Message` with the same texts and actions as today. The message text is
    `bodyLarge` in ink2.
  - **Days:** `SliverList.builder` over `days`. Each item has:
    - a day title: `Padding(fromLTRB(20, 20, 20, 8))` holding `Text(formatDay(day, today: today),
      titleSmall)`;
    - `GroupedSection(separatorIndent: 66)` holding the rows.
- **Row:** `ListTile` with `contentPadding: EdgeInsets.symmetric(horizontal: 16)`, `minTileHeight: 64`,
  `horizontalTitleGap: 12`, and `minLeadingWidth: 38`.
  - **Leading:** a 38×38 circle.
    - Transfer: `Icons.swap_horiz_rounded` on accentSoft.
    - Several categories: `Icons.category_outlined` on accentSoft.
    - Otherwise: `categoryIcon(category.icon)` in `categoryColor(category.color, ink2)`, on that color at
      alpha 0.14 (light) or 0.22 (dark).
    - The glyph is 20 dp.
  - **Title:** `rowTitle` with an ellipsis. **Subtitle:** `caption` in ink2 with an ellipsis.
  - **Trailing:** `Column(mainAxisSize: min, crossAxisAlignment: end)` holding:
    - `TrailingAmount(amount, color:)`, where color is expense → ink, income → income, and
      transfer → ink2;
    - if `wallet != null`, the wallet name in `caption` ink2, ellipsized, right-aligned, limited to 40% of
      the screen width.
  - `onTap` is unchanged.

- [ ] **Step 1: Update the tests first.**
  - `history_test.dart`: the 3-tuple becomes `(title, subtitle, amount, wallet)`:
    - `expense(...)` gives subtitle `'Jajan & kopi'` and wallet `'BCA'`;
    - income gives `('PT Maju', 'Gaji', '+Rp5.000.000', 'BCA')`;
    - transfer gives `('BCA → GoPay', 'Pindah dana', 'Rp50.000', null)`;
    - several categories give `('Beberapa kategori', 'Beberapa kategori', '−Rp50.000', 'BCA')`;
    - one category on several lines gives `('Jajan & kopi', 'Jajan & kopi', '−Rp50.000', 'BCA')`.
  - `riwayat_screen_test.dart`, existing tests:
    - in 'shows this month by day…', replace `'Kopi · BCA'` with `'Kopi'` and add
      `expect(inRow('t1', 'BCA'), findsOneWidget)`;
    - in 'a row opens the form…', expect `inRow('t1', 'GoPay')` to find one widget and
      `inRow('t1', 'BCA')` to find nothing;
    - in 'Tambah opens an empty form', tap `find.byTooltip('Tambah transaksi')`.
    - `inRow(id, text)` is `find.descendant(of: find.byKey(ValueKey('transaction-$id')),
      matching: find.text(text))`.
  - `transaction_form_screen_test.dart:286`: expect `find.widgetWithText(LargeTitleScaffold, 'Riwayat')`.
  - New tests in `riwayat_screen_test.dart`:

```dart
testWidgets('amount colors: expense ink, income green, transfer ink2; all tabular', (tester) async {
  categories = FakeCategoryRepository(initial: [
    testCategory(id: 'c2', name: 'Kopi'),
    testCategory(id: 'c3', name: 'Bensin', sortOrder: 1),
    testCategory(id: 'g1', name: 'Gaji', type: CategoryType.income),
  ]);
  transactions = FakeTransactionRepository(initial: [
    testTransaction(merchantOrParty: 'Tuku', lines: [testLine(categoryId: 'c2')]),
    testTransaction(id: 't5', type: TransactionType.income, merchantOrParty: 'PT Maju',
        lines: [testLine(categoryId: 'g1', amount: 5000000)]),
    testTransaction(id: 't3', type: TransactionType.transfer, toWalletId: 'w2',
        transferAmount: 50000, occurredAt: DateTime(2026, 12, 1)),
  ]);
  await start(tester);
  TextStyle style(String text) => tester.widget<Text>(find.text(text)).style!;
  expect(style('\u2212Rp25.000').color, AppColors.light.ink);
  expect(style('+Rp5.000.000').color, AppColors.light.income);
  expect(style('Rp50.000').color, AppColors.light.ink2);
  for (final t in ['\u2212Rp25.000', '+Rp5.000.000', 'Rp50.000']) {
    expect(style(t).fontFeatures, contains(const FontFeature.tabularFigures()));
  }
});
testWidgets('dark mode: the expense amount uses the dark ink', (tester) async {
  useDarkMode(tester);
  await start(tester);
  expect(tester.widget<Text>(find.text('\u2212Rp25.000')).style!.color, AppColors.dark.ink);
});
testWidgets('a transfer shows no wallet under its amount', (tester) async {
  await start(tester);
  expect(inRow('t3', 'BCA → GoPay'), findsOneWidget);
  expect(inRow('t3', 'Pindah dana'), findsOneWidget);
  expect(inRow('t3', 'BCA'), findsNothing);
  expect(inRow('t3', 'GoPay'), findsNothing);
});
testWidgets('no FAB; the + button and the glass tab bar are there', (tester) async {
  await start(tester);
  expect(find.byType(FloatingActionButton), findsNothing);
  expect(find.byTooltip('Tambah transaksi'), findsOneWidget);
});
testWidgets('with a 48-dp inset the last row scrolls clear of the tab bar', (tester) async {
  useBottomInset(tester, 48);
  transactions = FakeTransactionRepository(initial: [
    for (var i = 1; i <= 30; i++)
      testTransaction(id: 'm$i', merchantOrParty: 'Toko $i',
          occurredAt: DateTime(2026, 12, 1 + i % 18, 10)),
  ]);
  await start(tester);
  await tester.fling(find.byType(CustomScrollView), const Offset(0, -6000), 3000);
  await tester.pumpAndSettle();
  final top = tester.getRect(find.byKey(const ValueKey('glass-tab-bar'))).top;
  // Day is 1 + i % 18, so only 'Toko 18' falls on 1 Dec: the oldest day, the last row.
  expect(tester.getRect(find.text('Toko 18')).bottom, lessThanOrEqualTo(top));
});
testWidgets('200% text on a 360-dp phone with a 15-digit amount', (tester) async {
  useTextScale(tester, 2.0);
  transactions = FakeTransactionRepository(initial: [
    testTransaction(merchantOrParty: 'Rekening tabungan bersama keluarga besar',
        lines: [testLine(categoryId: 'c2', amount: 999999999999999)]),
  ]);
  await start(tester, size: const Size(360, 640));
  expect(tester.takeException(), isNull);
  expect(find.text('\u2212Rp999.999.999.999.999'), findsOneWidget);
  await choose(tester, 'filter-wallet', 'GoPay');
  expect(tester.takeException(), isNull);
});
testWidgets('high contrast: no blur with a menu open, nor with the compact bar', (tester) async {
  useHighContrast(tester);
  await start(tester, size: const Size(400, 400));
  await tester.tap(find.byKey(const Key('filter-wallet')));
  await tester.pumpAndSettle();
  expect(find.byKey(const ValueKey('glass-menu')), findsOneWidget);
  expect(find.byType(BackdropFilter), findsNothing);
  await tester.tapAt(const Offset(395, 10));
  await tester.pumpAndSettle();
  await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
  await tester.pumpAndSettle();
  expect(find.byKey(const ValueKey('compact-title-bar')), findsOneWidget);
  expect(find.byType(BackdropFilter), findsNothing);
});
```

- [ ] **Step 2: Run them.** Run `flutter test test/features/transactions`. Expected: FAIL. The new record
  field, `filter-wallet` as a chip, the 'Tambah transaksi' tooltip, and `LargeTitleScaffold` do not exist
  on Riwayat yet.
- [ ] **Step 3: Implement** the `history.dart` change and the screen described above. The filter state, the
  fallback for deleted choices, `historyMonthProvider`, and the providers stay as they are.
- [ ] **Step 4: Check.** Run `flutter analyze && flutter test`. Expected: "No issues found!" and "All tests
  passed!".
- [ ] **Step 5: Commit.** Commit the two lib files and the three test files with the message "App: Riwayat
  in the glass design".

---

### Task 8: Docs, final check, push, stop

**Files:**
- Modify: `CLAUDE.md`

- [ ] **Step 1: Update `CLAUDE.md`.**
  - Under "Struktur", add three lines:
    - `app/lib/core/theme/`: the light/dark theme from the glass design tokens;
    - `app/lib/core/widgets/glass/`: the shared glass components;
    - `app/assets/fonts/inter/`: Inter 4.1, SIL OFL 1.1.
  - Add a row to the decisions table, dated 2026-12-20: "Tampilan: bahasa desain Apple gaya kaca, aksen
    Netral, terang/gelap ikut HP, latar gradasi dua warna senada; tata ulang tampilan (cara A), dikirim
    dua bagian. Lihat `docs/superpowers/specs/2026-12-20-desain-ui-kaca-design.md`".
- [ ] **Step 2: Run the full suite.** Run `cd app && flutter analyze && flutter test`. Expected:
  "No issues found!" and "All tests passed!". Report the test count next to the baseline of 249.
- [ ] **Step 3: Commit.** Commit `CLAUDE.md` with the message "Docs: glass UI Part 1 in CLAUDE.md".
- [ ] **Step 4: Push.**
  ```bash
  git push -u origin claude/zen-bohr-lcm299
  git fetch origin development && git merge-base --is-ancestor origin/development HEAD && git push origin HEAD:development
  ```
  If the ancestor check fails, stop and ask the user. Don't merge or force-push.
- [ ] **Step 5: Stop for the phone check (§10).** Tell the user, in Indonesian:
  - Pull `development`, then run:
    ```bash
    flutter run --profile --dart-define-from-file=env/dev.json
    ```
    Profile mode, because debug mode always stutters and would hide what we want to judge.
  - What to check:
    1. Light and dark (switch the phone setting).
    2. Text size at maximum.
    3. High contrast, if the phone is on Android 14+.
    4. Scrolling a long Riwayat: smooth under the blurred tab bar and compact bar?
    5. The filter menus.
  - Other screens already have the new colors and type but keep their old layout until Part 2.
  - Wait for the user's go-ahead before planning Part 2.
