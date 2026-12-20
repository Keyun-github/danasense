import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/widgets/content_width.dart';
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
    return Scaffold(
      appBar: AppBar(title: const Text('Tambah dari template')),
      body: _missing.nodes.isEmpty
          ? const ContentWidth(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Semua kategori template sudah ada.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : CategoryPicker(
              initial: _missing,
              existing: _existing,
              submitLabel: 'Tambah',
              canSubmit: (selection) => selection.hasChecked,
              onSaved: () => context.canPop()
                  ? context.pop()
                  : context.go(Routes.kategori),
            ),
    );
  }
}
