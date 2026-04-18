// ══════════════════════════════════════════════════════════════
// FILE   : exam_screen.dart
// Fungsi : Entry point halaman ujian
//          Scaffold + AppBar + PageView + sections
// Provider: examProvider(examId)
// Note   : Memegang PageController, essay TextEditingControllers,
//          FocusNode, dan WidgetsBindingObserver
// ══════════════════════════════════════════════════════════════

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../theme/app_theme.dart';
import '../../../services/guard_mode_service.dart';
import '../../../services/student/student_session_service.dart';
import 'exam_notifier.dart';
import 'sections/exam_header_section.dart';
import 'sections/navigation_buttons_section.dart';
import 'sections/question_card/question_card_section.dart';
import 'sections/question_card/dialogs/submit_confirmation_dialog.dart';
import 'sections/question_card/dialogs/question_navigator_dialog.dart';
import 'sections/question_card/dialogs/keyboard_shortcuts_dialog.dart';
import 'widgets/guard_mode_overlay.dart';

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

  bool _guardModeActivated = false;
  bool _showGuardRequired = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void deactivate() {
    final examState = ref.read(examProvider(widget.examId));
    if (examState.guardModeEnabled) {
      GuardModeService.deactivate();
    }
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

  Future<void> _activateGuardMode(ExamState examState) async {
    _guardModeActivated = true;
    final success = await GuardModeService.activate(
      onViolationDetected: () {
        if (mounted) {
          ref.read(examProvider(widget.examId).notifier).onViolationDetected();
        }
      },
    );

    if (!success && !kIsWeb) {
      // User menolak Screen Pinning — tampilkan required screen
      if (mounted) {
        setState(() => _showGuardRequired = true);
      }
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
        if (mounted) {
          // Tampilkan pesan jika sesi diakhiri pengawas
          if (next.endedByProctor) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.white, size: 20),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Sesi ujianmu telah diakhiri oleh pengawas. '
                        'Hasil dihitung dari jawaban yang sudah kamu isi.',
                      ),
                    ),
                  ],
                ),
                backgroundColor: Color(0xFF1565C0),
                duration: Duration(seconds: 5),
              ),
            );
          }
          context.go('/student/exam/${widget.examId}/result');
        }
      }
      // Aktivasi Guard Mode saat data selesai dimuat (satu kali saja)
      if ((prev?.isLoading ?? true) && !next.isLoading && !_guardModeActivated) {
        if (next.guardModeEnabled && next.questions.isNotEmpty) {
          _activateGuardMode(next);
        }
      }
    });

    final state = ref.watch(examProvider(widget.examId));

    if (_showGuardRequired) {
      return _buildGuardRequiredScreen();
    }

    if (state.isLoading) {
      return _buildLoadingState();
    }

    if (state.questions.isEmpty) {
      return _buildEmptyState();
    }

    return PopScope(
      canPop: !state.guardModeEnabled,
      onPopInvokedWithResult: (didPop, _) {
        // back button blocked when Guard Mode is active
      },
      child: Stack(
        children: [
          KeyboardListener(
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
          ),
          // Guard Mode Overlay (web) — appears when student exits fullscreen
          if (state.showGuardOverlay)
            GuardModeOverlay(
              onReturnToExam: () {
                ref.read(examProvider(widget.examId).notifier).dismissGuardOverlay();
              },
            ),
        ],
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

  Widget _buildGuardRequiredScreen() {
    return Scaffold(
      backgroundColor: Colors.orange.shade900,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.shield_outlined, color: Colors.white, size: 64),
              const SizedBox(height: 24),
              const Text(
                'Guard Mode Diperlukan',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              const Text(
                'Ujian ini menggunakan Guard Mode.\nKamu harus menerima pengamanan layar untuk melanjutkan.',
                style: TextStyle(color: Colors.white70, fontSize: 16),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  OutlinedButton(
                    onPressed: () async {
                      await StudentSessionService.deleteSession(widget.examId);
                      if (mounted) context.go('/student/exams');
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white54),
                    ),
                    child: const Text('Keluar'),
                  ),
                  const SizedBox(width: 16),
                  ElevatedButton(
                    onPressed: () async {
                      setState(() => _showGuardRequired = false);
                      _guardModeActivated = false;
                      final examState = ref.read(examProvider(widget.examId));
                      await _activateGuardMode(examState);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.orange.shade900,
                    ),
                    child: const Text('Coba Lagi'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
