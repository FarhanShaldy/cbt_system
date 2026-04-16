// ══════════════════════════════════════════════════════════════
// FILE   : personal_info_section.dart
// SECTION: Personal Info
// Fungsi : Menampilkan field nama lengkap, email, dan pilihan peran
// State  : RegisterState via registerProvider
// Methods: updateName(), updateEmail(), updateRole()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../providers/auth_provider.dart';
import '../register_notifier.dart';

class PersonalInfoSection extends ConsumerWidget {
  const PersonalInfoSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(registerProvider);
    final notifier = ref.read(registerProvider.notifier);

    return Column(
      children: [
        // Nama Lengkap
        TextFormField(
          decoration: const InputDecoration(
            labelText: 'Nama Lengkap',
            hintText: 'Masukkan nama lengkap',
            prefixIcon: Icon(Icons.person_outline),
          ),
          enabled: !state.isLoading,
          onChanged: notifier.updateName,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Nama lengkap tidak boleh kosong';
            }
            return null;
          },
        ),

        const SizedBox(height: 16),

        // Email
        TextFormField(
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Email',
            hintText: 'masukkan@email.com',
            prefixIcon: Icon(Icons.email_outlined),
          ),
          enabled: !state.isLoading,
          onChanged: notifier.updateEmail,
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
        ),

        const SizedBox(height: 16),

        // Peran
        DropdownButtonFormField<UserRole>(
          initialValue: state.selectedRole,
          decoration: const InputDecoration(
            labelText: 'Peran',
            prefixIcon: Icon(Icons.school_outlined),
          ),
          items: const [
            DropdownMenuItem(
              value: UserRole.student,
              child: Text('Siswa'),
            ),
            DropdownMenuItem(
              value: UserRole.teacher,
              child: Text('Guru'),
            ),
          ],
          onChanged: state.isLoading
              ? null
              : (UserRole? value) {
                  if (value != null) notifier.updateRole(value);
                },
        ),
      ],
    );
  }
}
