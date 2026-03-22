// ══════════════════════════════════════════════════════════════
// FILE   : exam_monitor_screen.dart
// Fungsi : Entry point halaman Monitoring Ujian
//          Hanya berisi Scaffold, AppBar, TabBar, dan susunan section
// Provider: examMonitorProvider(examId)
// Note   : ConsumerStatefulWidget karena butuh TabController
//          (SingleTickerProviderStateMixin)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import 'exam_monitor_notifier.dart';
import 'sections/exam_header_section.dart';
import 'sections/active_sessions_section.dart';
import 'sections/completed_sessions_section.dart';
import 'sections/all_sessions_section.dart';

class ExamMonitorScreen extends ConsumerStatefulWidget {
  final String examId;
  const ExamMonitorScreen({super.key, required this.examId});

  @override
  ConsumerState<ExamMonitorScreen> createState() => _ExamMonitorScreenState();
}

class _ExamMonitorScreenState extends ConsumerState<ExamMonitorScreen>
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
    final state = ref.watch(examMonitorProvider(widget.examId));

    if (state.isLoading && state.exam == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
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
          title: const Text('Monitoring Ujian'),
          leading: MediaQuery.sizeOf(context).width < 768
              ? IconButton(
                  onPressed: _handleBack,
                  icon: const Icon(Icons.arrow_back),
                  tooltip: 'Kembali',
                )
              : null,
          actions: [
            IconButton(
              onPressed: () => context.go('/teacher/exams/${widget.examId}'),
              icon: const Icon(Icons.info_outline),
              tooltip: 'Lihat Detail',
            ),
            if (MediaQuery.sizeOf(context).width < 768)
              IconButton(
                onPressed: () =>
                    ref.read(examMonitorProvider(widget.examId).notifier).loadExamData(),
                icon: const Icon(Icons.refresh),
                tooltip: 'Refresh',
              ),
          ],
          bottom: TabBar(
            controller: _tabController,
            labelColor: AppTheme.pureWhite,
            unselectedLabelColor: AppTheme.navyDarkGray.withValues(alpha: 0.6),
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
            ExamHeaderSection(examId: widget.examId),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  ActiveSessionsSection(examId: widget.examId),
                  CompletedSessionsSection(examId: widget.examId),
                  AllSessionsSection(examId: widget.examId),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return ResponsiveLayoutWrapper(
      mobileChild: layout,
      webChild: layout,
    );
  }

  // Kembali ke halaman daftar ujian
  // Dipanggil oleh: AppBar leading + PopScope
  void _handleBack() => context.go('/teacher/exams');

  // Tampilkan error state saat data awal gagal dimuat
  // Dipanggil oleh: build() saat errorMessage != null && exam == null
  Widget _buildErrorState(BuildContext context, String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 64, color: Theme.of(context).colorScheme.error),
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
            onPressed: () =>
                ref.read(examMonitorProvider(widget.examId).notifier).loadExamData(),
            child: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }
}
