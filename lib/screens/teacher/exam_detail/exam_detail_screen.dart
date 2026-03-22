// ══════════════════════════════════════════════════════════════
// FILE   : exam_detail_screen.dart
// Fungsi : Entry point halaman Detail Ujian
//          Hanya berisi Scaffold, AppBar, dan susunan section
// Provider: examDetailProvider(examId)
// Note   : ConsumerWidget — tidak ada form atau local mutable state
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import 'exam_detail_notifier.dart';
import 'sections/exam_info_section.dart';
import 'sections/questions_section.dart';
import 'sections/sessions_section.dart';

class TeacherExamDetailScreen extends ConsumerWidget {
  final String examId;
  const TeacherExamDetailScreen({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examDetailProvider(examId));

    final layout = Scaffold(
      appBar: AppBar(
        title: const Text('Detail Ujian'),
        leading: MediaQuery.of(context).size.width < 768
            ? IconButton(
                onPressed: () => _handleBack(context),
                icon: const Icon(Icons.arrow_back),
                tooltip: 'Kembali',
              )
            : null,
        actions: [
          IconButton(
            onPressed: () => context.push('/teacher/exams/$examId/edit'),
            icon: const Icon(Icons.edit),
            tooltip: 'Edit Ujian',
          ),
          IconButton(
            onPressed: () => context.go('/teacher/exams/$examId/monitor'),
            icon: const Icon(Icons.visibility),
            tooltip: 'Monitor Ujian',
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
      ),
      body: _buildBody(context, ref, state),
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack(context);
      },
      child: ResponsiveLayoutWrapper(
        mobileChild: layout,
        webChild: layout,
      ),
    );
  }

  Widget _buildBody(BuildContext context, WidgetRef ref, ExamDetailState state) {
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
      onRefresh: () => ref.read(examDetailProvider(examId).notifier).refresh(),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.spacingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExamInfoSection(examId: examId),
            const SizedBox(height: AppTheme.spacingLg),
            QuestionsSection(examId: examId),
            const SizedBox(height: AppTheme.spacingLg),
            SessionsSection(examId: examId),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, WidgetRef ref, String message) {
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
            onPressed: () => ref.read(examDetailProvider(examId).notifier).refresh(),
            child: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }

  // Kembali ke halaman sebelumnya di stack
  // Screen read-only — tidak ada unsaved data, tidak perlu konfirmasi
  void _handleBack(BuildContext context) {
    context.pop();
  }

  // Tampilkan dialog konfirmasi hapus, lalu panggil notifier.deleteExam()
  // Navigasi ke /teacher/exams ditangani di sini (bukan di notifier)
  // karena context.go() harus dipanggil dari widget, bukan notifier
  Future<void> _handleDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Ujian'),
        content: const Text(
          'Apakah Anda yakin ingin menghapus ujian ini? Tindakan ini tidak dapat dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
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
      final success = await ref.read(examDetailProvider(examId).notifier).deleteExam();
      if (success && context.mounted) {
        context.go('/teacher/exams');
      }
    }
  }
}
