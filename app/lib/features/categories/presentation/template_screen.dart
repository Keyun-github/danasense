import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/glass/large_title_scaffold.dart';
import '../../../core/widgets/solid/round_icon_button.dart';
import '../application/categories_controller.dart';
import '../domain/category_selection.dart';
import '../domain/category_templates.dart';
import 'category_picker.dart';

/// "Tambah dari template": the D5 templates the user does not have yet.
class TemplateScreen extends ConsumerStatefulWidget {
  const TemplateScreen({super.key});

  @override
  ConsumerState<TemplateScreen> createState() => _TemplateScreenState();
}

class _TemplateScreenState extends ConsumerState<TemplateScreen> {
  // Read once: the offer must not change while the batch is being saved.
  late final _existing = ref.read(categoriesProvider).value ?? const [];
  late final _missing = CategorySelection.missingFrom(
    kCategoryTemplates,
    _existing,
  );

  @override
  Widget build(BuildContext context) {
    const title = 'Tambah dari template';
    final back = RoundIconButton(
      icon: Icons.arrow_back_rounded,
      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
      onPressed: () =>
          context.canPop() ? context.pop() : context.go(Routes.kategori),
    );
    if (_missing.nodes.isEmpty) {
      return LargeTitleScaffold(
        title: title,
        leading: back,
        namesRoute: true,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.all(20),
            sliver: SliverToBoxAdapter(
              child: Text(
                'Semua kategori template sudah ada.',
                style: AppTypography.body.copyWith(
                  color: AppColors.of(context).ink2,
                ),
              ),
            ),
          ),
        ],
      );
    }
    return CategoryPicker(
      title: title,
      leading: back,
      initial: _missing,
      existing: _existing,
      submitLabel: 'Tambah',
      canSubmit: (selection) => selection.hasChecked,
      onSaved: () =>
          context.canPop() ? context.pop() : context.go(Routes.kategori),
    );
  }
}
