// ══════════════════════════════════════════════════════════════
// FILE   : dashboard_screen.dart
// Fungsi : Entry point halaman Admin Dashboard
//          Hanya berisi Scaffold, conditional body, dan susunan section
// Provider: adminDashboardProvider
// Note   : ConsumerWidget (bukan ConsumerStatefulWidget) karena
//          tidak ada form, GlobalKey, atau local mutable state
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'dashboard_notifier.dart';
import 'sections/welcome_section.dart';
import 'sections/statistics_section.dart';
import 'sections/management_section.dart';
import 'sections/recent_activities_section.dart';
import 'sections/bottom_nav_section.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/responsive_layout_wrapper.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(adminDashboardProvider);

    final body = RefreshIndicator(
      onRefresh: () => ref.read(adminDashboardProvider.notifier).refresh(),
      child: _buildBody(context, ref, state),
    );

    final mobileLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Admin'),
      ),
      body: body,
      bottomNavigationBar: const BottomNavSection(),
    );

    final webLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Admin'),
      ),
      body: body,
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack(context);
      },
      child: ResponsiveLayoutWrapper(
        mobileChild: mobileLayout,
        webChild: webLayout,
      ),
    );
  }

  // Kembali ke halaman sebelumnya — tidak perlu dialog konfirmasi
  // karena dashboard adalah screen read-only (tidak ada unsaved data)
  // Dipanggil oleh: PopScope → onPopInvokedWithResult
  void _handleBack(BuildContext context) {
    context.pop();
  }

  Widget _buildBody(BuildContext context, WidgetRef ref, AdminDashboardState state) {
    final isSmallScreen = MediaQuery.of(context).size.width < 400;

    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.errorMessage != null) {
      return _buildErrorState(context, ref, state.errorMessage!);
    }

    if (state.statistics == null) {
      return _buildEmptyState(context);
    }

    return SingleChildScrollView(
      padding: EdgeInsets.all(isSmallScreen ? 12.0 : AppTheme.spacingLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const WelcomeSection(),
          SizedBox(height: isSmallScreen ? 12.0 : AppTheme.spacingLg),
          const StatisticsSection(),
          SizedBox(height: isSmallScreen ? 12.0 : AppTheme.spacingLg),
          const ManagementSection(),
          SizedBox(height: isSmallScreen ? 16.0 : AppTheme.spacingXl),
          const RecentActivitiesSection(),
        ],
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, WidgetRef ref, String errorMessage) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              'Terjadi Kesalahan',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              errorMessage,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spacingLg),
            ElevatedButton.icon(
              onPressed: () => ref.read(adminDashboardProvider.notifier).refresh(),
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.dashboard_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              'Belum Ada Data',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              'Data sistem akan muncul di sini',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
