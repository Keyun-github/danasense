import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/content_width.dart';
import '../data/auth_repository.dart';

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  bool _busy = false;
  String? _error;

  Future<void> _signIn() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).signInWithGoogle();
      // On success the router guard navigates away.
    } on SignInFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Terjadi kesalahan. Periksa koneksi internet.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ContentWidth(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Shrinks at large text rather than breaking the word.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'DanaSense',
                      key: const Key('brand'),
                      style: AppTypography.largeTitle.copyWith(
                        fontSize: 40,
                        fontWeight: FontWeight.w800,
                        color: c.ink,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Catat keuangan pribadi dari struk, bukti transfer, dan QRIS.',
                    textAlign: TextAlign.center,
                    style: AppTypography.body.copyWith(color: c.ink2),
                  ),
                  const SizedBox(height: 32),
                  FilledButton.icon(
                    key: const Key('google-sign-in'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 52),
                    ),
                    onPressed: _busy ? null : _signIn,
                    icon: _busy
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.login_rounded),
                    label: const Text('Masuk dengan Google'),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      _error!,
                      key: const Key('sign-in-error'),
                      textAlign: TextAlign.center,
                      style: AppTypography.body.copyWith(color: c.danger),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
