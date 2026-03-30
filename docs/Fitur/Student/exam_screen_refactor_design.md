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
- **deactivate() bukan dispose()** — `saveRemainingTimeToDatabase()` dan `updateSessionOnPageExit()` dipanggil di `deactivate()` agar ref masih valid saat autoDispose provider belum diinvalidasi
- **TextEditingController di screen** — UI object, lifecycle terikat screen, diteruskan via constructor ke EssayQuestionCard (pengecualian Rule #3 yang diizinkan)
- **Dialogs sebagai function** — `showSubmitConfirmationDialog()`, `showQuestionNavigatorDialog()`, `showKeyboardShortcutsDialog()` dipanggil dari screen sebagai private method

## Tests

15 unit tests di `test/exam_notifier_test.dart`:
- ExamState default values — 1 test
- ExamState copyWith — 4 tests
- Computed getters (answeredCount, unansweredCount, examTitle) — 5 tests
- formattedTime getter — 5 tests
