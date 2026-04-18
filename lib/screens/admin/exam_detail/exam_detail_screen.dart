// ══════════════════════════════════════════════════════════════
// FILE   : exam_detail_screen.dart
// Fungsi : Entry point halaman Detail Ujian (Admin)
//          Hanya berisi Scaffold, AppBar, dan susunan section
// Provider: adminExamDetailProvider(examId)
// Note   : ConsumerWidget — tidak ada form atau local mutable state
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import 'exam_detail_notifier.dart';
import 'sections/bottom_nav_section.dart';
import 'sections/exam_info_section.dart';
import 'sections/stats_section.dart';
import 'sections/questions_section.dart';
import 'sections/sessions_section.dart';
import 'sections/supervisors_section.dart';

class AdminExamDetailScreen extends ConsumerWidget {
  final String examId;
  const AdminExamDetailScreen({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(adminExamDetailProvider(examId));

    final appBar = AppBar(
      title: const Text('Detail Ujian'),
      backgroundColor: AppTheme.primaryBlue,
      foregroundColor: AppTheme.pureWhite,
      actions: [
        if (state.exam?['status'] == 'Active')
          IconButton(
            onPressed: () => context.go('/admin/exams/$examId/monitor'),
            icon: const Icon(Icons.monitor),
            tooltip: 'Pantau Live',
          ),
        IconButton(
          onPressed: () => context.go('/admin/exams/$examId/edit'),
          icon: const Icon(Icons.edit),
          tooltip: 'Edit Ujian',
        ),
        PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'delete') _handleDelete(context, ref);
          },
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'delete',
              child: Row(
                children: [
                  Icon(Icons.delete, color: AppTheme.materialRed),
                  SizedBox(width: 8),
                  Text('Hapus Ujian'),
                ],
              ),
            ),
          ],
        ),
      ],
    );

    final mobileLayout = Scaffold(
      appBar: appBar,
      body: _buildBody(context, ref, state),
      bottomNavigationBar: const BottomNavSection(),
    );

    final webLayout = Scaffold(
      appBar: appBar,
      body: _buildBody(context, ref, state),
    );

    return ResponsiveLayoutWrapper(
      mobileChild: mobileLayout,
      webChild: webLayout,
    );
  }

  Widget _buildBody(
      BuildContext context, WidgetRef ref, AdminExamDetailState state) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.errorMessage != null) {
      return _buildErrorState(context, ref, state.errorMessage!);
    }

    if (state.exam == null) {
      return const Center(child: Text('Data ujian tidak ditemukan'));
    }

    return RefreshIndicator(
      onRefresh: () =>
          ref.read(adminExamDetailProvider(examId).notifier).refresh(),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExamInfoSection(examId: examId),
            const SizedBox(height: AppTheme.spacingLg),
            StatsSection(examId: examId),
            const SizedBox(height: AppTheme.spacingLg),
            QuestionsSection(examId: examId),
            const SizedBox(height: AppTheme.spacingLg),
            SessionsSection(examId: examId),
            const SizedBox(height: AppTheme.spacingLg),
            SupervisorsSection(examId: examId),
            const SizedBox(height: AppTheme.spacingLg),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(
      BuildContext context, WidgetRef ref, String message) {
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
            onPressed: () =>
                ref.read(adminExamDetailProvider(examId).notifier).refresh(),
            child: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }

  // Konfirmasi hapus → panggil notifier → navigasi ke /admin/exams
  Future<void> _handleDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Ujian'),
        content: const Text(
          'Apakah Anda yakin ingin menghapus ujian ini? Tindakan ini tidak dapat dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.materialRed,
              foregroundColor: AppTheme.pureWhite,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      final success =
          await ref.read(adminExamDetailProvider(examId).notifier).deleteExam();
      if (success && context.mounted) {
        context.go('/admin/exams');
      }
    }
  }
}
