import 'package:material_ui/material_ui.dart';

import '../domain/wallet.dart';

/// A wallet's name on one line, with a star when it is the primary wallet.
class WalletName extends StatelessWidget {
  const WalletName(this.wallet, {super.key});

  final Wallet wallet;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 4,
      children: [
        Flexible(child: Text(wallet.name, overflow: TextOverflow.ellipsis)),
        if (wallet.isPrimary)
          Tooltip(
            key: Key('primary-star-${wallet.id}'),
            message: 'Dompet utama',
            child: Icon(
              Icons.star,
              size: 18,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
      ],
    );
  }
}
