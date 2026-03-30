// ══════════════════════════════════════════════════════════════
// FILE   : exam_screen.dart
// Fungsi : Entry point halaman ujian
//          Scaffold + AppBar + PageView + sections
// Provider: examProvider(examId)
// Note   : Memegang PageController, essay TextEditingControllers,
//          FocusNode, dan WidgetsBindingObserver
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../theme/app_theme.dart';
import 'exam_notifier.dart';
import 'sections/exam_header_section.dart';
import 'sections/navigation_buttons_section.dart';
import 'sections/question_card/question_card_section.dart';
import 'sections/question_card/dialogs/submit_confirmation_dialog.dart';
import 'sections/question_card/dialogs/question_navigator_dialog.dart';
import 'sections/question_card/dialogs/keyboard_shortcuts_dialog.dart';

class ExamScreen extends ConsumerStatefulWidget {
  final String examId;

  const ExamScreen({super.key, required this.examId});

  @override
  ConsumerState<ExamScreen> createState() => _ExamScreenState();
}

class _ExamScreenState extends ConsumerState<ExamScreen>
    with WidgetsBindingObserver {
  // UI controllers — lifecycle terikat dengan screen, bukan state bisnis
  final PageController _pageController = PageController();
  final Map<String, TextEditingController> _essayControllers = {};
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void deactivate() {
    final notifier = ref.read(examProvider(widget.examId).notifier);
    notifier.saveRemainingTimeToDatabase();
    notifier.updateSessionOnPageExit();
    super.deactivate();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pageController.dispose();
    _focusNode.dispose();
    for (final controller in _essayControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    final notifier = ref.read(examProvider(widget.examId).notifier);

    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      notifier.onAppBackgrounded();
    } else if (state == AppLifecycleState.resumed) {
      notifier.onAppResumed();
    }
  }

  void _handleKeyPress(KeyEvent event) {
    if (event is! KeyDownEvent) return;
    final notifier = ref.read(examProvider(widget.examId).notifier);
    final state = ref.read(examProvider(widget.examId));

    switch (event.logicalKey.keyLabel) {
      case 'Arrow Left':
        notifier.navigateToQuestion(state.currentQuestionIndex - 1);
        break;
      case 'Arrow Right':
        notifier.navigateToQuestion(state.currentQuestionIndex + 1);
        break;
      case 'Enter':
      case ' ':
        if (state.currentQuestionIndex == state.questions.length - 1) {
          _showSubmitConfirmation();
        }
        break;
    }
  }

  void _showSubmitConfirmation() {
    showSubmitConfirmationDialog(context, ref, widget.examId);
  }

  void _showQuestionNavigator() {
    showQuestionNavigatorDialog(context, ref, widget.examId);
  }

  @override
  Widget build(BuildContext context) {
    // Sinkronisasi PageController + navigasi setelah ujian selesai
    ref.listen<ExamState>(examProvider(widget.examId), (prev, next) {
      // Animasi PageController saat currentQuestionIndex berubah
      if (prev?.currentQuestionIndex != next.currentQuestionIndex) {
        _pageController.animateToPage(
          next.currentQuestionIndex,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
      // Navigasi ke halaman hasil setelah ujian selesai
      if (!(prev?.examCompleted ?? false) && next.examCompleted) {
        if (mounted) context.go('/student/exam/${widget.examId}/result');
      }
    });

    final state = ref.watch(examProvider(widget.examId));

    if (state.isLoading) {
      return _buildLoadingState();
    }

    if (state.questions.isEmpty) {
      return _buildEmptyState();
    }

    return KeyboardListener(
      focusNode: _focusNode,
      onKeyEvent: _handleKeyPress,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
            backgroundColor: AppTheme.primaryBlue,
            foregroundColor: AppTheme.pureWhite,
            title: Text(
              state.examTitle ?? 'Ujian',
              style: const TextStyle(fontSize: 18),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.grid_view),
                onPressed: _showQuestionNavigator,
                tooltip: 'Navigasi Soal',
              ),
              IconButton(
                icon: const Icon(Icons.keyboard),
                onPressed: () => showKeyboardShortcutsDialog(context),
                tooltip: 'Shortcut Keyboard',
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(60),
              child: ExamHeaderSection(examId: widget.examId),
            ),
          ),
          body: Column(
            children: [
              // Progress bar
              LinearProgressIndicator(
                value: state.questions.isNotEmpty
                    ? (state.currentQuestionIndex + 1) / state.questions.length
                    : 0,
                backgroundColor: AppTheme.pureWhite.withValues(alpha: 0.3),
                valueColor:
                    const AlwaysStoppedAnimation<Color>(AppTheme.primaryBlue),
              ),

              // Question pages
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  onPageChanged: (index) =>
                      ref.read(examProvider(widget.examId).notifier)
                          .navigateToQuestion(index),
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: state.questions.length,
                  itemBuilder: (context, index) {
                    // Lazy-create TextEditingController untuk soal essay
                    final questionId =
                        state.questions[index]['id'].toString();
                    _essayControllers.putIfAbsent(
                      questionId,
                      () => TextEditingController(),
                    );
                    final essayController = _essayControllers[questionId];

                    return QuestionCardSection(
                      examId: widget.examId,
                      questionIndex: index,
                      essayController: essayController,
                    );
                  },
                ),
              ),

              // Navigation buttons
              NavigationButtonsSection(
                examId: widget.examId,
                onShowSubmitConfirmation: _showSubmitConfirmation,
              ),
            ],
          ),

          // FAB: jumlah jawaban terjawab + navigasi soal
          floatingActionButton: Padding(
            padding: const EdgeInsets.only(bottom: 80),
            child: FloatingActionButton.extended(
              heroTag: 'question_count',
              onPressed: _showQuestionNavigator,
              backgroundColor: AppTheme.primaryBlue,
              foregroundColor: AppTheme.pureWhite,
              icon: const Icon(Icons.grid_view, size: 20),
              label: Text(
                '${state.answeredCount}/${state.questions.length}',
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ),
          floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
        ),
    );
  }

  // Loading state — blueprint Rule #10: private method di screen
  Widget _buildLoadingState() {
    return const Scaffold(
      backgroundColor: AppTheme.primaryBlue,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(AppTheme.pureWhite),
            ),
            SizedBox(height: 16),
            Text(
              'Memuat ujian...',
              style: TextStyle(color: AppTheme.pureWhite, fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }

  // Empty/error state — blueprint Rule #10: private method di screen
  Widget _buildEmptyState() {
    return Scaffold(
      appBar: AppBar(title: const Text('Ujian')),
      body: const Center(child: Text('Data ujian tidak tersedia')),
    );
  }
}
