// ══════════════════════════════════════════════════════════════
// FILE   : forgot_password_dialog.dart
// Fungsi : Dialog reset password — input email, kirim via notifier
// State  : loginProvider (resetPassword)
// Methods: resetPassword()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../login_notifier.dart';
import '../../../../providers/notification_provider.dart';

void showForgotPasswordDialog(BuildContext context, WidgetRef ref) {
  showDialog(
    context: context,
    builder: (_) => _ForgotPasswordDialog(ref: ref),
  );
}

// Widget privat yang mengelola controller dan loading state secara mandiri.
// Memastikan controller di-dispose saat dialog ditutup.
class _ForgotPasswordDialog extends StatefulWidget {
  final WidgetRef ref;

  const _ForgotPasswordDialog({required this.ref});

  @override
  State<_ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<_ForgotPasswordDialog> {
  final _emailController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _handleSend() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) return;

    setState(() => _isLoading = true);
    final success =
        await widget.ref.read(loginProvider.notifier).resetPassword(email);
    if (success && mounted) {
      Navigator.pop(context);
      widget.ref.read(notificationProvider.notifier).showSuccess(
        'Link reset password telah dikirim ke email Anda',
      );
    } else if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Reset Password'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Masukkan email Anda untuk menerima link reset password.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            enabled: !_isLoading,
            decoration: const InputDecoration(
              labelText: 'Email',
              hintText: 'masukkan@email.com',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _handleSend,
          child: _isLoading
              ? const SizedBox(
                  height: 16,
                  width: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Kirim'),
        ),
      ],
    );
  }
}
