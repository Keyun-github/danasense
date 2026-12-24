import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// A centered line in place of a list: nothing to show, or a failed load with
/// the button that tries again.
class ScreenMessage extends StatelessWidget {
  const ScreenMessage(this.text, {super.key, this.action, this.onPressed});

  final String text;

  /// The button's label; null for no button.
  final String? action;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        spacing: 16,
        children: [
          Text(
            text,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge!
                .copyWith(color: AppColors.of(context).ink2),
          ),
          if (action != null)
            OutlinedButton(onPressed: onPressed, child: Text(action!)),
        ],
      ),
    );
  }
}
