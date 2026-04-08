// ══════════════════════════════════════════════════════════════
// FILE   : answer_review_screen.dart
// Fungsi : Entry point halaman review jawaban siswa
//          Scaffold + AppBar + PageView + sections
// Provider: answerReviewProvider(resultId)
// Note   : Memegang PageController (infrastruktur UI)
//          ref.listen digunakan untuk sinkronisasi PageController
//          dengan currentQuestionIndex dari notifier
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import 'answer_review_notifier.dart';
import 'sections/progress_bar_section.dart';
import 'sections/navigation_buttons_section.dart';
import 'sections/question_card/question_card_section.dart';
import 'sections/question_card/dialogs/question_navigator_dialog.dart';

class StudentAnswerReviewScreen extends ConsumerStatefulWidget {
  final String resultId;

  const StudentAnswerReviewScreen({super.key, required this.resultId});

  @override
  ConsumerState<StudentAnswerReviewScreen> createState() =>
      _StudentAnswerReviewScreenState();
}

class _StudentAnswerReviewScreenState
    extends ConsumerState<StudentAnswerReviewScreen> {
  final PageController _pageController = PageController();

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _showQuestionNavigator() {
    showAnswerReviewNavigatorDialog(context, ref, widget.resultId);
  }

  void _handleBack() {
    context.go('/student/courses');
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(answerReviewProvider(widget.resultId));

    // Sinkronisasi PageController saat currentQuestionIndex berubah via notifier
    ref.listen<AnswerReviewState>(answerReviewProvider(widget.resultId),
        (prev, next) {
      if (prev?.currentQuestionIndex != next.currentQuestionIndex) {
        _pageController.animateToPage(
          next.currentQuestionIndex,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
    });

    final scaffold = Scaffold(
      appBar: AppBar(
        title: Text(state.examDetails?['title'] ?? 'Review Jawaban'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: _handleBack,
          tooltip: 'Tutup',
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.grid_view_outlined),
            onPressed: _showQuestionNavigator,
            tooltip: 'Navigasi Soal',
          ),
        ],
      ),
      body: _buildBody(context, state),
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: ResponsiveLayoutWrapper(
        mobileChild: scaffold,
        webChild: scaffold,
      ),
    );
  }

  Widget _buildBody(BuildContext context, AnswerReviewState state) {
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

    if (state.questions.isEmpty) {
      return _buildEmptyState(context);
    }

    return Column(
      children: [
        ProgressBarSection(resultId: widget.resultId),
        Expanded(
          child: PageView.builder(
            controller: _pageController,
            onPageChanged: (index) {
              ref
                  .read(answerReviewProvider(widget.resultId).notifier)
                  .goToQuestion(index);
            },
            itemCount: state.questions.length,
            itemBuilder: (context, index) => QuestionCardSection(
              resultId: widget.resultId,
              questionIndex: index,
            ),
          ),
        ),
        NavigationButtonsSection(resultId: widget.resultId),
      ],
    );
  }

  Widget _buildErrorState(BuildContext context, String message) {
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
              onPressed: () => context.go('/student/courses'),
              icon: const Icon(Icons.home),
              label: const Text('Kembali ke Mata Pelajaran'),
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
              Icons.quiz_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
            ),
            const SizedBox(height: AppTheme.spacingMd),
            Text(
              'Tidak Ada Soal',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: AppTheme.spacingSm),
            Text(
              'Soal ujian tidak tersedia.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.5),
                  ),
            ),
            const SizedBox(height: AppTheme.spacingLg),
            ElevatedButton.icon(
              onPressed: () => context.go('/student/courses'),
              icon: const Icon(Icons.home),
              label: const Text('Kembali ke Mata Pelajaran'),
            ),
          ],
        ),
      ),
    );
  }
}
