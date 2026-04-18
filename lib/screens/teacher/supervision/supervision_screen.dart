// ══════════════════════════════════════════════════════════════
// FILE   : supervision_screen.dart
// Route  : /teacher/supervision
// Fungsi : Halaman Pengawas — daftar ujian yang diawasi + tersedia
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import '../../../widgets/app_sidebar.dart';
import '../../../providers/auth_provider.dart';
import 'supervision_notifier.dart';
import 'sections/supervised_exam_card.dart';
import 'sections/available_exam_card.dart';
import 'sections/bottom_nav_section.dart';

class SupervisionScreen extends ConsumerStatefulWidget {
  const SupervisionScreen({super.key});

  @override
  ConsumerState<SupervisionScreen> createState() => _SupervisionScreenState();
}

class _SupervisionScreenState extends ConsumerState<SupervisionScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(supervisionProvider);
    final notifier = ref.read(supervisionProvider.notifier);

    final appBar = AppBar(
      title: const Text('Pengawas Ujian'),
      backgroundColor: AppTheme.primaryBlue,
      foregroundColor: AppTheme.pureWhite,
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh),
          tooltip: 'Refresh',
          onPressed: notifier.refresh,
        ),
      ],
      bottom: TabBar(
        controller: _tabController,
        labelColor: AppTheme.pureWhite,
        unselectedLabelColor: AppTheme.pureWhite.withValues(alpha: 0.6),
        indicatorColor: AppTheme.pureWhite,
        tabs: [
          Tab(
            icon: Icon(
              Icons.visibility_outlined,
              size: 18,
              color: _tabController.index == 0
                  ? AppTheme.pureWhite
                  : AppTheme.pureWhite.withValues(alpha: 0.6),
            ),
            text: 'Diawasi (${state.supervisedExams.length})',
          ),
          Tab(
            icon: Icon(
              Icons.search,
              size: 18,
              color: _tabController.index == 1
                  ? AppTheme.pureWhite
                  : AppTheme.pureWhite.withValues(alpha: 0.6),
            ),
            text: 'Tersedia (${state.availableExams.length})',
          ),
        ],
      ),
    );

    final body = _SupervisionBody(
      state: state,
      notifier: notifier,
      tabController: _tabController,
    );

    final mobile = Scaffold(
      appBar: appBar,
      body: body,
      bottomNavigationBar: const SupervisionBottomNav(),
    );

    final web = Scaffold(
      appBar: appBar,
      body: Row(
        children: [
          const AppSidebar(role: UserRole.teacher),
          Expanded(child: body),
        ],
      ),
    );

    return ResponsiveLayoutWrapper(mobileChild: mobile, webChild: web);
  }
}

// ─── Body ─────────────────────────────────────────────────────

class _SupervisionBody extends StatelessWidget {
  final SupervisionState state;
  final SupervisionNotifier notifier;
  final TabController tabController;

  const _SupervisionBody({
    required this.state,
    required this.notifier,
    required this.tabController,
  });

  @override
  Widget build(BuildContext context) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.errorMessage != null) {
      return _buildError(context);
    }

    return TabBarView(
      controller: tabController,
      children: [
        _buildSupervisedTab(context),
        _buildAvailableTab(context),
      ],
    );
  }

  Widget _buildSupervisedTab(BuildContext context) {
    if (state.supervisedExams.isEmpty) {
      return _buildEmpty(
        context,
        icon: Icons.visibility_off_outlined,
        title: 'Belum ada ujian yang diawasi',
        subtitle: 'Daftarkan diri sebagai pengawas\ndi tab "Tersedia".',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      itemCount: state.supervisedExams.length,
      itemBuilder: (_, i) => Padding(
        padding: const EdgeInsets.only(bottom: AppTheme.spacingMd),
        child: SupervisedExamCard(
          exam: state.supervisedExams[i],
          actionLoading: state.isActionLoading,
          onUnregister: () => _confirmUnregister(
            context,
            state.supervisedExams[i],
          ),
        ),
      ),
    );
  }

  Widget _buildAvailableTab(BuildContext context) {
    if (state.availableExams.isEmpty) {
      return _buildEmpty(
        context,
        icon: Icons.assignment_outlined,
        title: 'Tidak ada ujian tersedia',
        subtitle: 'Ujian UAS/UTS aktif atau terjadwal\nyang belum kamu awasi akan muncul di sini.',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      itemCount: state.availableExams.length,
      itemBuilder: (_, i) => Padding(
        padding: const EdgeInsets.only(bottom: AppTheme.spacingMd),
        child: AvailableExamCard(
          exam: state.availableExams[i],
          actionLoading: state.isActionLoading,
          onRegister: () => notifier.register(
            state.availableExams[i]['id'] as String,
          ),
        ),
      ),
    );
  }

  Widget _buildEmpty(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon,
              size: 64,
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.3)),
          const SizedBox(height: 16),
          Text(title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  )),
          const SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildError(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline,
              size: 64, color: Theme.of(context).colorScheme.error),
          const SizedBox(height: 16),
          Text('Terjadi Kesalahan',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Theme.of(context).colorScheme.error,
                  )),
          const SizedBox(height: 8),
          Text(state.errorMessage!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: notifier.refresh,
            icon: const Icon(Icons.refresh),
            label: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmUnregister(
    BuildContext context,
    Map<String, dynamic> exam,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Batalkan Pengawas?'),
        content: Text(
          'Kamu akan membatalkan pendaftaran sebagai pengawas untuk:\n\n'
          '"${exam['title']}"',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Tidak'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style:
                ElevatedButton.styleFrom(backgroundColor: AppTheme.materialRed),
            child: const Text('Ya, Batalkan',
                style: TextStyle(color: AppTheme.pureWhite)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      notifier.unregister(exam['id'] as String);
    }
  }
}
