# StudentAnswerReview Refactor Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Refactor `lib/screens/student/student_answer_review.dart` (975 baris, satu file monolitik) menjadi struktur folder `answer_review/` dengan notifier, sections, dan dialog terpisah — mengikuti refactoring-screen-blueprint.

**Architecture:** State dan business logic (termasuk logika correctness essay/MC) dipindah ke `AnswerReviewNotifier` dengan provider `.autoDispose.family`. Section widgets mengakses state via provider langsung (bukan prop drilling). Screen menjadi thin wrapper yang hanya memegang `PageController` dan men-dispatch ke sections.

**Tech Stack:** Flutter, Riverpod (`StateNotifierProvider.autoDispose.family`), GoRouter, `ExamService`, `ResponsiveLayoutWrapper`

**Spec:** `docs/superpowers/specs/2026-04-08-student-answer-review-refactor-design.md`
**Blueprint:** `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`
**Branch:** `refactor/student-answer-review`

---

## File Map

| Status | File | Tanggung Jawab |
|---|---|---|
| CREATE | `lib/screens/student/answer_review/answer_review_notifier.dart` | State + Notifier + Provider |
| CREATE | `lib/screens/student/answer_review/answer_review_screen.dart` | Scaffold, AppBar, PageController, dispatch ke sections |
| CREATE | `lib/screens/student/answer_review/sections/progress_bar_section.dart` | LinearProgressIndicator + label soal |
| CREATE | `lib/screens/student/answer_review/sections/navigation_buttons_section.dart` | Prev / Next / Selesai buttons |
| CREATE | `lib/screens/student/answer_review/sections/question_card/question_card_section.dart` | Dispatcher MC vs Essay |
| CREATE | `lib/screens/student/answer_review/sections/question_card/mc_question_card.dart` | MC card + option cards + color logic |
| CREATE | `lib/screens/student/answer_review/sections/question_card/essay_question_card.dart` | Essay card + student answer + keyword chips |
| CREATE | `lib/screens/student/answer_review/sections/question_card/dialogs/question_navigator_dialog.dart` | Grid navigasi soal |
| CREATE | `test/answer_review_notifier_test.dart` | Unit test untuk State dan pure methods |
| MODIFY | `lib/app_router.dart` | Ganti import ke file baru |
| DELETE | `lib/screens/student/student_answer_review.dart` | File lama dihapus |

---

## Task 1: Buat Folder Struktur + answer_review_notifier.dart

**Files:**
- Create: `lib/screens/student/answer_review/answer_review_notifier.dart`
- Create: `lib/screens/student/answer_review/sections/` (folder)
- Create: `lib/screens/student/answer_review/sections/question_card/` (folder)
- Create: `lib/screens/student/answer_review/sections/question_card/dialogs/` (folder)

- [ ] **Step 1: Buat folder struktur**

```bash
mkdir -p "lib/screens/student/answer_review/sections/question_card/dialogs"
```

- [ ] **Step 2: Buat `answer_review_notifier.dart`**

Buat file `lib/screens/student/answer_review/answer_review_notifier.dart` dengan konten:

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : answer_review_notifier.dart
// Fungsi : State management dan business logic untuk AnswerReview
// Provider: answerReviewProvider (autoDispose.family — key: resultId)
// ══════════════════════════════════════════════════════════════

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/exam_service.dart';

// ─────────────────────────────────────────
// State
// ─────────────────────────────────────────

class AnswerReviewState {
  final Map<String, dynamic>? result;
  final Map<String, dynamic>? examDetails;
  final List<Map<String, dynamic>> questions;
  final List<Map<String, dynamic>> studentAnswers;
  final int currentQuestionIndex;
  final bool isLoading;
  final String? errorMessage;

  const AnswerReviewState({
    this.result,
    this.examDetails,
    this.questions = const [],
    this.studentAnswers = const [],
    this.currentQuestionIndex = 0,
    this.isLoading = true,
    this.errorMessage,
  });

  // Computed getter — lookup jawaban siswa untuk soal tertentu
  Map<String, dynamic>? getStudentAnswer(String questionId) {
    try {
      return studentAnswers.firstWhere((a) => a['question_id'] == questionId);
    } catch (_) {
      return null;
    }
  }

  AnswerReviewState copyWith({
    Map<String, dynamic>? result,
    Map<String, dynamic>? examDetails,
    List<Map<String, dynamic>>? questions,
    List<Map<String, dynamic>>? studentAnswers,
    int? currentQuestionIndex,
    bool? isLoading,
    String? errorMessage, // null-passthrough: null = hapus error (INTENTIONAL)
  }) {
    return AnswerReviewState(
      result: result ?? this.result,
      examDetails: examDetails ?? this.examDetails,
      questions: questions ?? this.questions,
      studentAnswers: studentAnswers ?? this.studentAnswers,
      currentQuestionIndex: currentQuestionIndex ?? this.currentQuestionIndex,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage, // intentional null-passthrough
    );
  }
}

// ─────────────────────────────────────────
// Notifier
// ─────────────────────────────────────────

class AnswerReviewNotifier extends StateNotifier<AnswerReviewState> {
  final Ref _ref;
  final String _resultId;

  AnswerReviewNotifier(this._ref, this._resultId) : super(const AnswerReviewState()) {
    loadReviewData();
  }

  // ========= GROUP: Inisialisasi =========

  // Memuat data review: result, exam details, student answers
  // Validasi apakah review sudah tersedia (setelah end_time atau exam Inactive)
  // Dipanggil otomatis saat notifier dibuat
  Future<void> loadReviewData() async {
    debugPrint('=== [AnswerReview] loadReviewData() dipanggil ===');
    state = state.copyWith(isLoading: true);

    try {
      final result = await ExamService.getExamResultById(_resultId);

      if (result == null) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'Hasil ujian tidak ditemukan',
        );
        return;
      }

      final endTime = DateTime.parse(result['exams']['end_time']);
      final examStatus = result['exams']['status'] ?? 'Active';
      final isReviewAvailable =
          DateTime.now().isAfter(endTime) || examStatus == 'Inactive';

      if (!isReviewAvailable) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'Review tersedia setelah ujian berakhir',
        );
        return;
      }

      debugPrint('[AnswerReview] Result dimuat: ${result['exams']['title']}');

      final examDetails =
          await ExamService.getExamDetails(result['exam_id'].toString());
      final answers =
          await ExamService.getStudentAnswers(result['exam_id'].toString());

      final questions = (examDetails['questions'] as List)
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      debugPrint('[AnswerReview] ${answers.length} jawaban dimuat');

      state = state.copyWith(
        result: result,
        examDetails: examDetails,
        questions: questions,
        studentAnswers: answers,
        isLoading: false,
        errorMessage: null,
      );

      debugPrint('=== [AnswerReview] loadReviewData() SELESAI ===');
    } catch (e, stackTrace) {
      debugPrint('[AnswerReview] ERROR loadReviewData: $e');
      debugPrint('[AnswerReview] StackTrace: $stackTrace');
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  // ========= GROUP: Navigasi =========

  // Pindah ke soal berdasarkan index
  // Dipanggil oleh: navigation_buttons_section.dart, question_navigator_dialog.dart
  void goToQuestion(int index) {
    if (index < 0 || index >= state.questions.length) return;
    state = state.copyWith(currentQuestionIndex: index);
  }

  // ========= GROUP: Logic (Static) =========

  // Cek apakah jawaban siswa benar (MC atau Essay)
  // Dipanggil oleh: question_card_section.dart, question_navigator_dialog.dart
  static bool isStudentAnswerCorrect(
    Map<String, dynamic>? answer,
    Map<String, dynamic> question,
  ) {
    if (answer == null) return false;

    if (question['question_type'] == 'MultipleChoice') {
      final selectedOptionId = answer['selected_option_id'];
      final options = question['options'] as List;
      try {
        final selectedOption =
            options.firstWhere((opt) => opt['id'] == selectedOptionId);
        return selectedOption['is_correct'] == true;
      } catch (_) {
        return false;
      }
    }

    return isEssayAnswerCorrect(answer, question);
  }

  // Cek apakah jawaban essay benar berdasarkan keyword threshold 50%
  // Dipanggil oleh: essay_question_card.dart, isStudentAnswerCorrect()
  static bool isEssayAnswerCorrect(
    Map<String, dynamic>? answer,
    Map<String, dynamic> question,
  ) {
    if (answer == null) return false;

    final studentText = (answer['answer_text'] as String? ?? '').toLowerCase();
    if (studentText.isEmpty) return false;

    final keywords = <String>[];
    final options = question['options'] as List?;
    if (options != null) {
      for (final o in options) {
        final optionText = o['option_text'];
        if (optionText != null) keywords.addAll(parseKeywords(optionText));
      }
    }

    if (keywords.isEmpty) return false;

    int matchCount = 0;
    for (final keyword in keywords) {
      if (studentText.contains(keyword.toLowerCase())) matchCount++;
    }

    return matchCount >= (keywords.length * 0.5).ceil();
  }

  // Parse JSON array atau plain text menjadi list keyword
  // Format: ["keyword1", "keyword2"] atau plain string
  // Dipanggil oleh: isEssayAnswerCorrect(), essay_question_card.dart
  static List<String> parseKeywords(dynamic optionText) {
    if (optionText == null || optionText.toString().isEmpty) return [];

    final text = optionText.toString().trim();
    try {
      final decoded = jsonDecode(text);
      if (decoded is List) return decoded.map((e) => e.toString()).toList();
    } catch (_) {}

    return [text];
  }
}

// ─────────────────────────────────────────
// Provider
// ─────────────────────────────────────────

final answerReviewProvider = StateNotifierProvider.autoDispose
    .family<AnswerReviewNotifier, AnswerReviewState, String>(
  (ref, resultId) => AnswerReviewNotifier(ref, resultId),
);
```

- [ ] **Step 3: Verifikasi**

```bash
dart analyze lib/screens/student/answer_review/answer_review_notifier.dart
```

Expected: No issues found.

- [ ] **Step 4: Commit**

```bash
git add lib/screens/student/answer_review/answer_review_notifier.dart
git commit -m "feat: tambah AnswerReviewNotifier (Fase 1 — state + logic)"
```

---

## Task 2: Unit Test untuk AnswerReviewState dan Pure Methods

**Files:**
- Create: `test/answer_review_notifier_test.dart`

- [ ] **Step 1: Buat file test**

Buat file `test/answer_review_notifier_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:cbt_system/screens/student/answer_review/answer_review_notifier.dart';

void main() {
  // ─── AnswerReviewState: default values ───

  group('AnswerReviewState — default values', () {
    test('default state memiliki nilai awal yang benar', () {
      const state = AnswerReviewState();
      expect(state.isLoading, true);
      expect(state.currentQuestionIndex, 0);
      expect(state.questions, isEmpty);
      expect(state.studentAnswers, isEmpty);
      expect(state.result, null);
      expect(state.examDetails, null);
      expect(state.errorMessage, null);
    });
  });

  // ─── AnswerReviewState: copyWith ───

  group('AnswerReviewState — copyWith', () {
    test('copyWith mempertahankan nilai lama jika parameter tidak diberikan', () {
      const state = AnswerReviewState(
        currentQuestionIndex: 3,
        isLoading: false,
      );
      final updated = state.copyWith(questions: [
        {'id': 'q1', 'question_type': 'MultipleChoice'}
      ]);
      expect(updated.currentQuestionIndex, 3);
      expect(updated.isLoading, false);
      expect(updated.questions.length, 1);
    });

    test('copyWith mengubah currentQuestionIndex dengan benar', () {
      const state = AnswerReviewState(currentQuestionIndex: 0);
      final updated = state.copyWith(currentQuestionIndex: 5);
      expect(updated.currentQuestionIndex, 5);
    });

    test('copyWith errorMessage — null-passthrough: null menghapus error', () {
      const state = AnswerReviewState(errorMessage: 'Ada error');
      final updated = state.copyWith(errorMessage: null);
      expect(updated.errorMessage, null);
    });

    test('copyWith errorMessage — bisa di-set ke value baru', () {
      const state = AnswerReviewState();
      final updated = state.copyWith(errorMessage: 'Error baru');
      expect(updated.errorMessage, 'Error baru');
    });
  });

  // ─── AnswerReviewState: getStudentAnswer ───

  group('AnswerReviewState — getStudentAnswer()', () {
    final answers = [
      {'question_id': 'q1', 'selected_option_id': 'opt-a'},
      {'question_id': 'q2', 'answer_text': 'Jawaban essay'},
    ];

    test('mengembalikan answer yang sesuai dengan questionId', () {
      final state = AnswerReviewState(studentAnswers: answers);
      final result = state.getStudentAnswer('q1');
      expect(result, isNotNull);
      expect(result!['selected_option_id'], 'opt-a');
    });

    test('mengembalikan null jika questionId tidak ditemukan', () {
      final state = AnswerReviewState(studentAnswers: answers);
      final result = state.getStudentAnswer('q99');
      expect(result, null);
    });

    test('mengembalikan null jika studentAnswers kosong', () {
      const state = AnswerReviewState();
      expect(state.getStudentAnswer('q1'), null);
    });
  });

  // ─── AnswerReviewNotifier.parseKeywords ───

  group('AnswerReviewNotifier.parseKeywords()', () {
    test('parse JSON array dengan benar', () {
      final result = AnswerReviewNotifier.parseKeywords('["fotosintesis", "klorofil"]');
      expect(result, ['fotosintesis', 'klorofil']);
    });

    test('plain text mengembalikan single item list', () {
      final result = AnswerReviewNotifier.parseKeywords('fotosintesis');
      expect(result, ['fotosintesis']);
    });

    test('null mengembalikan list kosong', () {
      expect(AnswerReviewNotifier.parseKeywords(null), isEmpty);
    });

    test('empty string mengembalikan list kosong', () {
      expect(AnswerReviewNotifier.parseKeywords(''), isEmpty);
    });
  });

  // ─── AnswerReviewNotifier.isEssayAnswerCorrect ───

  group('AnswerReviewNotifier.isEssayAnswerCorrect()', () {
    final question = {
      'question_type': 'Essay',
      'options': [
        {'option_text': '["fotosintesis", "klorofil", "cahaya"]'},
      ],
    };

    test('mengembalikan false jika answer null', () {
      expect(AnswerReviewNotifier.isEssayAnswerCorrect(null, question), false);
    });

    test('mengembalikan false jika answer_text kosong', () {
      final answer = {'answer_text': ''};
      expect(AnswerReviewNotifier.isEssayAnswerCorrect(answer, question), false);
    });

    test('benar jika >= 50% keyword cocok (2 dari 3)', () {
      final answer = {'answer_text': 'Fotosintesis menggunakan klorofil'};
      expect(AnswerReviewNotifier.isEssayAnswerCorrect(answer, question), true);
    });

    test('salah jika < 50% keyword cocok (1 dari 3)', () {
      final answer = {'answer_text': 'Proses yang melibatkan fotosintesis'};
      expect(AnswerReviewNotifier.isEssayAnswerCorrect(answer, question), false);
    });

    test('benar jika semua keyword cocok', () {
      final answer = {
        'answer_text': 'fotosintesis menggunakan klorofil dan cahaya matahari'
      };
      expect(AnswerReviewNotifier.isEssayAnswerCorrect(answer, question), true);
    });
  });

  // ─── AnswerReviewNotifier.isStudentAnswerCorrect ───

  group('AnswerReviewNotifier.isStudentAnswerCorrect()', () {
    test('mengembalikan false jika answer null', () {
      final question = {'question_type': 'MultipleChoice', 'options': []};
      expect(AnswerReviewNotifier.isStudentAnswerCorrect(null, question), false);
    });

    test('MC — benar jika selected option is_correct = true', () {
      final question = {
        'question_type': 'MultipleChoice',
        'options': [
          {'id': 'opt-a', 'is_correct': true},
          {'id': 'opt-b', 'is_correct': false},
        ],
      };
      final answer = {'selected_option_id': 'opt-a'};
      expect(AnswerReviewNotifier.isStudentAnswerCorrect(answer, question), true);
    });

    test('MC — salah jika selected option is_correct = false', () {
      final question = {
        'question_type': 'MultipleChoice',
        'options': [
          {'id': 'opt-a', 'is_correct': true},
          {'id': 'opt-b', 'is_correct': false},
        ],
      };
      final answer = {'selected_option_id': 'opt-b'};
      expect(AnswerReviewNotifier.isStudentAnswerCorrect(answer, question), false);
    });

    test('Essay — mendelegasikan ke isEssayAnswerCorrect', () {
      final question = {
        'question_type': 'Essay',
        'options': [
          {'option_text': '["fotosintesis"]'},
        ],
      };
      final answer = {'answer_text': 'proses fotosintesis'};
      expect(AnswerReviewNotifier.isStudentAnswerCorrect(answer, question), true);
    });
  });
}
```

- [ ] **Step 2: Jalankan test, pastikan semua PASS**

```bash
flutter test test/answer_review_notifier_test.dart --reporter=expanded
```

Expected: All tests pass.

- [ ] **Step 3: Commit**

```bash
git add test/answer_review_notifier_test.dart
git commit -m "test: tambah unit test untuk AnswerReviewState dan pure methods"
```

---

## Task 3: progress_bar_section.dart

**Files:**
- Create: `lib/screens/student/answer_review/sections/progress_bar_section.dart`

- [ ] **Step 1: Buat file**

Buat file `lib/screens/student/answer_review/sections/progress_bar_section.dart`:

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : progress_bar_section.dart
// SECTION: Progress Bar
// Fungsi : Menampilkan progress soal saat ini (Soal X dari Y)
//          dan LinearProgressIndicator
// State  : AnswerReviewState via answerReviewProvider(resultId)
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/app_theme.dart';
import '../answer_review_notifier.dart';

class ProgressBarSection extends ConsumerWidget {
  final String resultId;

  const ProgressBarSection({super.key, required this.resultId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(answerReviewProvider(resultId));

    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Soal ${state.currentQuestionIndex + 1} dari ${state.questions.length}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 4),
                LinearProgressIndicator(
                  value: state.questions.isEmpty
                      ? 0
                      : (state.currentQuestionIndex + 1) /
                          state.questions.length,
                  backgroundColor:
                      Theme.of(context).colorScheme.surfaceContainerHighest,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                      AppTheme.primaryBlue),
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

- [ ] **Step 2: Verifikasi**

```bash
dart analyze lib/screens/student/answer_review/sections/progress_bar_section.dart
```

Expected: No issues found.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/student/answer_review/sections/progress_bar_section.dart
git commit -m "feat: tambah ProgressBarSection untuk AnswerReview"
```

---

## Task 4: navigation_buttons_section.dart

**Files:**
- Create: `lib/screens/student/answer_review/sections/navigation_buttons_section.dart`

- [ ] **Step 1: Buat file**

Buat file `lib/screens/student/answer_review/sections/navigation_buttons_section.dart`:

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : navigation_buttons_section.dart
// SECTION: Navigation Buttons
// Fungsi : Tombol Sebelumnya / Selanjutnya / Selesai
//          Selesai → navigasi ke /student/courses
// State  : AnswerReviewState via answerReviewProvider(resultId)
// Methods: goToQuestion()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../theme/app_theme.dart';
import '../answer_review_notifier.dart';

class NavigationButtonsSection extends ConsumerWidget {
  final String resultId;

  const NavigationButtonsSection({super.key, required this.resultId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(answerReviewProvider(resultId));
    final notifier = ref.read(answerReviewProvider(resultId).notifier);

    final isFirst = state.currentQuestionIndex == 0;
    final isLast = state.currentQuestionIndex == state.questions.length - 1;

    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
      ),
      child: SafeArea(
        child: Row(
          children: [
            // Tombol Sebelumnya
            Expanded(
              child: ElevatedButton.icon(
                onPressed: isFirst
                    ? null
                    : () => notifier.goToQuestion(
                          state.currentQuestionIndex - 1,
                        ),
                icon: const Icon(Icons.navigate_before),
                label: const Text('Sebelumnya'),
                style: ElevatedButton.styleFrom(
                  disabledForegroundColor: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.38),
                ),
              ),
            ),
            const SizedBox(width: AppTheme.spacingMd),

            // Tombol Selanjutnya / Selesai
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () {
                  if (isLast) {
                    context.go('/student/courses');
                  } else {
                    notifier.goToQuestion(state.currentQuestionIndex + 1);
                  }
                },
                icon: Icon(isLast ? Icons.check_circle : Icons.navigate_next),
                label: Text(isLast ? 'Selesai' : 'Selanjutnya'),
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      isLast ? AppTheme.materialGreen : AppTheme.primaryBlue,
                  foregroundColor: AppTheme.pureWhite,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Verifikasi**

```bash
dart analyze lib/screens/student/answer_review/sections/navigation_buttons_section.dart
```

Expected: No issues found.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/student/answer_review/sections/navigation_buttons_section.dart
git commit -m "feat: tambah NavigationButtonsSection untuk AnswerReview"
```

---

## Task 5: question_navigator_dialog.dart

**Files:**
- Create: `lib/screens/student/answer_review/sections/question_card/dialogs/question_navigator_dialog.dart`

- [ ] **Step 1: Buat file**

Buat file `lib/screens/student/answer_review/sections/question_card/dialogs/question_navigator_dialog.dart`:

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : question_navigator_dialog.dart
// Fungsi : Dialog grid navigasi soal dengan warna correctness
//          Hijau = benar, Merah = salah, Abu = tidak dijawab
// Methods: showAnswerReviewNavigatorDialog()
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../../theme/app_theme.dart';
import '../../../answer_review_notifier.dart';

void showAnswerReviewNavigatorDialog(
  BuildContext context,
  WidgetRef ref,
  String resultId,
) {
  final state = ref.read(answerReviewProvider(resultId));

  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Navigasi Soal'),
      content: SizedBox(
        width: double.maxFinite,
        child: GridView.builder(
          shrinkWrap: true,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 5,
            childAspectRatio: 1,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
          ),
          itemCount: state.questions.length,
          itemBuilder: (context, index) {
            final question = state.questions[index];
            final studentAnswer =
                state.getStudentAnswer(question['id'] as String);
            final wasAnswered = studentAnswer != null;
            final isCorrect = wasAnswered
                ? AnswerReviewNotifier.isStudentAnswerCorrect(
                    studentAnswer,
                    question,
                  )
                : false;

            final Color backgroundColor;
            if (!wasAnswered) {
              backgroundColor = Colors.grey.shade300;
            } else if (isCorrect) {
              backgroundColor = AppTheme.materialGreen;
            } else {
              backgroundColor = AppTheme.materialRed;
            }

            return InkWell(
              onTap: () {
                Navigator.pop(ctx);
                ref
                    .read(answerReviewProvider(resultId).notifier)
                    .goToQuestion(index);
              },
              borderRadius: BorderRadius.circular(8),
              child: Container(
                decoration: BoxDecoration(
                  color: backgroundColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: Text(
                  '${index + 1}',
                  style: TextStyle(
                    color:
                        wasAnswered ? Colors.white : Colors.grey.shade600,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Tutup'),
        ),
      ],
    ),
  );
}
```

- [ ] **Step 2: Verifikasi**

```bash
dart analyze lib/screens/student/answer_review/sections/question_card/dialogs/question_navigator_dialog.dart
```

Expected: No issues found.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/student/answer_review/sections/question_card/dialogs/question_navigator_dialog.dart
git commit -m "feat: tambah QuestionNavigatorDialog untuk AnswerReview"
```

---

## Task 6: mc_question_card.dart

**Files:**
- Create: `lib/screens/student/answer_review/sections/question_card/mc_question_card.dart`

- [ ] **Step 1: Buat file**

Buat file `lib/screens/student/answer_review/sections/question_card/mc_question_card.dart`:

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : mc_question_card.dart
// SECTION: Multiple Choice Question Card
// Fungsi : Menampilkan soal pilihan ganda beserta pilihan jawaban
//          dengan visual correctness (hijau/merah/abu)
// Note   : StatelessWidget — semua data diterima via constructor
//          dari question_card_section.dart
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import '../../../../../theme/app_theme.dart';

class MCQuestionCard extends StatelessWidget {
  final Map<String, dynamic> question;
  final Map<String, dynamic>? studentAnswer;
  final bool isAnswerCorrect;
  final List<Map<String, dynamic>> options;

  const MCQuestionCard({
    super.key,
    required this.question,
    required this.studentAnswer,
    required this.isAnswerCorrect,
    required this.options,
  });

  // Cek apakah opsi ini yang dipilih siswa
  bool _isStudentSelectedOption(Map<String, dynamic> option) {
    if (studentAnswer == null) return false;
    return studentAnswer!['selected_option_id'] == option['id'];
  }

  // Cek apakah opsi ini adalah jawaban benar
  bool _isOptionCorrect(Map<String, dynamic> option) {
    return option['is_correct'] == true;
  }

  // Warna background indikator huruf (A/B/C/D)
  Color? _getIndicatorColor(
      bool isSelected, bool isCorrect, bool wasAnswered) {
    if (!wasAnswered) return Colors.grey.shade300;
    if (isSelected) {
      return isAnswerCorrect ? AppTheme.materialGreen : AppTheme.materialRed;
    }
    if (isCorrect && !isAnswerCorrect) return AppTheme.materialGreen;
    return Colors.grey.shade300;
  }

  // Warna border indikator huruf
  Color _getIndicatorBorderColor(bool isSelected, bool isCorrect) {
    if (isSelected) return Colors.white;
    if (isCorrect && !isAnswerCorrect) return Colors.white;
    return Colors.grey.shade400;
  }

  // Warna teks indikator huruf
  Color _getIndicatorTextColor(
      bool isSelected, bool isCorrect, bool wasAnswered) {
    if (!wasAnswered) return Colors.grey.shade600;
    if (isSelected) return Colors.white;
    if (isCorrect && !isAnswerCorrect) return Colors.white;
    return Colors.grey.shade600;
  }

  Widget _buildOptionCard(
    BuildContext context,
    Map<String, dynamic> option,
    int index,
  ) {
    final isSelected = _isStudentSelectedOption(option);
    final isCorrect = _isOptionCorrect(option);
    final wasAnswered = studentAnswer != null;

    Color? borderColor;
    Color? backgroundColor;
    IconData? trailingIcon;
    Color? iconColor;

    if (!wasAnswered) {
      borderColor = Colors.grey.shade300;
    } else if (isSelected) {
      if (isAnswerCorrect) {
        borderColor = AppTheme.materialGreen;
        backgroundColor = AppTheme.materialGreen.withValues(alpha: 0.1);
        trailingIcon = Icons.check_circle;
        iconColor = AppTheme.materialGreen;
      } else {
        borderColor = AppTheme.materialRed;
        backgroundColor = AppTheme.materialRed.withValues(alpha: 0.1);
        trailingIcon = Icons.cancel;
        iconColor = AppTheme.materialRed;
      }
    } else if (isCorrect && !isAnswerCorrect) {
      borderColor = AppTheme.materialGreen;
      backgroundColor = AppTheme.materialGreen.withValues(alpha: 0.15);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border.all(
          color: borderColor ?? Theme.of(context).colorScheme.outlineVariant,
          width: isSelected ? 2 : 1,
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      ),
      child: Row(
        children: [
          // Indikator huruf (A, B, C, D, ...)
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _getIndicatorColor(isSelected, isCorrect, wasAnswered),
              border: Border.all(
                color: _getIndicatorBorderColor(isSelected, isCorrect),
                width: 2,
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              String.fromCharCode(65 + index), // A, B, C, D...
              style: TextStyle(
                color: _getIndicatorTextColor(
                    isSelected, isCorrect, wasAnswered),
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: AppTheme.spacingMd),

          // Teks opsi
          Expanded(
            child: Text(
              option['option_text'] ?? '',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
            ),
          ),

          // Ikon status (centang/silang)
          if (trailingIcon != null)
            Icon(trailingIcon, color: iconColor, size: 24),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header soal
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
                  'Soal ${question['question_number']}',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: AppTheme.primaryBlue,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 12),
                Text(
                  question['question_text'] ?? 'Teks soal tidak tersedia',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        height: 1.5,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Daftar opsi
          ...options.asMap().entries.map(
                (entry) => _buildOptionCard(context, entry.value, entry.key),
              ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 2: Verifikasi**

```bash
dart analyze lib/screens/student/answer_review/sections/question_card/mc_question_card.dart
```

Expected: No issues found.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/student/answer_review/sections/question_card/mc_question_card.dart
git commit -m "feat: tambah MCQuestionCard untuk AnswerReview"
```

---

## Task 7: essay_question_card.dart

**Files:**
- Create: `lib/screens/student/answer_review/sections/question_card/essay_question_card.dart`

- [ ] **Step 1: Buat file**

Buat file `lib/screens/student/answer_review/sections/question_card/essay_question_card.dart`:

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : essay_question_card.dart
// SECTION: Essay Question Card
// Fungsi : Menampilkan soal essay, jawaban siswa (border hijau/merah),
//          dan keyword yang diharapkan (hanya jika jawaban salah)
// Note   : StatelessWidget — data diterima via constructor,
//          logic didelegasikan ke static methods AnswerReviewNotifier
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import '../../../../../theme/app_theme.dart';
import '../../answer_review_notifier.dart';

class EssayQuestionCard extends StatelessWidget {
  final Map<String, dynamic> question;
  final Map<String, dynamic>? studentAnswer;

  const EssayQuestionCard({
    super.key,
    required this.question,
    required this.studentAnswer,
  });

  @override
  Widget build(BuildContext context) {
    final studentText = studentAnswer?['answer_text'] as String? ?? '';
    final hasAnswer = studentText.isNotEmpty;
    final isCorrect =
        AnswerReviewNotifier.isEssayAnswerCorrect(studentAnswer, question);

    // Parse keywords untuk ditampilkan jika jawaban salah
    final keywords = <String>[];
    final options = question['options'] as List?;
    if (options != null) {
      for (final o in options) {
        final optionText = o['option_text'];
        if (optionText != null) {
          keywords.addAll(AnswerReviewNotifier.parseKeywords(optionText));
        }
      }
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.spacingMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header soal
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
                      'Soal ${question['question_number']}',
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
                  question['question_text'] ?? 'Teks soal tidak tersedia',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        height: 1.5,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Poin: ${question['points'] ?? 1}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color:
                            Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Jawaban siswa
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainer,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: hasAnswer
                    ? (isCorrect
                        ? AppTheme.materialGreen
                        : AppTheme.materialRed)
                    : Colors.grey.withValues(alpha: 0.3),
                width: hasAnswer ? 2 : 1,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Jawaban Siswa:',
                        style:
                            Theme.of(context).textTheme.titleSmall?.copyWith(
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
                                  fontWeight: FontWeight.w600,
                                ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        studentText.isNotEmpty ? studentText : 'Tidak dijawab',
                        style:
                            Theme.of(context).textTheme.bodyLarge?.copyWith(
                                  color: studentText.isNotEmpty
                                      ? Theme.of(context).colorScheme.onSurface
                                      : Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                  fontStyle: studentText.isNotEmpty
                                      ? FontStyle.normal
                                      : FontStyle.italic,
                                ),
                      ),
                    ],
                  ),
                ),
                if (hasAnswer)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Icon(
                      isCorrect ? Icons.check_circle : Icons.cancel,
                      color: isCorrect
                          ? AppTheme.materialGreen
                          : AppTheme.materialRed,
                      size: 28,
                    ),
                  ),
              ],
            ),
          ),

          // Keyword yang diharapkan (hanya tampil jika jawaban salah)
          if (!isCorrect && keywords.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.blue.withValues(alpha: 0.2),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kata Kunci Jawaban (diharapkan):',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: Colors.blue[700],
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: keywords.map((keyword) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.blue.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          keyword,
                          style: TextStyle(
                            color: Colors.blue[700],
                            fontSize: 14,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Catatan: Jawaban essay dinilai berdasarkan kecocokan kata kunci (50% threshold).',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color:
                              Theme.of(context).colorScheme.onSurfaceVariant,
                          fontStyle: FontStyle.italic,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
```

- [ ] **Step 2: Verifikasi**

```bash
dart analyze lib/screens/student/answer_review/sections/question_card/essay_question_card.dart
```

Expected: No issues found.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/student/answer_review/sections/question_card/essay_question_card.dart
git commit -m "feat: tambah EssayQuestionCard untuk AnswerReview"
```

---

## Task 8: question_card_section.dart

**Files:**
- Create: `lib/screens/student/answer_review/sections/question_card/question_card_section.dart`

- [ ] **Step 1: Buat file**

Buat file `lib/screens/student/answer_review/sections/question_card/question_card_section.dart`:

```dart
// ══════════════════════════════════════════════════════════════
// FILE   : question_card_section.dart
// SECTION: Question Card Dispatcher
// Fungsi : Memilih MCQuestionCard atau EssayQuestionCard
//          berdasarkan question_type dari soal saat ini
// State  : AnswerReviewState via answerReviewProvider(resultId)
// Note   : questionIndex diterima dari PageView.builder di screen
// ══════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../answer_review_notifier.dart';
import 'mc_question_card.dart';
import 'essay_question_card.dart';

class QuestionCardSection extends ConsumerWidget {
  final String resultId;
  final int questionIndex;

  const QuestionCardSection({
    super.key,
    required this.resultId,
    required this.questionIndex,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(answerReviewProvider(resultId));

    if (questionIndex >= state.questions.length) {
      return const SizedBox.shrink();
    }

    final question = state.questions[questionIndex];
    final studentAnswer =
        state.getStudentAnswer(question['id'] as String);
    final questionType = question['question_type'] as String?;

    if (questionType == 'Essay') {
      return EssayQuestionCard(
        question: question,
        studentAnswer: studentAnswer,
      );
    }

    // Multiple Choice
    final isAnswerCorrect =
        AnswerReviewNotifier.isStudentAnswerCorrect(studentAnswer, question);
    final options = (question['options'] as List)
        .map((item) => Map<String, dynamic>.from(item))
        .toList();

    return MCQuestionCard(
      question: question,
      studentAnswer: studentAnswer,
      isAnswerCorrect: isAnswerCorrect,
      options: options,
    );
  }
}
```

- [ ] **Step 2: Verifikasi**

```bash
dart analyze lib/screens/student/answer_review/sections/question_card/question_card_section.dart
```

Expected: No issues found.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/student/answer_review/sections/question_card/question_card_section.dart
git commit -m "feat: tambah QuestionCardSection dispatcher untuk AnswerReview"
```

---

## Task 9: answer_review_screen.dart

**Files:**
- Create: `lib/screens/student/answer_review/answer_review_screen.dart`

- [ ] **Step 1: Buat file**

Buat file `lib/screens/student/answer_review/answer_review_screen.dart`:

```dart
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
```

- [ ] **Step 2: Verifikasi**

```bash
dart analyze lib/screens/student/answer_review/answer_review_screen.dart
```

Expected: No issues found.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/student/answer_review/answer_review_screen.dart
git commit -m "feat: tambah StudentAnswerReviewScreen baru (Fase 3 selesai)"
```

---

## Task 10: Update Router + Hapus File Lama

**Files:**
- Modify: `lib/app_router.dart` (baris 16: ganti import)
- Delete: `lib/screens/student/student_answer_review.dart`

- [ ] **Step 1: Update import di `lib/app_router.dart`**

Di `lib/app_router.dart` baris 16, ganti:
```dart
import 'screens/student/student_answer_review.dart';
```
menjadi:
```dart
import 'screens/student/answer_review/answer_review_screen.dart';
```

Nama class `StudentAnswerReviewScreen` tidak berubah, jadi tidak ada perubahan lain di file router.

- [ ] **Step 2: Verifikasi router**

```bash
dart analyze lib/app_router.dart
```

Expected: No issues found.

- [ ] **Step 3: Verifikasi seluruh project**

```bash
dart analyze lib/
```

Expected: No issues found.

- [ ] **Step 4: Jalankan semua test**

```bash
flutter test
```

Expected: All tests pass.

- [ ] **Step 5: Hapus file lama**

```bash
rm lib/screens/student/student_answer_review.dart
```

- [ ] **Step 6: Verifikasi ulang setelah hapus**

```bash
dart analyze lib/
```

Expected: No issues found (tidak ada import yang rusak).

- [ ] **Step 7: Commit**

```bash
git add lib/app_router.dart
git rm lib/screens/student/student_answer_review.dart
git commit -m "refactor: pindah StudentAnswerReviewScreen ke folder answer_review/, hapus file lama"
```

---

## Task 11: Dokumentasi + Update Blueprint History

**Files:**
- Create: `docs/Fitur/Student/answer_review_refactor_design.md`
- Modify: `docs/superpowers/Blueprints/refactoring-screen-blueprint.md` (tambah baris di tabel Riwayat)

- [ ] **Step 1: Buat dokumentasi fitur**

Buat file `docs/Fitur/Student/answer_review_refactor_design.md`:

```markdown
# StudentAnswerReview Refactor Design
**Tanggal:** 2026-04-08
**Status:** Selesai

## Ringkasan

`student_answer_review.dart` (975 baris) direfactor menjadi folder
`lib/screens/student/answer_review/` dengan struktur blueprint standar.

## Struktur Baru

```
lib/screens/student/answer_review/
├── answer_review_screen.dart
├── answer_review_notifier.dart
└── sections/
    ├── progress_bar_section.dart
    ├── navigation_buttons_section.dart
    └── question_card/
        ├── question_card_section.dart
        ├── mc_question_card.dart
        ├── essay_question_card.dart
        └── dialogs/
            └── question_navigator_dialog.dart
```

## Keputusan Desain

- `AnswerReviewNotifier` menggunakan `.autoDispose.family` dengan key `resultId`
  (konsisten dengan `examProvider`)
- Logika pure (isStudentAnswerCorrect, isEssayAnswerCorrect, parseKeywords)
  dijadikan **static methods** di `AnswerReviewNotifier` agar testable tanpa mock
- `getStudentAnswer()` dijadikan **method di State** karena beroperasi pada data state
- `MCQuestionCard` dan `EssayQuestionCard` adalah `StatelessWidget` yang menerima
  data via constructor dari `QuestionCardSection`
- `PageController` tetap di screen (infrastruktur UI, bukan business state)
- Error/empty state tetap sebagai private method di screen (blueprint rule #10)
```

- [ ] **Step 2: Update tabel Riwayat Implementasi di blueprint**

Di `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`, tambahkan baris baru di tabel Riwayat Implementasi:

Ganti baris terakhir tabel dari:
```
| 2026-03-30 | ExamScreen | Student | `docs/Fitur/Student/exam_screen_refactor_design.md` |
```
menjadi:
```
| 2026-03-30 | ExamScreen | Student | `docs/Fitur/Student/exam_screen_refactor_design.md` |
| 2026-04-08 | StudentAnswerReviewScreen | Student | `docs/Fitur/Student/answer_review_refactor_design.md` |
```

- [ ] **Step 3: Verifikasi final**

```bash
dart analyze lib/
flutter test
```

Expected: No issues, all tests pass.

- [ ] **Step 4: Commit**

```bash
git add docs/Fitur/Student/answer_review_refactor_design.md
git add docs/superpowers/Blueprints/refactoring-screen-blueprint.md
git commit -m "docs: tambah feature doc dan update blueprint history untuk AnswerReview refactor"
```
