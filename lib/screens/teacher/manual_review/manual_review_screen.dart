// ══════════════════════════════════════════════════════════════
// FILE   : manual_review_screen.dart
// Route  : /teacher/exams/:examId/manual-review/:resultId
// Fungsi : Halaman Review Manual jawaban siswa oleh guru
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/responsive_layout_wrapper.dart';
import 'manual_review_notifier.dart';
import 'sections/review_question_card.dart';
import 'sections/review_bottom_bar.dart';

class ManualReviewScreen extends ConsumerStatefulWidget {
  final String examId;
  final String resultId;

  const ManualReviewScreen({
    super.key,
    required this.examId,
    required this.resultId,
  });

  @override
  ConsumerState<ManualReviewScreen> createState() => _ManualReviewScreenState();
}

class _ManualReviewScreenState extends ConsumerState<ManualReviewScreen> {
  late final PageController _pageController;
  late final (String, String) _key;

  @override
  void initState() {
    super.initState();
    _key = (widget.resultId, widget.examId);
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(manualReviewProvider(_key));

    // Sinkronisasi PageController saat index berubah via notifier
    ref.listen<ManualReviewState>(manualReviewProvider(_key), (prev, next) {
      if (prev?.currentQuestionIndex != next.currentQuestionIndex) {
        _pageController.animateToPage(
          next.currentQuestionIndex,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
      // Navigasi kembali setelah submit berhasil
      if (!(prev?.isSubmitted ?? false) && next.isSubmitted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Review manual berhasil disimpan. Skor siswa telah diperbarui.'),
              backgroundColor: AppTheme.materialGreen,
            ),
          );
          context.pop();
        }
      }
    });

    final studentName = state.result?['users']?['full_name'] as String? ?? 'Siswa';
    final examTitle = state.result?['exams']?['title'] as String? ?? 'Ujian';

    final scaffold = Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Review Manual', style: TextStyle(fontSize: 16)),
            Text(
              '$studentName — $examTitle',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.normal),
            ),
          ],
        ),
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: AppTheme.pureWhite,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => context.pop(),
          tooltip: 'Kembali',
        ),
      ),
      body: _buildBody(context, state),
      bottomNavigationBar: state.isLoading || state.accessDenied || state.errorMessage != null
          ? null
          : ReviewBottomBar(
              providerKey: _key,
              onSubmit: () => _confirmSubmit(context),
            ),
    );

    return ResponsiveLayoutWrapper(mobileChild: scaffold, webChild: scaffold);
  }

  Widget _buildBody(BuildContext context, ManualReviewState state) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.accessDenied) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingLg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock_outline, size: 64, color: AppTheme.materialRed),
              const SizedBox(height: 16),
              Text(
                'Akses Ditolak',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: AppTheme.materialRed,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'Kamu tidak memiliki akses untuk mereview ujian ini.\n'
                'Hanya guru yang ditugaskan untuk mata pelajaran ini yang dapat melakukan review manual.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => context.pop(),
                child: const Text('Kembali'),
              ),
            ],
          ),
        ),
      );
    }

    if (state.errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingLg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: AppTheme.materialRed),
              const SizedBox(height: 16),
              Text(state.errorMessage!,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => context.pop(),
                child: const Text('Kembali'),
              ),
            ],
          ),
        ),
      );
    }

    if (state.questions.isEmpty) {
      return const Center(child: Text('Tidak ada soal tersedia'));
    }

    return PageView.builder(
      controller: _pageController,
      onPageChanged: (index) =>
          ref.read(manualReviewProvider(_key).notifier).goToQuestion(index),
      itemCount: state.questions.length,
      itemBuilder: (_, index) => ReviewQuestionCard(
        providerKey: _key,
        questionIndex: index,
      ),
    );
  }

  Future<void> _confirmSubmit(BuildContext context) async {
    final state = ref.read(manualReviewProvider(_key));
    final overrideCount = state.overrides.length;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Submit Review Manual?'),
        content: Text(
          overrideCount > 0
              ? 'Kamu telah mengoverride $overrideCount soal. '
                'Skor siswa akan dihitung ulang berdasarkan override ini.\n\n'
                'Setelah submit, review tidak dapat diulang lagi.'
              : 'Tidak ada override yang dilakukan. '
                'Skor siswa akan tetap sama.\n\n'
                'Setelah submit, review tidak dapat diulang lagi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryBlue,
              foregroundColor: AppTheme.pureWhite,
            ),
            child: const Text('Submit'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      ref.read(manualReviewProvider(_key).notifier).submit();
    }
  }
}
