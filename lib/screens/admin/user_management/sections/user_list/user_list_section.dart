// ══════════════════════════════════════════════════════════════
// FILE   : user_list_section.dart
// SECTION: User List
// Fungsi : Menampilkan daftar user yang sudah terfilter,
//          termasuk empty state dan aksi edit/hapus per user
// State  : UserManagementState via userManagementProvider
// Methods: deleteUser()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../../theme/app_theme.dart';
import '../../user_management_notifier.dart';
import 'add_user_dialog.dart';
import 'edit_user_dialog.dart';

class UserListSection extends ConsumerWidget {
  const UserListSection({super.key});

  // Dialog konfirmasi hapus — cukup pendek, tidak perlu file tersendiri
  Future<void> _confirmDelete(
      BuildContext context, WidgetRef ref, Map<String, dynamic> user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus User'),
        content: Text(
            'Apakah Anda yakin ingin menghapus user "${user['full_name']}"?'),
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
      await ref.read(userManagementProvider.notifier).deleteUser(user['id']);
    }
  }

  // Helper UI — warna per role (tidak perlu di Notifier karena murni tampilan)
  Color _getRoleColor(String role) {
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

  IconData _getRoleIcon(String role) {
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
    if (dateString == null) return 'Unknown';
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year}';
    } catch (_) {
      return 'Invalid date';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(userManagementProvider);

    if (state.filteredUsers.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.people_outline,
              size: 64,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              state.isEmpty
                  ? 'Tidak ada data user'
                  : 'Tidak ada user yang cocok dengan filter',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            if (state.isEmpty)
              TextButton(
                onPressed: () =>
                    ref.read(userManagementProvider.notifier).loadUsers(),
                child: const Text('Refresh Data'),
              ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      itemCount: state.filteredUsers.length,
      itemBuilder: (context, index) {
        final user = state.filteredUsers[index];
        final role = user['role']?.toString() ?? 'Unknown';
        final roleColor = _getRoleColor(role);

        return Padding(
          padding: const EdgeInsets.only(bottom: AppTheme.spacingMd),
          child: InkWell(
            onTap: () => context.go('/admin/user-detail/${user['id']}'),
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            child: Card(
              elevation: AppTheme.elevationSm,
              color: Theme.of(context).colorScheme.surfaceContainer,
              child: Padding(
                padding: const EdgeInsets.all(AppTheme.spacingMd),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: roleColor,
                          child: Icon(_getRoleIcon(role),
                              color: AppTheme.pureWhite, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user['full_name']?.toString() ?? 'Unknown',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              Text(
                                user['email']?.toString() ?? 'No email',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                              ),
                            ],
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
                            role,
                            style: TextStyle(
                              color: roleColor,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.arrow_forward_ios,
                            size: 16, color: AppTheme.navyDarkGray),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (user['phone']?.toString().isNotEmpty == true)
                      Row(
                        children: [
                          Icon(Icons.phone,
                              size: 16,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant),
                          const SizedBox(width: 4),
                          Text(user['phone'].toString(),
                              style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.calendar_today,
                            size: 16,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant),
                        const SizedBox(width: 4),
                        Text(
                          'Dibuat: ${_formatDate(user['created_at'])}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton.icon(
                          onPressed: () => showDialog(
                            context: context,
                            builder: (_) => EditUserDialog(user: user),
                          ),
                          icon: const Icon(Icons.edit, size: 16),
                          label: const Text('Edit'),
                          style: TextButton.styleFrom(
                              foregroundColor: AppTheme.primaryBlue),
                        ),
                        const SizedBox(width: 8),
                        TextButton.icon(
                          onPressed: () =>
                              _confirmDelete(context, ref, user),
                          icon: const Icon(Icons.delete, size: 16),
                          label: const Text('Hapus'),
                          style: TextButton.styleFrom(
                              foregroundColor: AppTheme.materialRed),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}