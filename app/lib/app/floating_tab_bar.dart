import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_typography.dart';
import '../core/widgets/glass/glass_surface.dart';

/// The floating bar never grows past this width (spec §6.5).
const double _kMaxWidth = 440;
const double _kHeight = 64;
const double _kPadding = 6;
const double _kGap = 4;
const double _kTab = 52;

/// Space the active tab's name may not use: bar padding, the three inactive
/// circles with their gaps, and the pill's own padding, icon, and gap.
const double _kReserved =
    _kPadding * 2 + 3 * _kTab + 3 * _kGap + (14 + 22 + 8 + 18);

class _TabSpec {
  const _TabSpec(this.name, this.icon, this.activeIcon);
  final String name;
  final IconData icon;
  final IconData activeIcon;
}

const _tabs = [
  _TabSpec('Beranda', Icons.home_outlined, Icons.home_rounded),
  _TabSpec('Riwayat', Icons.receipt_long_outlined, Icons.receipt_long_rounded),
  _TabSpec('Kategori', Icons.category_outlined, Icons.category_rounded),
  _TabSpec(
    'Dompet',
    Icons.account_balance_wallet_outlined,
    Icons.account_balance_wallet_rounded,
  ),
];

/// The dark-glass capsule with the four main tabs. Only the active tab shows
/// its name, in a pill (spec §6.5).
class FloatingTabBar extends StatelessWidget {
  const FloatingTabBar({
    super.key,
    required this.currentIndex,
    required this.onSelect,
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _kMaxWidth),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final nameMax = (constraints.maxWidth - _kReserved).clamp(
                0.0,
                double.infinity,
              );
              return GlassSurface(
                key: const ValueKey('glass-tab-bar'),
                level: GlassLevel.dark,
                blur: true,
                floating: true,
                shape: const StadiumBorder(),
                child: SizedBox(
                  height: _kHeight,
                  child: Padding(
                    padding: const EdgeInsets.all(_kPadding),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final (i, tab) in _tabs.indexed) ...[
                          if (i > 0) const SizedBox(width: _kGap),
                          _TabItem(
                            tab: tab,
                            active: i == currentIndex,
                            nameMaxWidth: nameMax,
                            duration: reduceMotion
                                ? Duration.zero
                                : const Duration(milliseconds: 200),
                            onTap: () => onSelect(i),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.tab,
    required this.active,
    required this.nameMaxWidth,
    required this.duration,
    required this.onTap,
  });

  final _TabSpec tab;
  final bool active;
  final double nameMaxWidth;
  final Duration duration;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final Widget content;
    if (active) {
      content = DecoratedBox(
        key: const ValueKey('tab-pill'),
        decoration: ShapeDecoration(
          color: colors.tabPill,
          shape: const StadiumBorder(),
        ),
        child: SizedBox(
          height: _kTab,
          child: Padding(
            padding: const EdgeInsets.only(left: 14, right: 18),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(tab.activeIcon, size: 22, color: colors.onTabPill),
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: nameMaxWidth),
                  // The name stops growing at 130%, then shrinks to fit.
                  child: MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1.3,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        tab.name,
                        maxLines: 1,
                        softWrap: false,
                        style: AppTypography.smallButton.copyWith(
                          color: colors.onTabPill,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } else {
      content = Tooltip(
        message: tab.name,
        excludeFromSemantics: true,
        child: SizedBox(
          width: _kTab,
          height: _kTab,
          child: Center(child: Icon(tab.icon, size: 24, color: colors.tabIcon)),
        ),
      );
    }

    return Semantics(
      key: ValueKey('tab-${tab.name}'),
      button: true,
      selected: active,
      label: tab.name,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        // AnimatedSize rejects a zero duration, so reduce motion skips it.
        child: duration == Duration.zero
            ? content
            : AnimatedSize(
                duration: duration,
                curve: Curves.easeOutCubic,
                alignment: Alignment.centerLeft,
                child: content,
              ),
      ),
    );
  }
}
