// ══════════════════════════════════════════════════════════════
// FILE   : password_section.dart
// SECTION: Password
// Fungsi : Menampilkan field password dan konfirmasi password
//          Cross-validation: konfirmasi harus cocok dengan password di state
// State  : RegisterState via registerProvider
// Methods: updatePassword(), toggleObscurePassword(), toggleObscureConfirmPassword()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../register_notifier.dart';

class PasswordSection extends ConsumerWidget {
  const PasswordSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(registerProvider);
    final notifier = ref.read(registerProvider.notifier);

    return Column(
      children: [
        // Password
        TextFormField(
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
              onPressed: state.isLoading ? null : notifier.toggleObscurePassword,
            ),
          ),
          enabled: !state.isLoading,
          onChanged: notifier.updatePassword,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Password tidak boleh kosong';
            }
            if (value.length < 6) {
              return 'Password minimal 6 karakter';
            }
            return null;
          },
        ),

        const SizedBox(height: 16),

        // Konfirmasi Password
        // Cross-validation: bandingkan value dengan state.password (bukan controller)
        // state.password selalu up-to-date karena section ini watches registerProvider
        TextFormField(
          obscureText: state.obscureConfirmPassword,
          decoration: InputDecoration(
            labelText: 'Konfirmasi Password',
            hintText: 'Masukkan kembali password',
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(
              icon: Icon(
                state.obscureConfirmPassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
              onPressed:
                  state.isLoading ? null : notifier.toggleObscureConfirmPassword,
            ),
          ),
          enabled: !state.isLoading,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Konfirmasi password tidak boleh kosong';
            }
            if (value != state.password) {
              return 'Password tidak cocok';
            }
            return null;
          },
        ),
      ],
    );
  }
}
