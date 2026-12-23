import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import 'glass_surface.dart';

/// One row of a glass menu.
class GlassMenuItem<T> {
  const GlassMenuItem({
    required this.value,
    required this.label,
    this.trailing,
    this.depth = 0,
    this.selected = false,
    this.destructive = false,
    this.enabled = true,
  });

  final T value;
  final String label;

  /// Shown after the label, in the tabular caption style.
  final String? trailing;

  /// Indentation of 20 dp per level.
  final int depth;
  final bool selected;
  final bool destructive;

  /// A disabled row cannot be tapped; the menu stays open.
  final bool enabled;
}

/// Opens a glass menu next to [anchor] (global coordinates) on the root
/// navigator, so the scrim also covers the tab bar. Resolves to the tapped
/// item's value, or null when the menu is dismissed.
Future<T?> showGlassMenu<T>(
  BuildContext context, {
  required Rect anchor,
  required List<GlassMenuItem<T>> items,
  Widget? header,
}) {
  return Navigator.of(context, rootNavigator: true).push(
    _GlassMenuRoute<T>(
      anchor: anchor,
      items: items,
      header: header,
      scrim: AppColors.of(context).menuScrim,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      reduceMotion: MediaQuery.disableAnimationsOf(context),
    ),
  );
}

class _GlassMenuRoute<T> extends PopupRoute<T> {
  _GlassMenuRoute({
    required this.anchor,
    required this.items,
    required this.header,
    required this.scrim,
    required this.barrierLabel,
    required this.reduceMotion,
  });

  final Rect anchor;
  final List<GlassMenuItem<T>> items;
  final Widget? header;
  final Color scrim;
  final bool reduceMotion;

  @override
  final String barrierLabel;

  @override
  Color get barrierColor => scrim;

  @override
  bool get barrierDismissible => true;

  @override
  Duration get transitionDuration =>
      reduceMotion ? Duration.zero : const Duration(milliseconds: 180);

  @override
  Duration get reverseTransitionDuration =>
      reduceMotion ? Duration.zero : const Duration(milliseconds: 120);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final media = MediaQuery.of(context);
    return CustomSingleChildLayout(
      delegate: _MenuLayoutDelegate(
        anchor: anchor,
        padding: media.padding,
        contentWidth: _contentWidth(context),
      ),
      child: _MenuPanel<T>(items: items, header: header),
    );
  }

  /// The width the widest row needs. A selected row reserves room for its
  /// check; unselected rows do not.
  double _contentWidth(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    double measure(String text, TextStyle style) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: direction,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    }

    final label = AppTypography.menuItem;
    final trailing = AppTypography.money(AppTypography.caption);
    var widest = 0.0;
    for (final item in items) {
      var width = 16.0 + 20 * item.depth + measure(item.label, label) + 16;
      if (item.trailing != null) {
        width += 8 + measure(item.trailing!, trailing);
      }
      if (item.selected) width += 8 + 20;
      widest = math.max(widest, width);
    }
    return widest;
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (reduceMotion) return child;
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeOutCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.96, end: 1).animate(curved),
        child: child,
      ),
    );
  }
}

class _MenuLayoutDelegate extends SingleChildLayoutDelegate {
  _MenuLayoutDelegate({
    required this.anchor,
    required this.padding,
    required this.contentWidth,
  });

  final Rect anchor;
  final EdgeInsets padding;

  /// The width the widest row needs.
  final double contentWidth;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final maxWidth = math.max(0.0, math.min(320.0, constraints.maxWidth - 32));
    final minWidth = math.min(math.max(anchor.width, 262.0), maxWidth);
    final width = contentWidth.clamp(minWidth, maxWidth);
    final maxHeight = math.max(
      0.0,
      math.min(
        400.0,
        constraints.maxHeight - padding.top - padding.bottom - 16,
      ),
    );
    return BoxConstraints(
      minWidth: width,
      maxWidth: width,
      maxHeight: maxHeight,
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final maxX = math.max(16.0, size.width - 16 - childSize.width);
    final x = anchor.left.clamp(16.0, maxX);
    var y = anchor.bottom + 8;
    if (y + childSize.height > size.height - padding.bottom - 8) {
      y = math.max(padding.top + 8, anchor.top - 8 - childSize.height);
    }
    return Offset(x, y);
  }

  @override
  bool shouldRelayout(_MenuLayoutDelegate old) =>
      old.anchor != anchor ||
      old.padding != padding ||
      old.contentWidth != contentWidth;
}

class _MenuPanel<T> extends StatefulWidget {
  const _MenuPanel({required this.items, required this.header});

  final List<GlassMenuItem<T>> items;
  final Widget? header;

  @override
  State<_MenuPanel<T>> createState() => _MenuPanelState<T>();
}

class _MenuPanelState<T> extends State<_MenuPanel<T>> {
  ScrollController? _controller;

  static const _listPadding = 6.0;

  double _itemExtent(BuildContext context) =>
      math.max(48, MediaQuery.textScalerOf(context).scale(22) + 16);

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final extent = _itemExtent(context);
    final selectedIndex = widget.items.indexWhere((item) => item.selected);

    return GlassSurface(
      key: const ValueKey('glass-menu'),
      level: GlassLevel.strong,
      blur: true,
      floating: true,
      shape: const RoundedSuperellipseBorder(
        borderRadius: BorderRadius.all(Radius.circular(24)),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.header != null) ...[
              widget.header!,
              Divider(height: 1, thickness: 0.5, color: colors.menuSeparator),
            ],
            Flexible(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // Never start past the real end of the list.
                  final maxOffset = math.max(
                    0.0,
                    widget.items.length * extent +
                        2 * _listPadding -
                        constraints.maxHeight,
                  );
                  _controller ??= ScrollController(
                    initialScrollOffset: math.min(
                      math.max(0, (selectedIndex - 2) * extent),
                      maxOffset,
                    ),
                  );
                  return ListView.builder(
                    controller: _controller,
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(vertical: _listPadding),
                    itemExtent: extent,
                    itemCount: widget.items.length,
                    itemBuilder: (context, index) =>
                        _MenuItemRow<T>(item: widget.items[index]),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuItemRow<T> extends StatelessWidget {
  const _MenuItemRow({required this.item});

  final GlassMenuItem<T> item;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final color = !item.enabled
        ? colors.ink3
        : item.destructive
        ? colors.danger
        : colors.ink;
    return Semantics(
      button: true,
      enabled: item.enabled,
      selected: item.selected,
      child: InkWell(
        onTap: item.enabled
            ? () => Navigator.of(context).pop(item.value)
            : null,
        child: Padding(
          padding: EdgeInsets.only(left: 16.0 + 20 * item.depth, right: 16),
          child: LayoutBuilder(
            builder: (context, constraints) => Row(
              children: [
                Expanded(
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.menuItem.copyWith(color: color),
                  ),
                ),
                if (item.trailing != null) ...[
                  const SizedBox(width: 8),
                  // A huge amount shrinks, so the label stays readable.
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: constraints.maxWidth * 0.6,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        item.trailing!,
                        maxLines: 1,
                        style: AppTypography.money(AppTypography.caption)
                            .copyWith(color: colors.ink2),
                      ),
                    ),
                  ),
                ],
                if (item.selected) ...[
                  const SizedBox(width: 8),
                  Icon(Icons.check_rounded, size: 20, color: color),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
