import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/content_width.dart';

/// Placeholder until transactions can be recorded (Phase 3 Part 3).
class RiwayatScreen extends StatelessWidget {
  const RiwayatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat')),
      body: const ContentWidth(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Riwayat transaksi segera hadir.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
