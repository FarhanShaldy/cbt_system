// ══════════════════════════════════════════════════════════════
// FILE   : quick_actions_section.dart
// SECTION: Quick Actions
// Fungsi : Menampilkan 2 tombol aksi cepat (Buat Ujian, Monitoring)
// State  : (tidak ada — hanya navigasi)
// Methods: _buildQuickActionCard()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';

class QuickActionsSection extends ConsumerWidget {
  const QuickActionsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSmallScreen = MediaQuery.of(context).size.width < 400;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Aksi Cepat',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w600,
            fontSize: isSmallScreen ? 16 : 18,
          ),
        ),
        SizedBox(height: isSmallScreen ? 8.0 : AppTheme.spacingMd),
        Row(
          children: [
            Expanded(
              child: _buildQuickActionCard(
                context,
                'Buat Ujian',
                Icons.add_circle,
                AppTheme.primaryBlue,
                () => context.push('/teacher/exams/create'),
                isSmallScreen,
              ),
            ),
            SizedBox(width: isSmallScreen ? 8.0 : AppTheme.spacingMd),
            Expanded(
              child: _buildQuickActionCard(
                context,
                'Monitoring',
                Icons.monitor_heart,
                AppTheme.accentYellowOrange,
                () => context.go('/teacher/exams'),
                isSmallScreen,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickActionCard(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
    bool isSmallScreen,
  ) {
    return Card(
      elevation: AppTheme.elevationSm,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        child: Padding(
          padding: EdgeInsets.all(isSmallScreen ? AppTheme.spacingMd : AppTheme.spacingLg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: isSmallScreen ? 36 : 40, color: color),
              SizedBox(height: isSmallScreen ? AppTheme.spacingSm : AppTheme.spacingMd),
              Text(
                title,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w600,
                  fontSize: isSmallScreen ? 12 : 14,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
