# ExamScreen Refactor — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Refactor `exam_screen.dart` (~1250 baris, setState-based) ke folder `exam/` dengan Riverpod `StateNotifierProvider.autoDispose.family`, Timer di Notifier, dan section/dialog terpisah.

**Architecture:** `ExamNotifier` (autoDispose.family, key: examId) memegang semua state termasuk timer countdown, session management, dan jawaban. Screen (`ConsumerStatefulWidget`) hanya memegang UI controllers (`PageController`, `Map<String, TextEditingController>`, `FocusNode`) dan mensinkronkan PageController ke state via `ref.listen`. Dialogs dipanggil sebagai private method dari screen. Navigation setelah exam selesai di-trigger via `ref.listen` ketika `examCompleted` menjadi `true`.

**Tech Stack:** Flutter, Riverpod (`StateNotifierProvider.autoDispose.family`), GoRouter, `ExamService`, `AuthService`, Supabase, `notificationProvider`, `dart:async` (Timer)

---

## File Map

| Action | Path |
|--------|------|
| Create | `lib/screens/student/exam/exam_notifier.dart` |
| Create | `lib/screens/student/exam/sections/exam_header_section.dart` |
| Create | `lib/screens/student/exam/sections/navigation_buttons_section.dart` |
| Create | `lib/screens/student/exam/sections/question_card/question_card_section.dart` |
| Create | `lib/screens/student/exam/sections/question_card/mc_question_card.dart` |
| Create | `lib/screens/student/exam/sections/question_card/essay_question_card.dart` |
| Create | `lib/screens/student/exam/sections/question_card/dialogs/submit_confirmation_dialog.dart` |
| Create | `lib/screens/student/exam/sections/question_card/dialogs/question_navigator_dialog.dart` |
| Create | `lib/screens/student/exam/sections/question_card/dialogs/keyboard_shortcuts_dialog.dart` |
| Create | `lib/screens/student/exam/exam_screen.dart` |
| Create | `test/exam_notifier_test.dart` |
| Create | `docs/Fitur/Student/exam_screen_refactor_design.md` |
| Modify | `lib/app_router.dart` (line 9 — import) |
| Modify | `docs/superpowers/Blueprints/refactoring-screen-blueprint.md` (tambah baris riwayat) |
| Delete | `lib/screens/student/exam_screen.dart` |

---

## Task 1: Buat folder struktur + exam_notifier.dart

**Files:**
- Create: `lib/screens/student/exam/exam_notifier.dart`

- [ ] **Step 1: Buat folder struktur**

```bash
mkdir -p lib/screens/student/exam/sections/question_card/dialogs
```

- [ ] **Step 2: Buat exam_notifier.dart**

Buat file `lib/screens/student/exam/exam_notifier.dart`:

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : exam_notifier.dart
// Fungsi : State management dan business logic untuk ExamScreen
// Provider: examProvider (autoDispose.family — key: examId)
// ══════════════════════════════════════════════════════════════

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../providers/notification_provider.dart';
import '../../../services/auth_service.dart';
import '../../../services/exam_service.dart';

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
    );
  }
}

// ─────────────────────────────────────────
// Notifier
// ─────────────────────────────────────────

class ExamNotifier extends StateNotifier<ExamState> {
  final Ref _ref;
  final String _examId;
  static final _supabase = Supabase.instance.client;

  Timer? _timer;
  int _totalDurationSeconds = 0;

  ExamNotifier(this._ref, this._examId) : super(const ExamState()) {
    loadExam();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // ========= GROUP: Inisialisasi =========

  // Memuat detail ujian, sesi, dan jawaban dari server
  // Dipanggil otomatis saat notifier dibuat
  Future<void> loadExam() async {
    debugPrint('=== [Exam] loadExam() dipanggil ===');
    state = state.copyWith(isLoading: true);
    try {
      final examDetails = await ExamService.getExamDetails(_examId);
      final session = await ExamService.startExam(_examId);
      final answers = await ExamService.getStudentAnswers(_examId);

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
      );

      debugPrint('[Exam] Data ujian berhasil dimuat');

      await loadRemainingTimeFromDatabase();
      _startTimer();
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
    if (state.remainingTime.inSeconds <= 0) {
      finishExam();
      return;
    }
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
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
      await ExamService.submitAnswer(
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
      await ExamService.submitEssayAnswer(
        examId: _examId,
        questionId: questionId,
        answerText: answerText.trim(),
      );

      final newAnswers = List<Map<String, dynamic>>.from(state.answers)
        ..removeWhere((a) => a['question_id'] == questionId)
        ..add({'question_id': questionId, 'answer_text': answerText.trim()});

      state = state.copyWith(answers: newAnswers);
    } catch (e) {
      debugPrint('[Exam] ERROR saveEssayAnswer: $e');
    }
  }

  // ========= GROUP: Session =========

  // Update session DB saat student membuka halaman ujian (reset is_flagged)
  // Dipanggil oleh: loadExam()
  Future<void> updateSessionOnPageEnter() async {
    try {
      final userId = AuthService.currentUser?.id;
      if (userId == null || state.examSession == null) return;

      debugPrint('[Exam] updateSessionOnPageEnter: student=$userId');
      await _supabase.from('student_exam_sessions').update({
        'status': 'In Progress',
        'updated_at': DateTime.now().toIso8601String(),
        'is_flagged': false,
        'device_info': 'Flutter Mobile App',
      }).eq('student_id', userId).eq('exam_id', _examId);
    } catch (e) {
      debugPrint('[Exam] ERROR updateSessionOnPageEnter: $e');
    }
  }

  // Update session DB saat student keluar halaman ujian (set is_flagged = true)
  // Dipanggil oleh: exam_screen.dart → dispose()
  Future<void> updateSessionOnPageExit() async {
    try {
      final userId = AuthService.currentUser?.id;
      if (userId == null || state.examSession == null) return;
      if (state.examCompleted) return;

      debugPrint('[Exam] updateSessionOnPageExit: student=$userId');
      await _supabase.from('student_exam_sessions').update({
        'status': 'In Progress',
        'updated_at': DateTime.now().toIso8601String(),
        'is_flagged': true,
        'flag_reason': 'Student navigated away from exam page',
        'device_info': 'Flutter Mobile App',
      }).eq('student_id', userId).eq('exam_id', _examId);
    } catch (e) {
      debugPrint('[Exam] ERROR updateSessionOnPageExit: $e');
    }
  }

  // Update session DB saat ujian selesai (hanya remaining_time + audit)
  // Dipanggil oleh: finishExam()
  Future<void> _updateSessionOnExamCompleted() async {
    try {
      final userId = AuthService.currentUser?.id;
      if (userId == null || state.examSession == null) return;

      await _supabase.from('student_exam_sessions').update({
        'updated_at': DateTime.now().toIso8601String(),
        'remaining_time': state.remainingTime.inSeconds,
        'is_flagged': false,
        'device_info': 'Flutter Mobile App',
      }).eq('student_id', userId).eq('exam_id', _examId);
    } catch (e) {
      debugPrint('[Exam] ERROR _updateSessionOnExamCompleted: $e');
    }
  }

  // ========= GROUP: Persistence =========

  // Simpan sisa waktu ke database (dipanggil setiap 5 detik + saat dispose)
  // Dipanggil oleh: _onTick(), onAppBackgrounded(), dispose via screen
  Future<void> saveRemainingTimeToDatabase() async {
    try {
      final userId = AuthService.currentUser?.id;
      if (userId == null || state.examSession == null) return;

      await _supabase.from('student_exam_sessions').update({
        'remaining_time': state.remainingTime.inSeconds,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('student_id', userId).eq('exam_id', _examId);
    } catch (e) {
      debugPrint('[Exam] ERROR saveRemainingTimeToDatabase: $e');
    }
  }

  // Load sisa waktu dari database (untuk resume setelah app di-background)
  // Dipanggil oleh: loadExam(), onAppResumed()
  Future<void> loadRemainingTimeFromDatabase() async {
    try {
      final userId = AuthService.currentUser?.id;
      if (userId == null || state.examSession == null) return;

      debugPrint('🕐 [PERSISTENCE] Loading remaining time from database...');
      final sessionData = await _supabase
          .from('student_exam_sessions')
          .select('remaining_time')
          .eq('student_id', userId)
          .eq('exam_id', _examId)
          .single();

      if (sessionData['remaining_time'] != null && mounted) {
        final remainingSecs = sessionData['remaining_time'] as int;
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
    _ref.read(notificationProvider.notifier).showWarning(
        'Aplikasi dibuka di luar ujian. Aktivitas dicatat!');
    saveRemainingTimeToDatabase();
  }

  // Dipanggil saat app di-resume — reload waktu dari DB
  // Dipanggil oleh: exam_screen.dart → didChangeAppLifecycleState
  void onAppResumed() {
    debugPrint('🕐 [PERSISTENCE] App resumed — loading remaining time from DB');
    _ref.read(notificationProvider.notifier).showWarning(
        'Aplikasi dilanjutkan. Waktu dihitung ulang dari database.');
    loadRemainingTimeFromDatabase();
  }

  // ========= GROUP: Finish =========

  // Selesaikan ujian — cancel timer, update session, kirim hasil
  // Set examCompleted = true untuk trigger navigasi di screen via ref.listen
  // Dipanggil oleh: submit_confirmation_dialog, _onTick() (timeout)
  Future<void> finishExam() async {
    if (state.isSubmitting) return;
    debugPrint('=== [Exam] finishExam() dipanggil ===');

    state = state.copyWith(isSubmitting: true, examCompleted: true);

    try {
      await saveRemainingTimeToDatabase();
      await _updateSessionOnExamCompleted();
      _timer?.cancel();
      await ExamService.finishExam(_examId);
      debugPrint('=== [Exam] finishExam() SELESAI ===');
    } catch (e, stackTrace) {
      debugPrint('[Exam] ERROR finishExam: $e');
      debugPrint('[Exam] StackTrace: $stackTrace');
      if (mounted) {
        state = state.copyWith(isSubmitting: false, examCompleted: false);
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
```

- [ ] **Step 3: Verifikasi dart analyze**

```bash
dart analyze lib/screens/student/exam/exam_notifier.dart
```

Expected: `No issues found!`

- [ ] **Step 4: Commit**

```bash
git add lib/screens/student/exam/exam_notifier.dart
git commit -m "feat: tambah ExamState + ExamNotifier + provider (autoDispose.family)"
```

---

## Task 2: Unit tests — ExamState getters

**Files:**
- Create: `test/exam_notifier_test.dart`

- [ ] **Step 1: Buat test file**

Buat file `test/exam_notifier_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:cbt_system/screens/student/exam/exam_notifier.dart';

void main() {
  group('ExamState — default values', () {
    test('default state memiliki nilai awal yang benar', () {
      const state = ExamState();
      expect(state.isLoading, true);
      expect(state.isSubmitting, false);
      expect(state.examCompleted, false);
      expect(state.isWarningTime, false);
      expect(state.currentQuestionIndex, 0);
      expect(state.remainingTime, Duration.zero);
      expect(state.questions, isEmpty);
      expect(state.answers, isEmpty);
      expect(state.examDetails, null);
      expect(state.examSession, null);
    });
  });

  group('ExamState — copyWith', () {
    test('copyWith mempertahankan nilai lama jika parameter tidak diberikan', () {
      const state = ExamState(
        currentQuestionIndex: 3,
        isLoading: false,
        isWarningTime: true,
      );
      final updated = state.copyWith(isSubmitting: true);
      expect(updated.currentQuestionIndex, 3);
      expect(updated.isLoading, false);
      expect(updated.isWarningTime, true);
      expect(updated.isSubmitting, true);
    });

    test('copyWith mengubah currentQuestionIndex dengan benar', () {
      const state = ExamState(currentQuestionIndex: 0);
      final updated = state.copyWith(currentQuestionIndex: 5);
      expect(updated.currentQuestionIndex, 5);
    });

    test('copyWith mengubah answers list dengan benar', () {
      const state = ExamState();
      final newAnswers = [
        {'question_id': 'q1', 'selected_option_id': 'opt1'}
      ];
      final updated = state.copyWith(answers: newAnswers);
      expect(updated.answers.length, 1);
      expect(updated.answers.first['question_id'], 'q1');
    });

    test('copyWith mengubah examCompleted tanpa mempengaruhi field lain', () {
      const state = ExamState(isSubmitting: true, currentQuestionIndex: 2);
      final updated = state.copyWith(examCompleted: true);
      expect(updated.examCompleted, true);
      expect(updated.isSubmitting, true);
      expect(updated.currentQuestionIndex, 2);
    });
  });

  group('ExamState — computed getters', () {
    test('answeredCount mengembalikan jumlah jawaban', () {
      final state = ExamState(answers: [
        {'question_id': 'q1', 'selected_option_id': 'o1'},
        {'question_id': 'q2', 'selected_option_id': 'o2'},
      ]);
      expect(state.answeredCount, 2);
    });

    test('unansweredCount = questions.length - answeredCount', () {
      final state = ExamState(
        questions: [
          {'id': 'q1'},
          {'id': 'q2'},
          {'id': 'q3'},
        ],
        answers: [
          {'question_id': 'q1', 'selected_option_id': 'o1'},
        ],
      );
      expect(state.unansweredCount, 2);
    });

    test('answeredCount = 0 jika answers kosong', () {
      const state = ExamState();
      expect(state.answeredCount, 0);
    });

    test('examTitle mengembalikan null jika examDetails null', () {
      const state = ExamState();
      expect(state.examTitle, null);
    });

    test('examTitle mengembalikan title dari examDetails', () {
      final state = ExamState(examDetails: {'title': 'Ujian Matematika'});
      expect(state.examTitle, 'Ujian Matematika');
    });
  });

  group('ExamState — formattedTime getter', () {
    test('format MM:SS untuk waktu kurang dari 1 jam', () {
      final state = ExamState(remainingTime: const Duration(minutes: 45, seconds: 30));
      expect(state.formattedTime, '45:30');
    });

    test('format MM:SS dengan padding nol untuk detik < 10', () {
      final state = ExamState(remainingTime: const Duration(minutes: 5, seconds: 7));
      expect(state.formattedTime, '05:07');
    });

    test('format HH:MM:SS untuk waktu >= 1 jam', () {
      final state = ExamState(remainingTime: const Duration(hours: 1, minutes: 30, seconds: 0));
      expect(state.formattedTime, '01:30:00');
    });

    test('format HH:MM:SS dengan padding untuk jam < 10', () {
      final state = ExamState(remainingTime: const Duration(hours: 2, minutes: 5, seconds: 9));
      expect(state.formattedTime, '02:05:09');
    });

    test('format 00:00 untuk Duration.zero', () {
      const state = ExamState();
      expect(state.formattedTime, '00:00');
    });
  });
}
```

- [ ] **Step 2: Jalankan tests — semua harus pass**

```bash
flutter test test/exam_notifier_test.dart --reporter expanded
```

Expected output:
```
00:xx +15: All tests passed!
```

Jika ada yang fail, cek nama package di `pubspec.yaml` (field `name:` harus `cbt_system`).

- [ ] **Step 3: Commit**

```bash
git add test/exam_notifier_test.dart
git commit -m "test: tambah 15 unit test ExamState (getters, copyWith, formattedTime)"
```

---

## Task 3: Buat exam_header_section.dart

**Files:**
- Create: `lib/screens/student/exam/sections/exam_header_section.dart`

- [ ] **Step 1: Buat exam_header_section.dart**

Buat file `lib/screens/student/exam/sections/exam_header_section.dart`:

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : exam_header_section.dart
// SECTION: Exam Header (AppBar bottom)
// Fungsi : Menampilkan timer badge (normal/warning) + "Soal X/Y"
// State  : ExamState via examProvider(examId)
// Methods: (read-only)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../exam_notifier.dart';

class ExamHeaderSection extends ConsumerWidget {
  final String examId;

  const ExamHeaderSection({super.key, required this.examId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examProvider(examId));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          // Timer badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: state.isWarningTime
                  ? AppTheme.accentYellowOrange
                  : AppTheme.pureWhite.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.timer,
                  size: 16,
                  color: state.isWarningTime
                      ? AppTheme.navyDarkGray
                      : AppTheme.pureWhite,
                ),
                const SizedBox(width: 4),
                Text(
                  state.formattedTime,
                  style: TextStyle(
                    color: state.isWarningTime
                        ? AppTheme.navyDarkGray
                        : AppTheme.pureWhite,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),

          const Spacer(),

          // Soal X/Y
          Text(
            'Soal ${state.currentQuestionIndex + 1}/${state.questions.length}',
            style: const TextStyle(
              color: AppTheme.pureWhite,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 2: Verifikasi dart analyze**

```bash
dart analyze lib/screens/student/exam/sections/exam_header_section.dart
```

Expected: `No issues found!`

- [ ] **Step 3: Commit**

```bash
git add lib/screens/student/exam/sections/exam_header_section.dart
git commit -m "feat: tambah ExamHeaderSection (timer badge + progress soal)"
```

---

## Task 4: Buat mc_question_card.dart

**Files:**
- Create: `lib/screens/student/exam/sections/question_card/mc_question_card.dart`

- [ ] **Step 1: Buat mc_question_card.dart**

Buat file `lib/screens/student/exam/sections/question_card/mc_question_card.dart`:

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : mc_question_card.dart
// SECTION: Multiple Choice Question Card
// Fungsi : Menampilkan soal MC + option cards (A/B/C/D)
// State  : ExamState via examProvider(examId)
// Methods: selectOption()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../theme/app_theme.dart';
import '../../exam_notifier.dart';

class MCQuestionCard extends ConsumerWidget {
  final String examId;
  final int questionIndex;

  const MCQuestionCard({
    super.key,
    required this.examId,
    required this.questionIndex,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examProvider(examId));
    final notifier = ref.read(examProvider(examId).notifier);

    if (questionIndex >= state.questions.length) {
      return const SizedBox.shrink();
    }

    final question = state.questions[questionIndex];
    final options = List<Map<String, dynamic>>.from(question['options'] as List);
    final questionId = question['id'] as String;

    final selectedOptionId = state.answers
        .where((a) => a['question_id'] == questionId)
        .map((a) => a['selected_option_id'] as String?)
        .firstOrNull;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Question header card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.materialBlack.withValues(alpha: 0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Soal ${questionIndex + 1}',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: AppTheme.primaryBlue,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 12),
                Text(
                  question['question_text'] as String? ?? 'Teks soal tidak tersedia',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        height: 1.5,
                      ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Option cards
          ...options.asMap().entries.map((entry) {
            final idx = entry.key;
            final option = entry.value;
            final optionId = option['id'] as String;
            final isSelected = selectedOptionId == optionId;

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: GestureDetector(
                onTap: () => notifier.selectOption(questionId, optionId),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? Theme.of(context).colorScheme.primary.withOpacity(0.1)
                        : Theme.of(context).colorScheme.surfaceContainer,
                    border: Border.all(
                      color: isSelected
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context)
                              .colorScheme
                              .outline
                              .withOpacity(0.3),
                      width: isSelected ? 2 : 1,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.materialBlack.withValues(alpha: 0.05),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      // Option indicator (A/B/C/D)
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context).colorScheme.outline,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            String.fromCharCode(65 + idx), // A, B, C, D
                            style: TextStyle(
                              color: isSelected
                                  ? Theme.of(context).colorScheme.onPrimary
                                  : Theme.of(context).colorScheme.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      // Option text
                      Expanded(
                        child: Text(
                          option['option_text'] as String? ?? 'Opsi tidak tersedia',
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                color: isSelected
                                    ? Theme.of(context).colorScheme.primary
                                    : Theme.of(context).colorScheme.onSurface,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                        ),
                      ),
                      // Check icon jika terpilih
                      if (isSelected)
                        Icon(
                          Icons.check_circle,
                          color: Theme.of(context).colorScheme.primary,
                          size: 24,
                        ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
```

- [ ] **Step 2: Verifikasi dart analyze**

```bash
dart analyze lib/screens/student/exam/sections/question_card/mc_question_card.dart
```

Expected: `No issues found!`

- [ ] **Step 3: Commit**

```bash
git add lib/screens/student/exam/sections/question_card/mc_question_card.dart
git commit -m "feat: tambah MCQuestionCard"
```

---

## Task 5: Buat essay_question_card.dart

**Files:**
- Create: `lib/screens/student/exam/sections/question_card/essay_question_card.dart`

- [ ] **Step 1: Buat essay_question_card.dart**

Buat file `lib/screens/student/exam/sections/question_card/essay_question_card.dart`:

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : essay_question_card.dart
// SECTION: Essay Question Card
// Fungsi : Menampilkan soal essay + badge + TextFormField auto-save
// State  : ExamState via examProvider(examId)
// Methods: saveEssayAnswer()
// Note   : TextEditingController berasal dari screen (lifecycle terikat screen)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../theme/app_theme.dart';
import '../../exam_notifier.dart';

class EssayQuestionCard extends ConsumerWidget {
  final String examId;
  final int questionIndex;
  final TextEditingController controller;

  const EssayQuestionCard({
    super.key,
    required this.examId,
    required this.questionIndex,
    required this.controller,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examProvider(examId));
    final notifier = ref.read(examProvider(examId).notifier);

    if (questionIndex >= state.questions.length) {
      return const SizedBox.shrink();
    }

    final question = state.questions[questionIndex];
    final questionId = question['id'].toString();

    // Inisialisasi controller dari state (jawaban yang sudah ada)
    final existingAnswer = state.answers
        .where((a) => a['question_id'] == questionId)
        .map((a) => a['answer_text'] as String?)
        .firstOrNull;
    if (existingAnswer != null && controller.text.isEmpty) {
      controller.text = existingAnswer;
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Question header card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.materialBlack.withValues(alpha: 0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Soal ${questionIndex + 1}',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: AppTheme.primaryBlue,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.orange.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'Essay',
                        style: TextStyle(
                          color: Colors.orange[700],
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  question['question_text'] as String? ?? 'Teks soal tidak tersedia',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        height: 1.5,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Poin: ${question['points'] ?? 1}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Essay answer input
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainer,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Theme.of(context)
                    .colorScheme
                    .outline
                    .withValues(alpha: 0.3),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Jawaban Essay Anda:',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: controller,
                  decoration: InputDecoration(
                    hintText: 'Tulis jawaban Anda di sini...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    filled: true,
                    fillColor: Theme.of(context).colorScheme.surface,
                  ),
                  maxLines: 8,
                  onChanged: (value) =>
                      notifier.saveEssayAnswer(questionId, value),
                ),
                const SizedBox(height: 8),
                Text(
                  'Jawaban akan disimpan secara otomatis',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color:
                            Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 2: Verifikasi dart analyze**

```bash
dart analyze lib/screens/student/exam/sections/question_card/essay_question_card.dart
```

Expected: `No issues found!`

- [ ] **Step 3: Commit**

```bash
git add lib/screens/student/exam/sections/question_card/essay_question_card.dart
git commit -m "feat: tambah EssayQuestionCard"
```

---

## Task 6: Buat question_card_section.dart

**Files:**
- Create: `lib/screens/student/exam/sections/question_card/question_card_section.dart`

- [ ] **Step 1: Buat question_card_section.dart**

Buat file `lib/screens/student/exam/sections/question_card/question_card_section.dart`:

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : question_card_section.dart
// SECTION: Question Card Dispatcher
// Fungsi : Memilih MCQuestionCard atau EssayQuestionCard
//          berdasarkan question_type
// State  : ExamState via examProvider(examId)
// Note   : essayController null untuk soal MC
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../exam_notifier.dart';
import 'mc_question_card.dart';
import 'essay_question_card.dart';

class QuestionCardSection extends ConsumerWidget {
  final String examId;
  final int questionIndex;
  final TextEditingController? essayController;

  const QuestionCardSection({
    super.key,
    required this.examId,
    required this.questionIndex,
    this.essayController,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examProvider(examId));

    if (questionIndex >= state.questions.length) {
      return const SizedBox.shrink();
    }

    final question = state.questions[questionIndex];
    final questionType = question['question_type'] as String?;

    if (questionType == 'Essay') {
      return EssayQuestionCard(
        examId: examId,
        questionIndex: questionIndex,
        controller: essayController!,
      );
    }

    return MCQuestionCard(
      examId: examId,
      questionIndex: questionIndex,
    );
  }
}
```

- [ ] **Step 2: Verifikasi dart analyze**

```bash
dart analyze lib/screens/student/exam/sections/question_card/question_card_section.dart
```

Expected: `No issues found!`

- [ ] **Step 3: Commit**

```bash
git add lib/screens/student/exam/sections/question_card/question_card_section.dart
git commit -m "feat: tambah QuestionCardSection (dispatcher MC/Essay)"
```

---

## Task 7: Buat navigation_buttons_section.dart

**Files:**
- Create: `lib/screens/student/exam/sections/navigation_buttons_section.dart`

- [ ] **Step 1: Buat navigation_buttons_section.dart**

Buat file `lib/screens/student/exam/sections/navigation_buttons_section.dart`:

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : navigation_buttons_section.dart
// SECTION: Navigation Buttons (bottom row)
// Fungsi : Tombol Sebelumnya / Selanjutnya / Kumpulkan
// State  : ExamState via examProvider(examId)
// Methods: navigateToQuestion()
// Note   : onShowSubmitConfirmation dipanggil dari screen untuk dialog
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../exam_notifier.dart';

class NavigationButtonsSection extends ConsumerWidget {
  final String examId;
  final VoidCallback onShowSubmitConfirmation;

  const NavigationButtonsSection({
    super.key,
    required this.examId,
    required this.onShowSubmitConfirmation,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examProvider(examId));
    final notifier = ref.read(examProvider(examId).notifier);

    final isFirst = state.currentQuestionIndex == 0;
    final isLast = state.currentQuestionIndex == state.questions.length - 1;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: AppTheme.black12,
            blurRadius: 4,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Tombol Sebelumnya
          Expanded(
            child: ElevatedButton(
              onPressed: isFirst
                  ? null
                  : () => notifier
                      .navigateToQuestion(state.currentQuestionIndex - 1),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.navyDarkGray,
                foregroundColor: AppTheme.pureWhite,
              ),
              child: const Text('Sebelumnya'),
            ),
          ),

          const SizedBox(width: 16),

          // Tombol Selanjutnya / Kumpulkan
          Expanded(
            child: ElevatedButton(
              onPressed: isLast
                  ? onShowSubmitConfirmation
                  : () => notifier
                      .navigateToQuestion(state.currentQuestionIndex + 1),
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    isLast ? AppTheme.materialGreen : AppTheme.primaryBlue,
                foregroundColor: AppTheme.pureWhite,
              ),
              child: Text(isLast ? 'Kumpulkan' : 'Selanjutnya'),
            ),
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 2: Verifikasi dart analyze**

```bash
dart analyze lib/screens/student/exam/sections/navigation_buttons_section.dart
```

Expected: `No issues found!`

- [ ] **Step 3: Commit**

```bash
git add lib/screens/student/exam/sections/navigation_buttons_section.dart
git commit -m "feat: tambah NavigationButtonsSection"
```

---

## Task 8: Buat dialog files (3 file)

**Files:**
- Create: `lib/screens/student/exam/sections/question_card/dialogs/submit_confirmation_dialog.dart`
- Create: `lib/screens/student/exam/sections/question_card/dialogs/question_navigator_dialog.dart`
- Create: `lib/screens/student/exam/sections/question_card/dialogs/keyboard_shortcuts_dialog.dart`

- [ ] **Step 1: Buat submit_confirmation_dialog.dart**

Buat file `lib/screens/student/exam/sections/question_card/dialogs/submit_confirmation_dialog.dart`:

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : submit_confirmation_dialog.dart
// Fungsi : Dialog konfirmasi kumpulkan ujian
//          Menampilkan jumlah soal yang belum dijawab
// Methods: showSubmitConfirmationDialog()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../../theme/app_theme.dart';
import '../../../exam_notifier.dart';

void showSubmitConfirmationDialog(
  BuildContext context,
  WidgetRef ref,
  String examId,
) {
  final state = ref.read(examProvider(examId));
  final unansweredCount = state.unansweredCount;

  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      title: const Text('Kumpulkan Ujian'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (unansweredCount > 0) ...[
            Text(
              'Anda memiliki $unansweredCount soal yang belum dijawab.',
              style: const TextStyle(
                color: AppTheme.materialRed,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            const Text('Apakah Anda yakin ingin mengumpulkan ujian?'),
          ] else ...[
            const Text(
                'Semua soal telah dijawab. Apakah Anda yakin ingin mengumpulkan ujian?'),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(ctx);
            ref.read(examProvider(examId).notifier).finishExam();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryBlue,
            foregroundColor: AppTheme.pureWhite,
          ),
          child: const Text('Kumpulkan'),
        ),
      ],
    ),
  );
}
```

- [ ] **Step 2: Buat question_navigator_dialog.dart**

Buat file `lib/screens/student/exam/sections/question_card/dialogs/question_navigator_dialog.dart`:

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : question_navigator_dialog.dart
// Fungsi : Dialog grid navigasi soal
//          Biru = soal saat ini, Hijau = sudah dijawab, Abu = belum
// Methods: showQuestionNavigatorDialog()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../../theme/app_theme.dart';
import '../../../exam_notifier.dart';

void showQuestionNavigatorDialog(
  BuildContext context,
  WidgetRef ref,
  String examId,
) {
  final state = ref.read(examProvider(examId));

  showDialog(
    context: context,
    builder: (ctx) => Dialog(
      child: Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Navigasi Soal',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List.generate(state.questions.length, (index) {
                final question = state.questions[index];
                final hasAnswer = state.answers
                    .any((a) => a['question_id'] == question['id']);
                final isCurrent = index == state.currentQuestionIndex;

                return InkWell(
                  onTap: () {
                    Navigator.pop(ctx);
                    ref
                        .read(examProvider(examId).notifier)
                        .navigateToQuestion(index);
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: isCurrent
                          ? AppTheme.primaryBlue
                          : hasAnswer
                              ? AppTheme.materialGreen
                              : Theme.of(context).scaffoldBackgroundColor,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isCurrent
                            ? AppTheme.primaryBlue
                            : hasAnswer
                                ? AppTheme.materialGreen
                                : Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withValues(alpha: 0.5),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        '${index + 1}',
                        style: TextStyle(
                          color: isCurrent || hasAnswer
                              ? AppTheme.pureWhite
                              : Theme.of(context).colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup'),
            ),
          ],
        ),
      ),
    ),
  );
}
```

- [ ] **Step 3: Buat keyboard_shortcuts_dialog.dart**

Buat file `lib/screens/student/exam/sections/question_card/dialogs/keyboard_shortcuts_dialog.dart`:

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : keyboard_shortcuts_dialog.dart
// Fungsi : Dialog info shortcut keyboard
// Methods: showKeyboardShortcutsDialog()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import '../../../../../../theme/app_theme.dart';

void showKeyboardShortcutsDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.keyboard, color: AppTheme.primaryBlue),
          SizedBox(width: 8),
          Text('Shortcut Keyboard'),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Navigasi:',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          _buildShortcutItem(context, '← →', 'Soal sebelumnya/selanjutnya'),
          _buildShortcutItem(context, '↑ ↓', 'Buka/tutup grid soal'),
          _buildShortcutItem(
              context, 'Enter/Space', 'Kumpulkan ujian (soal terakhir)'),
          const SizedBox(height: 16),
          const Text('Tips:', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text('• Tombol navigasi disabled saat loading'),
          const Text('• Auto-save setiap jawaban'),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Mengerti'),
        ),
      ],
    ),
  );
}

Widget _buildShortcutItem(BuildContext context, String keys, String description) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.3),
            ),
          ),
          child: Text(
            keys,
            style: const TextStyle(
              fontFamily: 'monospace',
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(description, style: const TextStyle(fontSize: 14)),
      ],
    ),
  );
}
```

- [ ] **Step 4: Verifikasi dart analyze semua dialog**

```bash
dart analyze lib/screens/student/exam/sections/question_card/dialogs/
```

Expected: `No issues found!`

- [ ] **Step 5: Commit**

```bash
git add lib/screens/student/exam/sections/question_card/dialogs/
git commit -m "feat: tambah 3 dialog (submit confirmation, question navigator, keyboard shortcuts)"
```

---

## Task 9: Buat exam_screen.dart

**Files:**
- Create: `lib/screens/student/exam/exam_screen.dart`

- [ ] **Step 1: Buat exam_screen.dart**

Buat file `lib/screens/student/exam/exam_screen.dart`:

```dart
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
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pageController.dispose();
    _focusNode.dispose();
    for (final controller in _essayControllers.values) {
      controller.dispose();
    }
    _essayControllers.clear();

    // Simpan waktu + update session saat dispose
    final notifier = ref.read(examProvider(widget.examId).notifier);
    notifier.saveRemainingTimeToDatabase();
    notifier.updateSessionOnPageExit();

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
        context.go('/student/exam/${widget.examId}/result');
      }
    });

    final state = ref.watch(examProvider(widget.examId));

    if (state.isLoading) {
      return _buildLoadingState();
    }

    if (state.questions.isEmpty) {
      return _buildEmptyState();
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: KeyboardListener(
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
                    TextEditingController? essayController;
                    if (index < state.questions.length) {
                      final questionId =
                          state.questions[index]['id'].toString();
                      _essayControllers.putIfAbsent(
                        questionId,
                        () => TextEditingController(),
                      );
                      essayController = _essayControllers[questionId];
                    }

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
```

- [ ] **Step 2: Verifikasi dart analyze seluruh folder exam/**

```bash
dart analyze lib/screens/student/exam/
```

Expected: `No issues found!`

- [ ] **Step 3: Commit**

```bash
git add lib/screens/student/exam/exam_screen.dart
git commit -m "feat: tambah ExamScreen baru (ConsumerStatefulWidget) — Fase 3 selesai"
```

---

## Task 10: Update router + hapus file lama

**Files:**
- Modify: `lib/app_router.dart` (line 9)
- Delete: `lib/screens/student/exam_screen.dart`

- [ ] **Step 1: Update import di app_router.dart**

Di `lib/app_router.dart` baris 9, ganti:

```dart
import 'screens/student/exam_screen.dart';
```

menjadi:

```dart
import 'screens/student/exam/exam_screen.dart';
```

Tidak ada perubahan lain — nama class `ExamScreen` dan constructor `ExamScreen(examId: examId)` tetap sama.

- [ ] **Step 2: Verifikasi dart analyze app_router**

```bash
dart analyze lib/app_router.dart
```

Expected: `No issues found!`

- [ ] **Step 3: Verifikasi dart analyze seluruh project**

```bash
dart analyze lib/
```

Expected: `No issues found!` (atau tidak ada issue baru dari refactor ini)

- [ ] **Step 4: Hapus file lama**

```bash
git rm lib/screens/student/exam_screen.dart
```

- [ ] **Step 5: Verifikasi dart analyze setelah hapus file lama**

```bash
dart analyze lib/
```

Expected: `No issues found!`

- [ ] **Step 6: Jalankan semua tests**

```bash
flutter test test/exam_notifier_test.dart --reporter expanded
```

Expected:
```
00:xx +15: All tests passed!
```

- [ ] **Step 7: Commit**

```bash
git add lib/app_router.dart
git commit -m "refactor: pindah ExamScreen ke folder exam/, update router, hapus file lama"
```

---

## Task 11: Dokumentasi + blueprint update + PR

**Files:**
- Create: `docs/Fitur/Student/exam_screen_refactor_design.md`
- Modify: `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`

- [ ] **Step 1: Pastikan folder docs/Fitur/Student/ ada**

```bash
ls docs/Fitur/Student/
```

Jika belum ada:

```bash
mkdir -p docs/Fitur/Student
```

- [ ] **Step 2: Buat feature doc**

Buat file `docs/Fitur/Student/exam_screen_refactor_design.md`:

```markdown
# ExamScreen Refactor Design

**Tanggal:** 2026-03-30
**Blueprint:** `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`

## Ringkasan

Refactor `lib/screens/student/exam_screen.dart` (~1250 baris, setState-based)
ke folder `lib/screens/student/exam/` dengan Riverpod StateNotifier.

## Struktur

```
lib/screens/student/exam/
├── exam_screen.dart
├── exam_notifier.dart
└── sections/
    ├── exam_header_section.dart
    ├── navigation_buttons_section.dart
    └── question_card/
        ├── question_card_section.dart
        ├── mc_question_card.dart
        ├── essay_question_card.dart
        └── dialogs/
            ├── submit_confirmation_dialog.dart
            ├── question_navigator_dialog.dart
            └── keyboard_shortcuts_dialog.dart
```

## Keputusan Desain

- **Family provider** — `examProvider(examId)` karena examId datang dari parameter navigasi
- **Timer di Notifier** — `_timer` (private field) di ExamNotifier, dispose otomatis via autoDispose
- **ref.listen di screen** — sinkronisasi PageController ke state.currentQuestionIndex dan trigger navigasi saat examCompleted = true
- **TextEditingController di screen** — UI object, lifecycle terikat screen, diteruskan via constructor ke EssayQuestionCard (pengecualian Rule #3 yang diizinkan)
- **Dialogs sebagai function** — `showSubmitConfirmationDialog()`, `showQuestionNavigatorDialog()`, `showKeyboardShortcutsDialog()` dipanggil dari screen sebagai private method

## Tests

15 unit tests di `test/exam_notifier_test.dart`:
- ExamState default values — 1 test
- ExamState copyWith — 4 tests
- Computed getters (answeredCount, unansweredCount, examTitle) — 5 tests
- formattedTime getter — 5 tests
```

- [ ] **Step 3: Update tabel riwayat di refactoring-screen-blueprint.md**

Di `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`, cari baris:

```
| 2026-03-30 | ExamResultScreen | Student | `docs/Fitur/Student/exam_result_refactor_design.md` |
```

Tambahkan setelah baris tersebut:

```
| 2026-03-30 | ExamScreen | Student | `docs/Fitur/Student/exam_screen_refactor_design.md` |
```

- [ ] **Step 4: Verifikasi final**

```bash
dart analyze lib/
flutter test test/exam_notifier_test.dart --reporter expanded
```

Expected: no issues, 15 tests passed.

- [ ] **Step 5: Commit dokumentasi**

```bash
git add docs/Fitur/Student/exam_screen_refactor_design.md
git add docs/superpowers/Blueprints/refactoring-screen-blueprint.md
git commit -m "docs: tambah feature doc dan update blueprint history untuk ExamScreen refactor"
```

- [ ] **Step 6: Push branch dan buat PR**

```bash
git push -u origin refactor/exam-screen
```

Buat Pull Request ke `master` dengan judul:
`refactor: ExamScreen — folder exam/ + Riverpod StateNotifier + Timer di Notifier`

Body PR:
```
## Summary
- Pindah `exam_screen.dart` (~1250 baris, setState) ke folder `exam/`
- State dikelola via `ExamNotifier` (autoDispose.family, key: examId)
- Timer countdown dipindah ke Notifier (private `_timer`, cancel via dispose)
- PageController disinkronkan ke state via `ref.listen`
- 2 tipe soal (MC + Essay) dipisah ke file terpisah
- 3 dialog diekstrak ke file terpisah
- 15 unit tests ditambahkan

## Test Plan
- [ ] `flutter test test/exam_notifier_test.dart` — 15 tests pass
- [ ] `dart analyze lib/` — no issues
- [ ] Test manual: buka ujian, jawab MC (auto-advance), jawab Essay (auto-save), navigasi soal via grid, kumpulkan ujian → redirect ke hasil
- [ ] Test: app di-background saat ujian → warning muncul, waktu tersimpan
- [ ] Test: waktu habis → ujian auto-submit
```

---

## Checklist Selesai

```
□ dart analyze lib/ tanpa error atau warning baru
□ 15 unit tests pass
□ Semua fitur screen lama berjalan di screen baru:
  □ Loading indicator (biru) muncul saat load
  □ Data ujian termuat (judul, soal, pilihan ganda)
  □ Timer countdown berjalan dengan benar
  □ Timer badge berubah warna saat < 25% sisa waktu
  □ Soal MC: pilih opsi → tersimpan + auto-advance 500ms
  □ Soal Essay: ketik → auto-save ke DB
  □ Navigasi Sebelumnya/Selanjutnya via tombol
  □ Navigasi via grid dialog (FAB + AppBar icon)
  □ Keyboard shortcuts: ← → navigasi
  □ Submit confirmation dialog menampilkan jumlah soal belum dijawab
  □ Kumpulkan → redirect ke /student/exam/:id/result
  □ Waktu habis → auto-submit tanpa konfirmasi
  □ App di-background → warning notification + simpan waktu
  □ App di-resume → warning notification + load waktu dari DB
□ File lama lib/screens/student/exam_screen.dart sudah dihapus
□ Route mengarah ke lib/screens/student/exam/exam_screen.dart
□ docs/Fitur/Student/exam_screen_refactor_design.md sudah dibuat
□ Tabel riwayat di refactoring-screen-blueprint.md sudah diupdate
□ PR sudah dibuat dan siap merge ke master
```
