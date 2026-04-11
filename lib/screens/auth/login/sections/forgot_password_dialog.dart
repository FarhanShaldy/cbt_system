// ══════════════════════════════════════════════════════════════
// FILE   : forgot_password_dialog.dart
// Fungsi : Dialog reset password — input email, kirim via notifier
// State  : loginProvider (resetPassword)
// Methods: resetPassword()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../login_notifier.dart';

void showForgotPasswordDialog(BuildContext context, WidgetRef ref) {
  final emailController = TextEditingController();

  showDialog(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Reset Password'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Masukkan email Anda untuk menerima link reset password.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Email',
              hintText: 'masukkan@email.com',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: () async {
            final email = emailController.text.trim();
            if (email.isNotEmpty) {
              final success =
                  await ref.read(loginProvider.notifier).resetPassword(email);
              if (success && context.mounted) {
                Navigator.pop(dialogContext);
              }
            }
          },
          child: const Text('Kirim'),
        ),
      ],
    ),
  );
}
