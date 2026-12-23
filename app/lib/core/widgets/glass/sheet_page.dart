import 'dart:math' as math;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../content_width.dart';
import '../fitted_title.dart';
import '../route_title.dart';
import '../solid/round_icon_button.dart';

// (plan) 320 ms in, 260 ms out.
const _enterDuration = Duration(milliseconds: 320);
const _exitDuration = Duration(milliseconds: 260);

/// The route page for a [SheetPage]. The page itself animates: it reads the
/// route animation, so the transition here leaves the child as it is. With
/// [reduceMotion] the sheet is in place at once.
Page<T> sheetPage<T>({
  required LocalKey key,
  required bool reduceMotion,
  required Widget child,
}) => CustomTransitionPage<T>(
  key: key,
  opaque: true,
  transitionDuration: reduceMotion ? Duration.zero : _enterDuration,
  reverseTransitionDuration: reduceMotion ? Duration.zero : _exitDuration,
  transitionsBuilder: (context, animation, secondaryAnimation, child) => child,
  child: child,
);

/// The same route as [sheetPage], for [Navigator.push]: a page cannot be
/// pushed imperatively.
Route<T> sheetRoute<T>({required bool reduceMotion, required Widget child}) =>
    PageRouteBuilder<T>(
      transitionDuration: reduceMotion ? Duration.zero : _enterDuration,
      reverseTransitionDuration: reduceMotion ? Duration.zero : _exitDuration,
      pageBuilder: (context, animation, secondaryAnimation) => child,
    );

/// A form page drawn as a sheet (spec §7 item 9): it slides up over the
/// dimmed canvas, with ✕ ("Batal"), the title, [actions] and the [saveLabel]
/// button in its header, [body] scrolling below and [bottomBar] fixed under it.
/// No blur: nothing moves behind it.
class SheetPage extends StatelessWidget {
  const SheetPage({
    super.key,
    required this.title,
    required this.onSave,
    this.saveLabel = 'Simpan',
    this.actions = const [],
    required this.body,
    this.bottomBar,
  });

  final String title;

  /// Null disables the header button.
  final VoidCallback? onSave;

  /// The header button's text; null leaves the button out.
  final String? saveLabel;

  /// Shown before the header button.
  final List<Widget> actions;
  final Widget body;

  /// Always visible, above the keyboard.
  final Widget? bottomBar;

  static final _slide = Tween<Offset>(
    begin: const Offset(0, 1),
    end: Offset.zero,
  ).chain(CurveTween(curve: Curves.easeOutCubic));

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final highContrast = MediaQuery.highContrastOf(context);
    final padding = MediaQuery.paddingOf(context);
    final animation =
        ModalRoute.of(context)?.animation ?? kAlwaysCompleteAnimation;

    final sheet = DecoratedBox(
      key: const Key('sheet'),
      decoration: ShapeDecoration(
        color: highContrast ? colors.card : colors.sheet,
        // (plan) The bottom stays square: it runs off the screen edge.
        shape: const RoundedSuperellipseBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(36)),
        ),
        shadows: highContrast
            ? null
            : [
                BoxShadow(
                  color: colors.sheetShadow,
                  blurRadius: 40,
                  offset: const Offset(0, -10),
                ),
              ],
      ),
      child: Column(
        children: [
          _SheetHeader(
            title: title,
            onSave: onSave,
            saveLabel: saveLabel,
            actions: actions,
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                16,
                8,
                16,
                24 + (bottomBar == null ? padding.bottom : 0),
              ),
              child: body,
            ),
          ),
          if (bottomBar case final bar?) ...[
            Divider(
              height: 1,
              thickness: 1,
              color: highContrast ? colors.firmBorder : colors.separator,
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 8 + padding.bottom),
              child: bar,
            ),
          ],
        ],
      ),
    );

    return Scaffold(
      backgroundColor: const Color(0x00000000),
      body: Stack(
        children: [
          Positioned.fill(
            child: FadeTransition(
              opacity: animation,
              child: ColoredBox(
                color: colors.canvas,
                child: ColoredBox(color: colors.sheetBackdrop),
              ),
            ),
          ),
          Positioned(
            top: math.max(54, padding.top + 8),
            left: 8,
            right: 8,
            bottom: 0,
            child: SlideTransition(
              position: animation.drive(_slide),
              child: ContentWidth(child: sheet),
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({
    required this.title,
    required this.onSave,
    required this.saveLabel,
    required this.actions,
  });

  final String title;
  final VoidCallback? onSave;
  final String? saveLabel;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    // At least 64 tall; it grows with the title at very large text sizes.
    final height = math.max(
      64.0,
      MediaQuery.textScalerOf(context).scale(22) + 16,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: SizedBox(
        height: height,
        // Centers the title on the sheet when it fits between the buttons.
        child: NavigationToolbar(
          middleSpacing: 8,
          leading: RoundIconButton(
            icon: Icons.close_rounded,
            tooltip: 'Batal',
            onPressed: () => Navigator.maybePop(context),
          ),
          middle: RouteTitle(
            child: FittedTitle(
              title,
              textAlign: TextAlign.center,
              minScale: 0.7,
              style: AppTypography.sheetTitle.copyWith(color: colors.ink),
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ...actions,
              if (saveLabel case final label?)
                FilledButton(
                  onPressed: onSave,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    textStyle: AppTypography.smallButton,
                  ),
                  child: Text(label),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
