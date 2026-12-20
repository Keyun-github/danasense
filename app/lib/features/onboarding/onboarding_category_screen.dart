import 'package:material_ui/material_ui.dart';

import '../auth/presentation/sign_out_button.dart';
import '../categories/domain/category_selection.dart';
import '../categories/domain/category_templates.dart';
import '../categories/presentation/category_picker.dart';

/// Second step for a new user. The router moves on once there is an expense
/// category.
class OnboardingCategoryScreen extends StatelessWidget {
  const OnboardingCategoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pilih kategori'),
        actions: const [SignOutButton()],
      ),
      body: CategoryPicker(
        initial: CategorySelection.fromTemplates(kCategoryTemplates),
        submitLabel: 'Lanjut',
        canSubmit: (selection) => selection.hasCheckedExpense,
        blockedHint: 'Pilih minimal satu kategori pengeluaran.',
        intro:
            'Centang kategori yang kamu pakai, atau buat sendiri. '
            'Minimal satu kategori pengeluaran.',
        allowCustom: true,
      ),
    );
  }
}
