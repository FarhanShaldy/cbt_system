// ══════════════════════════════════════════════════════════════
// FILE   : profile_actions_section.dart
// SECTION: Aksi Profil
// Fungsi : Card aksi (edit profil, ubah password, notifikasi)
//          dan tombol logout (hanya mobile)
// State  : authProviderProvider, notificationProvider
// Methods: _showEditProfileDialog(), _showLogoutConfirmation()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/notification_provider.dart';
import '../../../theme/app_theme.dart';
import 'profile_header_section.dart' show getRoleDisplayName;

class ProfileActionsSection extends ConsumerWidget {
  final bool showLogout;

  const ProfileActionsSection({super.key, required this.showLogout});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProviderProvider);

    return Column(
      children: [
        // Aksi card
        Card(
          elevation: AppTheme.elevationSm,
          color: Theme.of(context).colorScheme.surfaceContainer,
          child: Padding(
            padding: const EdgeInsets.all(AppTheme.spacingLg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Aksi',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: AppTheme.spacingLg),
                ListTile(
                  leading: Icon(Icons.edit,
                      color: Theme.of(context).colorScheme.primary),
                  title: const Text('Edit Profil'),
                  trailing: const Icon(Icons.arrow_forward_ios),
                  onTap: () => _showEditProfileDialog(context, ref, auth),
                ),
                const Divider(),
                ListTile(
                  leading: Icon(Icons.lock,
                      color: Theme.of(context).colorScheme.primary),
                  title: const Text('Ubah Password'),
                  trailing: const Icon(Icons.arrow_forward_ios),
                  onTap: () {
                    ref.read(notificationProvider.notifier).showInfo(
                          'Fitur ubah password akan segera tersedia',
                        );
                  },
                ),
                const Divider(),
                ListTile(
                  leading: Icon(Icons.notifications,
                      color: Theme.of(context).colorScheme.primary),
                  title: const Text('Notifikasi'),
                  trailing: const Icon(Icons.arrow_forward_ios),
                  onTap: () {
                    ref.read(notificationProvider.notifier).showInfo(
                          'Fitur notifikasi akan segera tersedia',
                        );
                  },
                ),
              ],
            ),
          ),
        ),

        // Logout button (hanya mobile)
        if (showLogout) ...[
          const SizedBox(height: AppTheme.spacingXl),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () async {
                final confirmed = await _showLogoutConfirmation(context);
                if (confirmed) {
                  await ref.read(authProviderProvider).signOut();
                }
              },
              icon: const Icon(Icons.logout),
              label: const Text('Keluar'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.materialRed,
                foregroundColor: AppTheme.pureWhite,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _showEditProfileDialog(
      BuildContext context, WidgetRef ref, dynamic auth) async {
    final nameController =
        TextEditingController(text: auth.displayName);
    final formKey = GlobalKey<FormState>();
    bool isSaving = false;

    await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text('Edit Profil'),
            content: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Nama Lengkap',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.person),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Nama lengkap tidak boleh kosong';
                      }
                      if (value.trim().length < 3) {
                        return 'Nama lengkap minimal 3 karakter';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppTheme.spacingMd),
                  TextFormField(
                    initialValue: auth.email,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.email),
                      filled: true,
                      fillColor: AppTheme.grey500,
                    ),
                    enabled: false,
                  ),
                  const SizedBox(height: AppTheme.spacingMd),
                  TextFormField(
                    initialValue: getRoleDisplayName(auth.role),
                    decoration: const InputDecoration(
                      labelText: 'Role',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.school),
                      filled: true,
                      fillColor: AppTheme.grey500,
                    ),
                    enabled: false,
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed:
                    isSaving ? null : () => Navigator.pop(context, false),
                child: const Text('Batal'),
              ),
              ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          if (formKey.currentState!.validate()) {
                            setState(() => isSaving = true);
                            try {
                              final userId = auth.user?.id;
                              if (userId != null) {
                                final newName = nameController.text.trim();
                                await Supabase.instance.client
                                    .from('users')
                                    .update({'full_name': newName})
                                    .eq('id', userId)
                                    .select();
                                await Supabase.instance.client.auth
                                    .updateUser(UserAttributes(
                                  data: {'full_name': newName},
                                ));
                                if (context.mounted) {
                                  ref
                                      .read(notificationProvider.notifier)
                                      .showSuccess('Profil berhasil diperbarui');
                                  Navigator.pop(context, true);
                                }
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ref
                                    .read(notificationProvider.notifier)
                                    .showError(
                                        'Gagal memperbarui profil: ${e.toString()}');
                                setState(() => isSaving = false);
                              }
                            }
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryBlue,
                    foregroundColor: AppTheme.pureWhite,
                  ),
                  child: isSaving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppTheme.pureWhite,
                          ),
                        )
                      : const Text('Simpan'),
                ),
            ],
          );
        },
      ),
    );
  }

  Future<bool> _showLogoutConfirmation(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar'),
        content:
            const Text('Apakah Anda yakin ingin keluar dari aplikasi?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.materialRed,
              foregroundColor: AppTheme.pureWhite,
            ),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    return result ?? false;
  }
}
