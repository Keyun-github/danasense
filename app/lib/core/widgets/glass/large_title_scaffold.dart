import 'dart:math' as math;

import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../theme/app_typography.dart';
import '../content_width.dart';
import '../route_title.dart';
import 'glass_surface.dart';

/// A page with a large title that collapses into a blurred glass bar once the
/// content scrolls past it.
class LargeTitleScaffold extends StatefulWidget {
  const LargeTitleScaffold({
    super.key,
    required this.title,
    this.actions = const [],
    required this.slivers,
    this.kicker,
    this.onRefresh,
    this.leading,
    this.bottomBar,
    this.namesRoute = false,
  });

  /// A small line above the title, e.g. today's date.
  final String? kicker;

  /// Pulling the page down calls this.
  final Future<void> Function()? onRefresh;

  final String title;
  final List<Widget> actions;
  final List<Widget> slivers;

  /// Shown before the title, e.g. a back button.
  final Widget? leading;

  /// Fixed under the scroll area, above the system bar.
  final Widget? bottomBar;

  /// For pushed pages: screen readers announce the title as the route opens.
  final bool namesRoute;

  @override
  State<LargeTitleScaffold> createState() => _LargeTitleScaffoldState();
}

class _LargeTitleScaffoldState extends State<LargeTitleScaffold> {
  static const _collapseOffset = 44.0;

  bool _collapsed = false;

  bool _onScroll(ScrollUpdateNotification notification) {
    if (notification.depth == 0 && notification.metrics.axis == Axis.vertical) {
      final collapsed = notification.metrics.pixels > _collapseOffset;
      if (collapsed != _collapsed) setState(() => _collapsed = collapsed);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final colors = AppColors.of(context);
    final onRefresh = widget.onRefresh;
    final bottomBar = widget.bottomBar;
    // Always a heading; RouteTitle is one already. Two header annotations
    // would split it from the route name.
    final largeTitle = _LargeTitle(widget.title);
    final title = widget.namesRoute
        ? RouteTitle(child: largeTitle)
        : Semantics(header: true, child: largeTitle);
    Widget scroll = CustomScrollView(
      physics: onRefresh == null ? null : const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: EdgeInsets.only(top: padding.top + 8),
          sliver: SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                spacing: 8,
                children: [
                  ?widget.leading,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (widget.kicker != null) ...[
                          Text(
                            widget.kicker!,
                            style: AppTypography.smallLabel.copyWith(
                              color: colors.ink2,
                            ),
                          ),
                          const SizedBox(height: 2),
                        ],
                        title,
                      ],
                    ),
                  ),
                  ...widget.actions,
                ],
              ),
            ),
          ),
        ),
        ...widget.slivers,
        // The bottom bar already covers the system inset.
        SliverToBoxAdapter(
          child: SizedBox(height: bottomBar == null ? padding.bottom + 24 : 24),
        ),
      ],
    );
    if (onRefresh != null) {
      scroll = RefreshIndicator(
        edgeOffset: padding.top,
        onRefresh: onRefresh,
        child: scroll,
      );
    }
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyleFor(Theme.of(context).brightness),
      child: Scaffold(
        body: Stack(
          children: [
            ContentWidth(
              child: Column(
                children: [
                  Expanded(
                    child: NotificationListener<ScrollUpdateNotification>(
                      onNotification: _onScroll,
                      child: scroll,
                    ),
                  ),
                  if (bottomBar != null) _BottomBar(child: bottomBar),
                ],
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: AnimatedSwitcher(
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 150),
                child: _collapsed
                    ? _CompactBar(
                        key: const ValueKey('compact-bar-shown'),
                        title: widget.title,
                        leading: widget.leading,
                        actions: widget.actions,
                      )
                    : const SizedBox.shrink(key: ValueKey('compact-bar-none')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The large title on up to two lines. At large text sizes it shrinks as far
/// as needed to keep its longest word whole. It also gives up some enlargement,
/// never going below its normal size, to show the whole title before it
/// resorts to the ellipsis.
class _LargeTitle extends StatelessWidget {
  const _LargeTitle(this.title);

  final String title;

  /// How much to enlarge the title to show it in [maxWidth].
  double _fit(BuildContext context, TextStyle style, double maxWidth) {
    var drawn = DefaultTextStyle.of(context).style.merge(style);
    if (MediaQuery.boldTextOf(context)) {
      drawn = drawn.merge(const TextStyle(fontWeight: FontWeight.bold));
    }
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      locale: Localizations.maybeLocaleOf(context),
    );
    void layout(String text, double factor, {double width = double.infinity}) {
      painter
        ..text = TextSpan(text: text, style: drawn)
        ..textScaler = TextScaler.linear(factor)
        ..layout(maxWidth: width);
    }

    final size = style.fontSize!;
    var factor = MediaQuery.textScalerOf(context).scale(size) / size;

    var widest = 0.0;
    for (final word in title.split(RegExp(r'\s+'))) {
      layout(word, factor);
      widest = math.max(widest, painter.width);
    }
    if (widest > maxWidth) factor *= maxWidth / widest;

    painter.maxLines = 2;
    while (factor > 1) {
      layout(title, factor, width: maxWidth);
      if (!painter.didExceedMaxLines) break;
      factor = math.max(1, factor * 0.95);
    }
    painter.dispose();
    return factor;
  }

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.headlineLarge!;
    return LayoutBuilder(
      builder: (context, constraints) => Text(
        title,
        style: style,
        textScaler: TextScaler.linear(
          _fit(context, style, constraints.maxWidth),
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Divider(
          height: 1,
          thickness: 1,
          color: MediaQuery.highContrastOf(context)
              ? colors.firmBorder
              : colors.separator,
        ),
        SafeArea(
          top: false,
          child: Padding(padding: const EdgeInsets.all(16), child: child),
        ),
      ],
    );
  }
}

class _CompactBar extends StatelessWidget {
  const _CompactBar({
    super.key,
    required this.title,
    required this.leading,
    required this.actions,
  });

  final String title;
  final Widget? leading;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return GlassSurface(
      key: const ValueKey('compact-title-bar'),
      level: GlassLevel.canvas,
      blur: true,
      shape: const RoundedRectangleBorder(),
      child: Padding(
        padding: EdgeInsets.only(top: top),
        child: SizedBox(
          height: 52,
          child: Stack(
            children: [
              Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal:
                        16 +
                        52.0 * (actions.length + (leading == null ? 0 : 1)),
                  ),
                  child: Text(
                    title,
                    style: AppTypography.sheetTitle.copyWith(
                      color: AppColors.of(context).ink,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              if (leading case final leading?)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 12),
                    child: leading,
                  ),
                ),
              Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Row(mainAxisSize: MainAxisSize.min, children: actions),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
