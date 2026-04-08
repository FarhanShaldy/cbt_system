# StudentAnswerReview Refactor Design

**Tanggal:** 2026-04-08
**Blueprint:** `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`
**Status:** Selesai

## Ringkasan

`student_answer_review.dart` (~975 baris, setState-based) direfactor menjadi folder
`lib/screens/student/answer_review/` dengan Riverpod StateNotifier.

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

### Provider & State Management

- **answerReviewProvider** menggunakan `.autoDispose.family<NotifierType, StateType, String>`
  dengan key `resultId` (konsisten dengan `examProvider` di `exam_notifier.dart`)
- **AnswerReviewState** immutable dengan pattern null-passthrough untuk `errorMessage` field
- **getStudentAnswer()** dijadikan **computed getter di State** karena beroperasi pada data state
  dan dipanggil dari multiple places

### Logika Pure vs Instance Methods

- **Logika pure** (isStudentAnswerCorrect, isEssayAnswerCorrect, parseKeywords)
  dijadikan **static methods** di `AnswerReviewNotifier` agar testable tanpa mock
  - `isStudentAnswerCorrect()` — Cek jawaban MC atau Essay
  - `isEssayAnswerCorrect()` — Cek essay dengan keyword threshold 50%
  - `parseKeywords()` — Parse JSON array atau plain text menjadi list keyword
- **Instance methods** (goToQuestion, loadReviewData)
  dijadikan **method di Notifier** karena perlu akses ke state dan service

### Struktur Section Widgets

- `ProgressBarSection` — Stateless, tampilkan progress soal
- `NavigationButtonsSection` — Stateless, navigasi soal prev/next
- `QuestionCardSection` — Dispatcher widget yang pilih MC/Essay card berdasarkan question_type
- `MCQuestionCard` — Stateless, tampilkan soal MC + jawaban dengan highlight benar/salah
- `EssayQuestionCard` — Stateless, tampilkan soal essay + jawaban siswa + keyword list
- `QuestionNavigatorDialog` — Dialog untuk jump ke soal tertentu (via numpad)

### UI Objects & Controllers

- **PageController** tetap di screen (infrastruktur UI, bukan business state)
- **Text scaling** via MediaQuery di widget, bukan hardcoded
- **Dialogs** dipanggil dari screen sebagai private method (Rule #10 blueprint)

### Error/Empty Handling

- Error state tetap sebagai private method di screen (`_buildErrorState()`)
- Empty state tetap sebagai private method di screen (`_buildEmptyState()`)
- Per blueprint Rule #10 — simple error/empty state tidak perlu dipisah ke file section

## Tests

Unit tests di `test/answer_review_notifier_test.dart`:

- **AnswerReviewState** — default values, copyWith pattern
- **Static methods** — isStudentAnswerCorrect (MC & Essay), isEssayAnswerCorrect, parseKeywords
- **Notifier initialization** — loadReviewData dengan berbagai skenario (success, not found, review not available)

## Key Implementation Details

1. **Review Availability Check** — `loadReviewData()` validasi bahwa review hanya tersedia
   setelah `end_time` atau exam status menjadi 'Inactive'

2. **Keyword Matching** — Essay answer dianggap benar jika mengandung minimal 50% dari keywords
   yang ada di option_text field

3. **Question Navigation** — Bisa via prev/next button atau dialog navigator dengan numpad input

4. **Layout Responsive** — QuestionCard sections menggunakan `LayoutBuilder` untuk responsive
   pada berbagai ukuran screen
