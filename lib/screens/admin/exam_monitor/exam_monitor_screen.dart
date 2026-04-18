// ══════════════════════════════════════════════════════════════
// FILE   : exam_monitor_screen.dart  (admin)
// Fungsi : Halaman monitoring ujian live untuk Admin
//          TabBar 3 tab: Aktif / Selesai / Semua
// Provider: adminExamMonitorProvider(examId)
// Reuse  : ActiveSessionCard + CompletedSessionCard dari teacher
//          (onTerminate callback diteruskan ke admin notifier)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import '../../teacher/exam_monitor/sections/empty_state_widget.dart';
import '../../teacher/exam_monitor/sections/session_cards/active_session_card.dart';
import '../../teacher/exam_monitor/sections/session_cards/completed_session_card.dart';
import 'exam_monitor_notifier.dart';

class AdminExamMonitorScreen extends ConsumerStatefulWidget {
  final String examId;
  const AdminExamMonitorScreen({super.key, required this.examId});

  @override
  ConsumerState<AdminExamMonitorScreen> createState() =>
      _AdminExamMonitorScreenState();
}

class _AdminExamMonitorScreenState
    extends ConsumerState<AdminExamMonitorScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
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
    final state = ref.watch(adminExamMonitorProvider(widget.examId));

    if (state.isLoading && state.exam == null) {
      return const Scaffold(
          body: Center(child: CircularProgressIndicator()));
    }

    if (state.errorMessage != null && state.exam == null) {
      return Scaffold(body: _buildErrorState(context, state.errorMessage!));
    }

    final layout = PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Monitor Ujian'),
          backgroundColor: AppTheme.primaryBlue,
          foregroundColor: AppTheme.pureWhite,
          leading: MediaQuery.sizeOf(context).width < 768
              ? IconButton(
                  onPressed: _handleBack,
                  icon: const Icon(Icons.arrow_back),
                  tooltip: 'Kembali',
                )
              : null,
          actions: [
            IconButton(
              onPressed: () =>
                  context.go('/admin/exams/${widget.examId}'),
              icon: const Icon(Icons.info_outline),
              tooltip: 'Lihat Detail',
            ),
            if (MediaQuery.sizeOf(context).width < 768)
              IconButton(
                onPressed: () => ref
                    .read(adminExamMonitorProvider(widget.examId).notifier)
                    .loadExamData(),
                icon: const Icon(Icons.refresh),
                tooltip: 'Refresh',
              ),
          ],
          bottom: TabBar(
            controller: _tabController,
            labelColor: AppTheme.pureWhite,
            unselectedLabelColor:
                AppTheme.navyDarkGray.withValues(alpha: 0.6),
            tabs: [
              Tab(
                icon: Icon(
                  Icons.live_help,
                  size: 20,
                  color: _tabController.index == 0
                      ? AppTheme.pureWhite
                      : AppTheme.navyDarkGray.withValues(alpha: 0.6),
                ),
                text: 'Aktif',
              ),
              Tab(
                icon: Icon(
                  Icons.check_circle,
                  size: 20,
                  color: _tabController.index == 1
                      ? AppTheme.pureWhite
                      : AppTheme.navyDarkGray.withValues(alpha: 0.6),
                ),
                text: 'Selesai',
              ),
              Tab(
                icon: Icon(
                  Icons.list,
                  size: 20,
                  color: _tabController.index == 2
                      ? AppTheme.pureWhite
                      : AppTheme.navyDarkGray.withValues(alpha: 0.6),
                ),
                text: 'Semua',
              ),
            ],
          ),
        ),
        body: Column(
          children: [
            _buildExamHeader(context, state),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildActiveTab(context, state),
                  _buildCompletedTab(context, state),
                  _buildAllTab(context, state),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return ResponsiveLayoutWrapper(mobileChild: layout, webChild: layout);
  }

  // ─── Exam Header ──────────────────────────────────────────────

  Widget _buildExamHeader(
      BuildContext context, AdminExamMonitorState state) {
    if (state.exam == null) return const SizedBox.shrink();
    final exam = state.exam!;

    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingLg),
      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.05),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exam['title'] ?? 'Tanpa Judul',
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${exam['subjects']?['name'] ?? 'N/A'} — ${exam['classes']?['name'] ?? 'N/A'}',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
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
                    horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: exam['status'] == 'Active'
                      ? AppTheme.materialGreen
                      : AppTheme.grey500,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  exam['status'] ?? '',
                  style: const TextStyle(
                    color: AppTheme.pureWhite,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingMd),
          Row(
            children: [
              _buildStatCard(context, 'Total', '${state.allSessions.length}',
                  Icons.people_outline),
              const SizedBox(width: AppTheme.spacingMd),
              _buildStatCard(
                  context,
                  'Aktif',
                  '${state.activeSessions.length}',
                  Icons.live_help,
                  AppTheme.materialOrange),
              const SizedBox(width: AppTheme.spacingMd),
              _buildStatCard(
                  context,
                  'Selesai',
                  '${state.completedSessions.length}',
                  Icons.check_circle,
                  AppTheme.materialGreen),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
      BuildContext context, String label, String value, IconData icon,
      [Color? color]) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(
            color: (color ?? Theme.of(context).colorScheme.primary)
                .withValues(alpha: 0.2),
          ),
        ),
        child: Column(
          children: [
            Icon(icon,
                color: color ?? Theme.of(context).colorScheme.primary,
                size: 24),
            const SizedBox(height: 4),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: color ?? Theme.of(context).colorScheme.primary,
                  ),
            ),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color:
                        Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // ─── Tab Aktif ────────────────────────────────────────────────

  Widget _buildActiveTab(
      BuildContext context, AdminExamMonitorState state) {
    if (state.activeSessions.isEmpty) {
      return const EmptyStateWidget(
          message: 'Tidak ada siswa yang sedang mengerjakan ujian');
    }
    final notifier =
        ref.read(adminExamMonitorProvider(widget.examId).notifier);
    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      itemCount: state.activeSessions.length,
      itemBuilder: (_, index) => ActiveSessionCard(
        examId: widget.examId,
        session: state.activeSessions[index],
        onTerminate: notifier.terminateStudentSession,
        onEnd: notifier.endStudentSession,
      ),
    );
  }

  // ─── Tab Selesai ──────────────────────────────────────────────

  Widget _buildCompletedTab(
      BuildContext context, AdminExamMonitorState state) {
    if (state.completedSessions.isEmpty) {
      return const EmptyStateWidget(
          message: 'Belum ada siswa yang selesai mengerjakan');
    }
    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      itemCount: state.completedSessions.length,
      itemBuilder: (_, index) => CompletedSessionCard(
        examId: widget.examId,
        session: state.completedSessions[index],
      ),
    );
  }

  // ─── Tab Semua ────────────────────────────────────────────────

  Widget _buildAllTab(BuildContext context, AdminExamMonitorState state) {
    if (state.allSessions.isEmpty) {
      return const EmptyStateWidget(message: 'Belum ada sesi ujian');
    }
    final activeIds =
        state.activeSessions.map((s) => s['id']).toSet();
    final notifier =
        ref.read(adminExamMonitorProvider(widget.examId).notifier);
    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      itemCount: state.allSessions.length,
      itemBuilder: (_, index) {
        final session = state.allSessions[index];
        if (activeIds.contains(session['id'])) {
          return ActiveSessionCard(
            examId: widget.examId,
            session: session,
            onTerminate: notifier.terminateStudentSession,
            onEnd: notifier.endStudentSession,
          );
        }
        return CompletedSessionCard(
            examId: widget.examId, session: session);
      },
    );
  }

  // ─── Error State ──────────────────────────────────────────────

  Widget _buildErrorState(BuildContext context, String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline,
              size: 64, color: Theme.of(context).colorScheme.error),
          const SizedBox(height: 16),
          Text(
            'Terjadi Kesalahan',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
          ),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => ref
                .read(adminExamMonitorProvider(widget.examId).notifier)
                .loadExamData(),
            child: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }

  void _handleBack() => context.go('/admin/exams/${widget.examId}');
}
