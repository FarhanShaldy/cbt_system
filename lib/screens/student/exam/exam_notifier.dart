// ══════════════════════════════════════════════════════════════
// FILE   : exam_notifier.dart
// Fungsi : State management dan business logic untuk ExamScreen
// Provider: examProvider (autoDispose.family — key: examId)
// ══════════════════════════════════════════════════════════════

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../providers/notification_provider.dart';
import '../../../services/exam_lookup_service.dart';
import '../../../services/guard_mode_service.dart';
import '../../../services/student/student_session_service.dart';

// ─────────────────────────────────────────
// State
// ─────────────────────────────────────────

class ExamState {
  final Map<String, dynamic>? examDetails;
  final List<Map<String, dynamic>> questions;
  final List<Map<String, dynamic>> answers;
  final Map<String, dynamic>? examSession;
  final int currentQuestionIndex;
  final Duration remainingTime;
  final bool isLoading;
  final bool isSubmitting;
  final bool examCompleted;
  final bool isWarningTime;
  final bool guardModeEnabled;
  final bool terminatedByProctor;
  // Sesi diakhiri oleh pengawas/guru (bukan terminate paksa) — hasil tetap dihitung
  final bool endedByProctor;
  final bool showGuardOverlay;

  const ExamState({
    this.examDetails,
    this.questions = const [],
    this.answers = const [],
    this.examSession,
    this.currentQuestionIndex = 0,
    this.remainingTime = Duration.zero,
    this.isLoading = true,
    this.isSubmitting = false,
    this.examCompleted = false,
    this.isWarningTime = false,
    this.guardModeEnabled = false,
    this.terminatedByProctor = false,
    this.endedByProctor = false,
    this.showGuardOverlay = false,
  });

  // ── Computed getters ──
  int get answeredCount => answers.length;
  int get unansweredCount => questions.length - answeredCount;
  String? get examTitle => examDetails?['title'] as String?;

  String get formattedTime {
    final h = remainingTime.inHours;
    final m = remainingTime.inMinutes.remainder(60);
    final s = remainingTime.inSeconds.remainder(60);
    if (h > 0) {
      return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  ExamState copyWith({
    Map<String, dynamic>? examDetails,
    List<Map<String, dynamic>>? questions,
    List<Map<String, dynamic>>? answers,
    Map<String, dynamic>? examSession,
    int? currentQuestionIndex,
    Duration? remainingTime,
    bool? isLoading,
    bool? isSubmitting,
    bool? examCompleted,
    bool? isWarningTime,
    bool? guardModeEnabled,
    bool? terminatedByProctor,
    bool? endedByProctor,
    bool? showGuardOverlay,
  }) {
    return ExamState(
      examDetails: examDetails ?? this.examDetails,
      questions: questions ?? this.questions,
      answers: answers ?? this.answers,
      examSession: examSession ?? this.examSession,
      currentQuestionIndex: currentQuestionIndex ?? this.currentQuestionIndex,
      remainingTime: remainingTime ?? this.remainingTime,
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      examCompleted: examCompleted ?? this.examCompleted,
      isWarningTime: isWarningTime ?? this.isWarningTime,
      guardModeEnabled: guardModeEnabled ?? this.guardModeEnabled,
      terminatedByProctor: terminatedByProctor ?? this.terminatedByProctor,
      endedByProctor: endedByProctor ?? this.endedByProctor,
      showGuardOverlay: showGuardOverlay ?? this.showGuardOverlay,
    );
  }
}

// ─────────────────────────────────────────
// Notifier
// ─────────────────────────────────────────

class ExamNotifier extends StateNotifier<ExamState> {
  final Ref _ref;
  final String _examId;

  Timer? _timer;
  Timer? _terminationTimer;
  int _totalDurationSeconds = 0;

  ExamNotifier(this._ref, this._examId) : super(const ExamState()) {
    loadExam();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _terminationTimer?.cancel();
    super.dispose();
  }

  // ========= GROUP: Inisialisasi =========

  // Memuat detail ujian, sesi, dan jawaban dari server
  // Dipanggil otomatis saat notifier dibuat
  Future<void> loadExam() async {
    debugPrint('=== [Exam] loadExam() dipanggil ===');
    state = state.copyWith(isLoading: true);
    try {
      final examDetails = await ExamLookupService.getExamDetails(_examId);
      final session = await StudentSessionService.startExam(_examId);

      // Cek status sesi — jangan lanjutkan jika sudah Terminated atau Completed
      final sessionStatus = session['status'] as String?;
      if (sessionStatus == 'Terminated') {
        debugPrint('[Exam] Sesi sudah diterminasi oleh guru — redirect ke result');
        if (mounted) {
          state = state.copyWith(
            isLoading: false,
            examCompleted: true,
            terminatedByProctor: true,
          );
        }
        return;
      }
      if (sessionStatus == 'Completed') {
        debugPrint('[Exam] Sesi sudah selesai — redirect ke result');
        if (mounted) {
          state = state.copyWith(
            isLoading: false,
            examCompleted: true,
          );
        }
        return;
      }

      final answers = await StudentSessionService.getStudentAnswers(_examId);

      final questions = List<Map<String, dynamic>>.from(
        examDetails['questions'] as List,
      );
      final durationMinutes =
          examDetails['exam_types']['duration_minutes'] as int;
      _totalDurationSeconds = durationMinutes * 60;

      state = state.copyWith(
        examDetails: examDetails,
        questions: questions,
        answers: answers,
        examSession: session,
        remainingTime: Duration(minutes: durationMinutes),
        isLoading: false,
        guardModeEnabled: examDetails['guard_mode'] as bool? ?? false,
      );

      debugPrint('[Exam] Data ujian berhasil dimuat');

      await loadRemainingTimeFromDatabase();
      _startTimer();
      _startTerminationWatch();
      await updateSessionOnPageEnter();
      navigateToFirstUnanswered();
    } catch (e, stackTrace) {
      debugPrint('[Exam] ERROR loadExam: $e');
      debugPrint('[Exam] StackTrace: $stackTrace');
      if (mounted) {
        state = state.copyWith(isLoading: false);
        _ref
            .read(notificationProvider.notifier)
            .showError('Gagal memuat ujian: ${e.toString()}');
      }
    }
    debugPrint('=== [Exam] loadExam() SELESAI ===');
  }

  // ========= GROUP: Timer =========

  // Memulai timer countdown setiap 1 detik
  // Dipanggil oleh: loadExam() setelah data berhasil dimuat
  void _startTimer() {
    _timer?.cancel();
    if (state.remainingTime.inSeconds <= 0) {
      finishExam();
      return;
    }
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
  }

  // Dedicated timer untuk cek terminasi oleh guru — setiap 5 detik
  // Terpisah dari countdown timer agar tidak bergantung pada nilai sisa waktu
  void _startTerminationWatch() {
    _terminationTimer?.cancel();
    _terminationTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _checkForTermination(),
    );
  }

  // Dipanggil setiap detik oleh timer — decrement waktu, cek warning, auto-save, auto-finish
  void _onTick() {
    if (!mounted) return;

    final newTime = state.remainingTime - const Duration(seconds: 1);
    final isWarning = _totalDurationSeconds > 0 &&
        newTime.inSeconds <= (_totalDurationSeconds * 0.25).round();

    // Debug log setiap 10 menit + 2 menit terakhir setiap 30 detik
    final secs = newTime.inSeconds;
    if (secs % 600 == 0 || (secs <= 120 && secs % 30 == 0)) {
      debugPrint(
          '🕐 [TIMER] Sisa waktu: ${newTime.inMinutes}:${(secs % 60).toString().padLeft(2, '0')}');
    }

    state = state.copyWith(
      remainingTime: newTime.inSeconds <= 0 ? Duration.zero : newTime,
      isWarningTime: isWarning,
    );

    // Auto-save ke database setiap 5 detik
    if (secs % 5 == 0) {
      saveRemainingTimeToDatabase();
    }

    if (newTime.inSeconds <= 0) {
      debugPrint('🕐 [TIMER] Waktu habis! Memulai finishExam()');
      _timer?.cancel();
      finishExam();
    }
  }

  // ========= GROUP: Navigasi =========

  // Pindah ke soal dengan index tertentu
  // Dipanggil oleh: navigation_buttons_section, question_navigator_dialog, mc_question_card (auto-advance)
  void navigateToQuestion(int index) {
    if (index < 0 || index >= state.questions.length) return;
    state = state.copyWith(currentQuestionIndex: index);
  }

  // Pindah ke soal pertama yang belum dijawab
  // Dipanggil oleh: loadExam() setelah data dimuat
  void navigateToFirstUnanswered() {
    for (int i = 0; i < state.questions.length; i++) {
      final qId = state.questions[i]['id'];
      final hasAnswer = state.answers.any((a) => a['question_id'] == qId);
      if (!hasAnswer) {
        state = state.copyWith(currentQuestionIndex: i);
        return;
      }
    }
  }

  // ========= GROUP: Jawaban =========

  // Menyimpan jawaban pilihan ganda dan auto-advance ke soal berikutnya
  // Dipanggil oleh: mc_question_card.dart → tap option
  Future<void> selectOption(String questionId, String optionId) async {
    debugPrint('=== [Exam] selectOption() questionId=$questionId ===');
    try {
      await StudentSessionService.submitAnswer(
        examId: _examId,
        questionId: questionId,
        optionId: optionId,
      );

      final newAnswers = List<Map<String, dynamic>>.from(state.answers)
        ..removeWhere((a) => a['question_id'] == questionId)
        ..add({'question_id': questionId, 'selected_option_id': optionId});

      state = state.copyWith(answers: newAnswers);

      // Auto-advance ke soal berikutnya setelah 500ms
      if (state.currentQuestionIndex < state.questions.length - 1) {
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) navigateToQuestion(state.currentQuestionIndex + 1);
        });
      }
    } catch (e, stackTrace) {
      debugPrint('[Exam] ERROR selectOption: $e');
      debugPrint('[Exam] StackTrace: $stackTrace');
      _ref
          .read(notificationProvider.notifier)
          .showError('Gagal menyimpan jawaban: ${e.toString()}');
    }
  }

  // Menyimpan jawaban essay — skip jika kosong
  // Dipanggil oleh: essay_question_card.dart → TextFormField onChanged
  Future<void> saveEssayAnswer(String questionId, String answerText) async {
    if (answerText.trim().isEmpty) return;

    try {
      await StudentSessionService.submitEssayAnswer(
        examId: _examId,
        questionId: questionId,
        answerText: answerText.trim(),
      );

      final newAnswers = List<Map<String, dynamic>>.from(state.answers)
        ..removeWhere((a) => a['question_id'] == questionId)
        ..add({'question_id': questionId, 'answer_text': answerText.trim()});

      state = state.copyWith(answers: newAnswers);
    } catch (e, stackTrace) {
      debugPrint('[Exam] ERROR saveEssayAnswer: $e');
      debugPrint('[Exam] StackTrace: $stackTrace');
    }
  }

  // ========= GROUP: Session =========

  // Update session DB saat student membuka halaman ujian (reset is_flagged)
  // Dipanggil oleh: loadExam()
  Future<void> updateSessionOnPageEnter() async {
    if (state.examSession == null) return;
    try {
      await StudentSessionService.updateSessionOnPageEnter(_examId);
    } catch (e) {
      debugPrint('[Exam] ERROR updateSessionOnPageEnter: $e');
    }
  }

  // Update session DB saat student keluar halaman ujian (set is_flagged = true)
  // Dipanggil oleh: exam_screen.dart → dispose()
  Future<void> updateSessionOnPageExit() async {
    if (state.examSession == null) return;
    if (state.examCompleted) return;
    try {
      await StudentSessionService.updateSessionOnPageExit(_examId);
    } catch (e) {
      debugPrint('[Exam] ERROR updateSessionOnPageExit: $e');
    }
  }

  // ========= GROUP: Guard Mode =========

  // Dipanggil saat siswa keluar layar ujian (mobile: app backgrounded, web: event detection)
  void onViolationDetected() {
    if (!state.guardModeEnabled) return;
    if (state.examCompleted) return;

    debugPrint('🚨 [GuardMode] Violation detected!');

    state = state.copyWith(showGuardOverlay: true);

    // Catat pelanggaran di DB (fire and forget)
    StudentSessionService.recordViolation(_examId).catchError(
      (e) => debugPrint('[GuardMode] recordViolation error: $e'),
    );

    // Trigger alarm (mobile only — GuardModeService cek kIsWeb sendiri)
    GuardModeService.triggerAlarm();
  }

  // Sembunyikan overlay setelah siswa kembali ke ujian (web)
  void dismissGuardOverlay() {
    state = state.copyWith(showGuardOverlay: false);
  }

  // Cek status sesi di DB setiap 10 detik:
  //   'Terminated' → kick paksa (nilai 0, sudah diset oleh guru)
  //   'Completed'  → sesi diakhiri pengawas → hitung hasil, navigasi ke result
  Future<void> _checkForTermination() async {
    if (!mounted) return;
    if (state.examCompleted) return;
    try {
      final status = await StudentSessionService.checkSessionStatus(_examId);

      if (status == 'Terminated' && mounted) {
        debugPrint('🚨 [Exam] Session terminated by proctor (nilai 0)');
        _timer?.cancel();
        _terminationTimer?.cancel();
        await GuardModeService.deactivate();
        state = state.copyWith(
          examCompleted: true,
          terminatedByProctor: true,
        );
        return;
      }

      if (status == 'Completed' && mounted) {
        // Sesi diselesaikan oleh pengawas — hitung hasil berdasarkan jawaban yang ada
        debugPrint('🔔 [Exam] Session ended by supervisor — auto-grading');
        _timer?.cancel();
        _terminationTimer?.cancel();
        await GuardModeService.deactivate();
        // Panggil auto_store_exam_results agar student_results terpopulasi
        await StudentSessionService.finishExam(_examId);
        if (mounted) {
          state = state.copyWith(
            examCompleted: true,
            endedByProctor: true,
          );
        }
      }
    } catch (e) {
      debugPrint('[Exam] _checkForTermination error: $e');
    }
  }

  // ========= GROUP: Persistence =========

  // Simpan sisa waktu ke database (dipanggil setiap 5 detik + saat dispose)
  // Dipanggil oleh: _onTick(), onAppBackgrounded(), dispose via screen
  Future<void> saveRemainingTimeToDatabase() async {
    if (state.examSession == null) return;
    try {
      await StudentSessionService.saveRemainingTime(
        _examId,
        remainingSeconds: state.remainingTime.inSeconds,
      );
    } catch (e) {
      debugPrint('[Exam] ERROR saveRemainingTimeToDatabase: $e');
    }
  }

  // Load sisa waktu dari database (untuk resume setelah app di-background)
  // Dipanggil oleh: loadExam(), onAppResumed()
  Future<void> loadRemainingTimeFromDatabase() async {
    if (state.examSession == null) return;
    try {
      debugPrint('🕐 [PERSISTENCE] Loading remaining time from database...');
      final remainingSecs =
          await StudentSessionService.loadRemainingTime(_examId);
      if (remainingSecs != null && mounted) {
        debugPrint('🕐 [PERSISTENCE] Loaded: $remainingSecs seconds');
        state = state.copyWith(remainingTime: Duration(seconds: remainingSecs));
      }
    } catch (e) {
      debugPrint('[Exam] ERROR loadRemainingTimeFromDatabase: $e');
    }
  }

  // ========= GROUP: Lifecycle =========

  // Dipanggil saat app di-background — simpan waktu + tampilkan warning
  // Dipanggil oleh: exam_screen.dart → didChangeAppLifecycleState
  void onAppBackgrounded() {
    debugPrint('🕐 [PERSISTENCE] App backgrounded — saving remaining time');
    if (!state.guardModeEnabled) {
      _ref.read(notificationProvider.notifier).showWarning(
          'Aplikasi dibuka di luar ujian. Aktivitas dicatat!');
    }
    saveRemainingTimeToDatabase();

    // Guard Mode: catat pelanggaran saat app di-background
    if (state.guardModeEnabled && !state.examCompleted) {
      onViolationDetected();
    }
  }

  // Dipanggil saat app di-resume — reload waktu dari DB
  // Dipanggil oleh: exam_screen.dart → didChangeAppLifecycleState
  void onAppResumed() {
    debugPrint('🕐 [PERSISTENCE] App resumed — loading remaining time from DB');
    _ref.read(notificationProvider.notifier).showWarning(
        'Aplikasi dilanjutkan. Waktu dihitung ulang dari database.');
    loadRemainingTimeFromDatabase().then((_) {
      if (mounted) {
        _startTimer();
        _startTerminationWatch();
      }
    });

    // Guard Mode: batalkan alarm saat siswa kembali
    if (state.guardModeEnabled) {
      GuardModeService.cancelAlarm();
    }
  }

  // ========= GROUP: Finish =========

  // Selesaikan ujian — cancel timer, update session, kirim hasil
  // Set examCompleted = true untuk trigger navigasi di screen via ref.listen
  // Dipanggil oleh: submit_confirmation_dialog, _onTick() (timeout)
  Future<void> finishExam() async {
    if (state.isSubmitting) return;
    debugPrint('=== [Exam] finishExam() dipanggil ===');

    state = state.copyWith(isSubmitting: true);

    try {
      await saveRemainingTimeToDatabase();
      if (state.examSession != null) {
        await StudentSessionService.updateSessionOnExamCompleted(
          _examId,
          remainingSeconds: state.remainingTime.inSeconds,
        );
      }
      _timer?.cancel();
      _terminationTimer?.cancel();
      await StudentSessionService.finishExam(_examId);
      if (mounted) {
        state = state.copyWith(examCompleted: true);
      }
      debugPrint('=== [Exam] finishExam() SELESAI ===');
    } catch (e, stackTrace) {
      debugPrint('[Exam] ERROR finishExam: $e');
      debugPrint('[Exam] StackTrace: $stackTrace');
      if (mounted) {
        state = state.copyWith(isSubmitting: false);
        _ref.read(notificationProvider.notifier).showError(
            'Gagal menyelesaikan ujian: ${e.toString()}');
      }
    }
  }
}

// ─────────────────────────────────────────
// Provider
// ─────────────────────────────────────────

final examProvider = StateNotifierProvider.autoDispose
    .family<ExamNotifier, ExamState, String>(
  (ref, examId) => ExamNotifier(ref, examId),
);
