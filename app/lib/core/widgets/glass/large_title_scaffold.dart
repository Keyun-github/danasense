import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../../theme/app_typography.dart';
import '../content_width.dart';
import 'ambient_background.dart';
import 'glass_surface.dart';

/// A page with a large title that collapses into a blurred glass bar once the
/// content scrolls past it.
class LargeTitleScaffold extends StatefulWidget {
  const LargeTitleScaffold({
    super.key,
    required this.title,
    this.actions = const [],
    required this.slivers,
  });

  final String title;
  final List<Widget> actions;
  final List<Widget> slivers;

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
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyleFor(Theme.of(context).brightness),
      child: Scaffold(
        backgroundColor: const Color(0x00000000),
        body: AmbientBackground(
          child: Stack(
            children: [
              ContentWidth(
                child: NotificationListener<ScrollUpdateNotification>(
                  onNotification: _onScroll,
                  child: CustomScrollView(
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
                                Expanded(
                                  child: Text(
                                    widget.title,
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineLarge,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                ...widget.actions,
                              ],
                            ),
                          ),
                        ),
                      ),
                      ...widget.slivers,
                      SliverToBoxAdapter(
                        child: SizedBox(height: padding.bottom + 24),
                      ),
                    ],
                  ),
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
                          actions: widget.actions,
                        )
                      : const SizedBox.shrink(
                          key: ValueKey('compact-bar-none'),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompactBar extends StatelessWidget {
  const _CompactBar({super.key, required this.title, required this.actions});

  final String title;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return GlassSurface(
      key: const ValueKey('compact-title-bar'),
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
                    horizontal: 16 + 52.0 * actions.length,
                  ),
                  child: Text(
                    title,
                    style: AppTypography.button.copyWith(
                      color: AppColors.of(context).ink,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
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
