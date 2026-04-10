// ══════════════════════════════════════════════════════════════
// FILE   : student_result_detail_screen.dart
// Fungsi : Entry point halaman Detail Hasil Ujian Siswa.
//          Hanya berisi Scaffold, AppBar, PopScope, dan susunan section.
// Provider: studentResultDetailProvider (family, resultId dari route param)
// Note   : ConsumerStatefulWidget untuk konsistensi blueprint.
//          _handleBack() membaca state.result untuk navigasi kembali ke subject.
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import 'student_result_detail_notifier.dart';
import 'sections/score_overview_section.dart';
import 'sections/exam_details_section.dart';
import 'sections/performance_analysis_section.dart';
import 'sections/answer_review_section.dart';

class StudentResultDetailScreen extends ConsumerStatefulWidget {
  final String resultId;
  const StudentResultDetailScreen({super.key, required this.resultId});

  @override
  ConsumerState<StudentResultDetailScreen> createState() =>
      _StudentResultDetailScreenState();
}

class _StudentResultDetailScreenState
    extends ConsumerState<StudentResultDetailScreen> {
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(studentResultDetailProvider(widget.resultId));
    final notifier =
        ref.read(studentResultDetailProvider(widget.resultId).notifier);

    final mobileLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Detail Hasil'),
        leading: IconButton(
          onPressed: _handleBack,
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Kembali',
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined),
            onPressed: notifier.shareResult,
            tooltip: 'Bagikan',
          ),
        ],
      ),
      body: _buildBody(state, notifier),
    );

    final webLayout = Scaffold(
      appBar: AppBar(
        title: const Text('Detail Hasil'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined),
            onPressed: notifier.shareResult,
            tooltip: 'Bagikan',
          ),
        ],
      ),
      body: _buildBody(state, notifier),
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

  // Navigasi kembali ke halaman subject jika data tersedia, atau ke results sebagai fallback
  // Blueprint Rule #11: tetap pakai PopScope + _handleBack() untuk konsistensi
  void _handleBack() {
    final state = ref.read(studentResultDetailProvider(widget.resultId));
    try {
      if (state.result != null &&
          state.result!['exams'] != null &&
          state.result!['exams']['subject_id'] != null) {
        final subjectId = state.result!['exams']['subject_id'].toString();
        debugPrint('[StudentResultDetail] Navigating back to subject: $subjectId');
        context.go('/student/courses/$subjectId');
        return;
      }
    } catch (e) {
      debugPrint('[StudentResultDetail] Error getting subject_id: $e');
    }
    debugPrint('[StudentResultDetail] Fallback: navigating to results');
    context.go('/student/results');
  }

  // Dispatch ke state yang sesuai: loading → error → not-found → content
  Widget _buildBody(
    StudentResultDetailState state,
    StudentResultDetailNotifier notifier,
  ) {
    if (state.isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryBlue),
        ),
      );
    }

    if (state.errorMessage != null) {
      return _buildErrorState(state.errorMessage!, notifier);
    }

    if (state.result == null) {
      return _buildNotFoundState();
    }

    final isSmallScreen = MediaQuery.of(context).size.width < 400;

    return SingleChildScrollView(
      padding: EdgeInsets.all(isSmallScreen ? 12.0 : AppTheme.spacingLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ScoreOverviewSection(resultId: widget.resultId),
          SizedBox(height: isSmallScreen ? 12.0 : AppTheme.spacingXl),
          ExamDetailsSection(resultId: widget.resultId),
          SizedBox(height: isSmallScreen ? 12.0 : AppTheme.spacingXl),
          PerformanceAnalysisSection(resultId: widget.resultId),
          SizedBox(height: isSmallScreen ? 12.0 : AppTheme.spacingXl),
          AnswerReviewSection(resultId: widget.resultId),
        ],
      ),
    );
  }

  // Blueprint Rule #10: error state tetap sebagai private method di screen
  Widget _buildErrorState(String message, StudentResultDetailNotifier notifier) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: AppTheme.materialRed),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              'Terjadi Kesalahan',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: AppTheme.materialRed,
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
              onPressed: notifier.loadResultDetails,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  // Blueprint Rule #10: not-found state tetap sebagai private method di screen
  Widget _buildNotFoundState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.find_in_page,
              size: 64,
              color: AppTheme.navyDarkGray.withValues(alpha: 0.5),
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              'Hasil Tidak Ditemukan',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              'Hasil ujian yang Anda cari tidak ditemukan.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.5),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spacingLg),
            ElevatedButton.icon(
              onPressed: () => context.go('/student/results'),
              icon: const Icon(Icons.arrow_back),
              label: const Text('Kembali ke Hasil'),
            ),
          ],
        ),
      ),
    );
  }
}
