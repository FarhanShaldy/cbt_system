// ══════════════════════════════════════════════════════════════
// FILE   : login_form_section.dart
// SECTION: Form Login
// Fungsi : Menampilkan email field, password field, dan
//          tombol "Lupa password?"
// State  : LoginState via loginProvider
// Methods: updateEmail(), updatePassword(), toggleObscurePassword()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../login_notifier.dart';
import 'forgot_password_dialog.dart';

class LoginFormSection extends ConsumerStatefulWidget {
  const LoginFormSection({super.key});

  @override
  ConsumerState<LoginFormSection> createState() => LoginFormSectionState();
}

// State class dibuat public (tanpa _) agar login_screen.dart bisa mengaksesnya
// via GlobalKey<LoginFormSectionState> untuk sync controller saat fillDemoAccount.
class LoginFormSectionState extends ConsumerState<LoginFormSection> {
  // Controllers dipakai hanya untuk sync teks saat fillDemoAccount dipanggil
  // dari screen. Nilai aktual tetap dibaca dari state via onChanged.
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // Expose controllers agar screen bisa sync teks saat fillDemoAccount.
  // Dipanggil oleh: login_screen.dart → _onFillDemoAccount()
  TextEditingController get emailController => _emailController;
  TextEditingController get passwordController => _passwordController;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(loginProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Email field
        TextFormField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Email',
            hintText: 'masukkan@email.com',
            prefixIcon: Icon(Icons.email_outlined),
          ),
          onChanged: (v) => ref.read(loginProvider.notifier).updateEmail(v),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Email tidak boleh kosong';
            }
            if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                .hasMatch(value.trim())) {
              return 'Format email tidak valid';
            }
            return null;
          },
          enabled: !state.isLoading,
        ),

        const SizedBox(height: 16),

        // Password field
        TextFormField(
          controller: _passwordController,
          obscureText: state.obscurePassword,
          decoration: InputDecoration(
            labelText: 'Password',
            hintText: 'Masukkan password',
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(
              icon: Icon(
                state.obscurePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
              onPressed: state.isLoading
                  ? null
                  : () => ref.read(loginProvider.notifier).toggleObscurePassword(),
            ),
          ),
          onChanged: (v) => ref.read(loginProvider.notifier).updatePassword(v),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Password tidak boleh kosong';
            }
            if (value.length < 6) {
              return 'Password minimal 6 karakter';
            }
            return null;
          },
          enabled: !state.isLoading,
        ),

        const SizedBox(height: 8),

        // Forgot password link
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: state.isLoading
                ? null
                : () => showForgotPasswordDialog(context, ref),
            child: Text(
              'Lupa password?',
              style: TextStyle(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
