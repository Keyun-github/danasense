import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import 'grouped_section.dart';

/// A solid card with a "Diarsipkan (n)" row that opens to show [children] in
/// the same card. It starts closed.
class ArchivedSection extends StatefulWidget {
  const ArchivedSection({
    super.key,
    required this.count,
    required this.children,
    this.separatorIndent = 16,
  });

  final int count;
  final List<Widget> children;
  final double separatorIndent;

  @override
  State<ArchivedSection> createState() => _ArchivedSectionState();
}

class _ArchivedSectionState extends State<ArchivedSection> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return GroupedSection(
      margin: EdgeInsets.zero,
      separatorIndent: widget.separatorIndent,
      children: [
        MergeSemantics(
          child: Semantics(
            button: true,
            expanded: _open,
            child: InkWell(
              onTap: () => setState(() => _open = !_open),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        child: Text(
                          'Diarsipkan (${widget.count})',
                          style: AppTypography.rowTitle.copyWith(
                            color: colors.ink,
                          ),
                        ),
                      ),
                      AnimatedRotation(
                        turns: _open ? 0.5 : 0,
                        duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : const Duration(milliseconds: 200),
                        curve: Curves.easeOutCubic,
                        child: Icon(
                          Icons.expand_more_rounded,
                          size: 22,
                          color: colors.ink2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (_open) ...widget.children,
      ],
    );
  }
}
