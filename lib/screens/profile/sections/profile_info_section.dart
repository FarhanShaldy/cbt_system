// ══════════════════════════════════════════════════════════════
// FILE   : profile_info_section.dart
// SECTION: Informasi Profil
// Fungsi : Card dengan daftar info: nama, email, peran, status
// State  : authProviderProvider
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/auth_provider.dart';
import '../../../theme/app_theme.dart';
import 'profile_header_section.dart' show getRoleDisplayName;

class ProfileInfoSection extends ConsumerWidget {
  const ProfileInfoSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProviderProvider);

    return Card(
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Informasi Profil',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: AppTheme.spacingLg),
            _InfoItem(
              label: 'Nama Lengkap',
              value: auth.displayName,
              icon: Icons.person,
            ),
            const Divider(),
            _InfoItem(
              label: 'Email',
              value: auth.email,
              icon: Icons.email,
            ),
            const Divider(),
            _InfoItem(
              label: 'Peran',
              value: getRoleDisplayName(auth.role),
              icon: Icons.school,
            ),
            const Divider(),
            _InfoItem(
              label: 'Status Akun',
              value: 'Aktif',
              icon: Icons.verified_user,
              textColor: AppTheme.materialGreen,
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoItem extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color? textColor;

  const _InfoItem({
    required this.label,
    required this.value,
    required this.icon,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTheme.spacingSm),
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: AppTheme.spacingMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    color: textColor ?? Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
