// ══════════════════════════════════════════════════════════════
// FILE   : user_info_section.dart
// SECTION: User Info
// Fungsi : Menampilkan informasi utama user (avatar, nama, email,
//          role, telepon, tanggal) beserta tombol Edit dan Hapus
// State  : UserDetailState via userDetailProvider
// Methods: updateUser(), deleteUser()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../../theme/app_theme.dart';
import '../../user_detail_notifier.dart';
import 'edit_user_dialog.dart';

class UserInfoSection extends ConsumerWidget {
  final String userId;

  const UserInfoSection({super.key, required this.userId});

  Color _getRoleColor(String? role) {
    switch (role) {
      case 'Admin':
        return AppTheme.accentYellowOrange;
      case 'Teacher':
        return AppTheme.materialGreen;
      case 'Student':
        return AppTheme.primaryBlue;
      default:
        return AppTheme.navyDarkGray;
    }
  }

  IconData _getRoleIcon(String? role) {
    switch (role) {
      case 'Admin':
        return Icons.admin_panel_settings;
      case 'Teacher':
        return Icons.school;
      case 'Student':
        return Icons.person;
      default:
        return Icons.person_outline;
    }
  }

  String _formatDate(String? dateString) {
    if (dateString == null ||
        dateString.isEmpty ||
        dateString.toLowerCase() == 'null') {
      return 'NULL';
    }
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year} '
          '${date.hour.toString().padLeft(2, '0')}:'
          '${date.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return 'Invalid Date';
    }
  }

  Widget _buildInfoRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const Text(': '),
          Expanded(
            child: Text(
              value.isEmpty || value.toLowerCase() == 'null' ? 'NULL' : value,
              style: TextStyle(
                color: value.isEmpty || value.toLowerCase() == 'null'
                    ? Theme.of(context).colorScheme.onSurfaceVariant
                    : Theme.of(context).colorScheme.onSurface,
                fontStyle: value.isEmpty || value.toLowerCase() == 'null'
                    ? FontStyle.italic
                    : FontStyle.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(
      BuildContext context, WidgetRef ref, Map<String, dynamic> userData,
      Map<String, dynamic>? studentData) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus User'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                'Apakah Anda yakin ingin menghapus user "${userData['full_name'] ?? 'NULL'}"?'),
            if (studentData != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '⚠️ Peringatan: ${userData['role'] == 'Teacher' ? 'Data kelas yang diampu' : 'Profil siswa'} juga akan dihapus.',
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontWeight: FontWeight.bold),
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success =
          await ref.read(userDetailProvider(userId).notifier).deleteUser();
      if (success && context.mounted) {
        Future.delayed(const Duration(milliseconds: 500), () {
          if (context.mounted) context.go('/admin/users');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(userDetailProvider(userId));

    if (state.userData == null) {
      return Card(
        elevation: AppTheme.elevationSm,
        color: Theme.of(context).colorScheme.surfaceContainer,
        child: const Padding(
          padding: EdgeInsets.all(AppTheme.spacingMd),
          child: Text('Data user tidak ditemukan'),
        ),
      );
    }

    final userData = state.userData!;
    final role = userData['role']?.toString();
    final roleColor = _getRoleColor(role);

    return Card(
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Informasi User',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                ),
                ElevatedButton.icon(
                  onPressed: () => showDialog(
                    context: context,
                    builder: (_) => EditUserDialog(
                      userId: userId,
                      userData: userData,
                    ),
                  ),
                  icon: const Icon(Icons.edit),
                  label: const Text('Edit User'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryBlue,
                    foregroundColor: AppTheme.pureWhite,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: roleColor,
                  radius: 30,
                  child: Icon(_getRoleIcon(role),
                      color: AppTheme.pureWhite, size: 30),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        userData['full_name'] ?? 'NULL',
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        userData['email'] ?? 'NULL',
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: roleColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          role ?? 'NULL',
                          style: TextStyle(
                            color: roleColor,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildInfoRow(
                context, 'User ID', userData['id']?.toString() ?? 'NULL'),
            _buildInfoRow(
                context, 'Email', userData['email']?.toString() ?? 'NULL'),
            _buildInfoRow(context, 'Nama Lengkap',
                userData['full_name']?.toString() ?? 'NULL'),
            _buildInfoRow(
                context, 'Role', userData['role']?.toString() ?? 'NULL'),
            _buildInfoRow(context, 'No. Telepon',
                userData['phone']?.toString() ?? 'NULL'),
            _buildInfoRow(context, 'Dibuat',
                _formatDate(userData['created_at']?.toString())),
            _buildInfoRow(context, 'Diperbarui',
                _formatDate(userData['updated_at']?.toString())),
            const SizedBox(height: AppTheme.spacingMd),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () =>
                    _confirmDelete(context, ref, userData, state.studentData),
                icon: const Icon(Icons.delete),
                label: const Text('Hapus User'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.error,
                  foregroundColor: Theme.of(context).colorScheme.onError,
                  minimumSize: const Size(double.infinity, 48),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
