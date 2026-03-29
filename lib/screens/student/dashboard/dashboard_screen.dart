// ══════════════════════════════════════════════════════════════
// FILE   : dashboard_screen.dart
// Fungsi : Entry point halaman Dashboard Siswa
//          Hanya berisi Scaffold, AppBar, dan susunan section
// Provider: dashboardProvider
// Note   : ConsumerStatefulWidget karena RefreshIndicator butuh
//          Future<void> Function() yang akses ref
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import 'dashboard_notifier.dart';
import 'sections/welcome_section.dart';
import 'sections/quick_stats_section.dart';
import 'sections/bottom_nav_section.dart';
import 'sections/available_exams/available_exams_section.dart';
import 'sections/recent_results/recent_results_section.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(dashboardProvider);

    final body = RefreshIndicator(
      onRefresh: () => ref.read(dashboardProvider.notifier).loadDashboardData(),
      child: _buildBody(context, state),
    );

    final appBar = AppBar(
      title: const Text('Dashboard Siswa'),
      actions: [
        IconButton(
          icon: const Icon(Icons.notifications_outlined),
          onPressed: () {
            // TODO: Implement notifications
          },
          tooltip: 'Notifikasi',
        ),
      ],
    );

    final mobileLayout = Scaffold(
      appBar: appBar,
      body: body,
      bottomNavigationBar: const BottomNavSection(),
    );

    final webLayout = Scaffold(
      appBar: appBar,
      body: body,
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: ResponsiveLayoutWrapper(
        mobileChild: mobileLayout,
        webChild: webLayout,
      ),
    );
  }

  void _handleBack() {
    context.pop();
  }

  Widget _buildBody(BuildContext context, DashboardState state) {
    if (state.isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryBlue),
        ),
      );
    }

    if (state.errorMessage != null) {
      return _buildErrorState(context, state.errorMessage!);
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.spacingLg),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WelcomeSection(),
          SizedBox(height: AppTheme.spacingXl),
          QuickStatsSection(),
          SizedBox(height: AppTheme.spacingXl),
          AvailableExamsSection(),
          SizedBox(height: AppTheme.spacingXl),
          RecentResultsSection(),
        ],
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              'Terjadi Kesalahan',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: Theme.of(context).colorScheme.error,
                  ),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spacingLg),
            ElevatedButton.icon(
              onPressed: () =>
                  ref.read(dashboardProvider.notifier).loadDashboardData(),
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
