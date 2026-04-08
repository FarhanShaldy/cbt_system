# Design Spec: StudentAnswerReview Refactor
**Tanggal:** 2026-04-08
**Branch:** `refactor/student-answer-review`
**Blueprint:** `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`
**File Asal:** `lib/screens/student/student_answer_review.dart` (975 baris)

---

## Latar Belakang

`StudentAnswerReviewScreen` memenuhi semua 5 kriteria refactor dari blueprint:
- File >500 baris (975 baris)
- >3 section UI berbeda (progress bar, question card, option card, nav buttons, navigator dialog)
- Ada dialog yang bisa berdiri sendiri (`_showQuestionNavigator`)
- Business logic langsung di widget (essay keyword matching, correctness checking)
- Sulit dibaca tanpa membaca dari atas ke bawah

---

## Struktur Folder Target

```
lib/screens/student/answer_review/
├── answer_review_screen.dart           # ~100 baris
├── answer_review_notifier.dart         # ~200 baris
└── sections/
    ├── progress_bar_section.dart       # ~60 baris
    ├── navigation_buttons_section.dart # ~80 baris
    └── question_card/
        ├── question_card_section.dart  # ~40 baris (dispatcher MC/Essay)
        ├── mc_question_card.dart       # ~130 baris (termasuk option card + color helpers)
        ├── essay_question_card.dart    # ~130 baris (termasuk keyword chips)
        └── dialogs/
            └── question_navigator_dialog.dart  # ~80 baris
```

---

## State & Notifier

### AnswerReviewState

```dart
class AnswerReviewState {
  final Map<String, dynamic>? result;
  final Map<String, dynamic>? examDetails;
  final List<Map<String, dynamic>> questions;
  final List<Map<String, dynamic>> studentAnswers;
  final int currentQuestionIndex;
  final bool isLoading;
  final String? errorMessage;  // null-passthrough di copyWith (bisa di-clear)
}
```

### AnswerReviewNotifier — Methods

| Method | Deskripsi | Dipanggil oleh |
|---|---|---|
| `loadReviewData(String resultId)` | Fetch result, validasi review availability, fetch questions + answers | Constructor (via `initState` di notifier) |
| `goToQuestion(int index)` | Update `currentQuestionIndex` di state | `navigation_buttons_section.dart`, `question_navigator_dialog.dart` |
| `getStudentAnswer(String questionId)` → `Map?` | Pure lookup dari `studentAnswers` | `question_card_section.dart` |
| `isStudentAnswerCorrect(Map? answer, Map question)` → `bool` | Cek MC atau Essay correctness | `mc_question_card.dart`, `question_card_section.dart` |
| `isEssayAnswerCorrect(Map? answer, Map question)` → `bool` | Keyword threshold 50% | `essay_question_card.dart` |
| `parseKeywords(dynamic optionText)` → `List<String>` | Parse JSON array atau plain text | `essay_question_card.dart` |

### Provider

```dart
final answerReviewProvider = StateNotifierProvider.autoDispose
    .family<AnswerReviewNotifier, AnswerReviewState, String>(
  (ref, resultId) => AnswerReviewNotifier(ref, resultId),
);
```

Menggunakan `.family` dengan key `String resultId` — konsisten dengan pola `examProvider` di `exam_notifier.dart`. Screen mengakses via `ref.watch(answerReviewProvider(widget.resultId))`.

---

## Screen (`answer_review_screen.dart`)

**Tanggung jawab:**
- Scaffold + AppBar (title dari `state.examDetails?['title']`)
- `PageController` (infrastruktur UI, setara `FormKey`)
- `ref.listen` pada `currentQuestionIndex` → `_pageController.animateToPage()`
- `_buildBody()` → dispatch ke loading / error / empty / main content
- `_buildErrorState()` dan `_buildEmptyState()` tetap sebagai private method (blueprint rule #10)
- `PopScope` + `_handleBack()` → `context.go('/student/courses')` langsung (tidak ada unsaved data)
- `ResponsiveLayoutWrapper` dipertahankan

**Tidak boleh ada di screen:**
- Business logic, logika correctness, parsing keyword
- `setState()` untuk update data (hanya boleh untuk `PageController` jika diperlukan)

---

## Sections

### `progress_bar_section.dart`
- Tampilkan `LinearProgressIndicator` + label "Soal X dari Y"
- Akses: `state.currentQuestionIndex`, `state.questions.length`
- Tipe: `ConsumerWidget`

### `navigation_buttons_section.dart`
- Tampilkan tombol Sebelumnya / Selanjutnya / Selesai
- Selesai → panggil `context.go('/student/courses')` langsung
- Akses: `state.currentQuestionIndex`, `state.questions.length`
- Panggil: `notifier.goToQuestion()`
- Tipe: `ConsumerWidget`

### `question_card/question_card_section.dart`
- Dispatcher: cek `question['question_type']`
- Jika `'Essay'` → render `EssayQuestionCard`
- Selain itu → render `MCQuestionCard`
- Ambil `studentAnswer` via `notifier.getStudentAnswer()`
- Tipe: `ConsumerWidget`

### `question_card/mc_question_card.dart`
- Tampilkan question header + daftar option cards
- Color helper methods (`_getIndicatorColor`, `_getIndicatorBorderColor`, `_getIndicatorTextColor`) sebagai private methods di dalam file ini
- `_buildOptionCard()` sebagai private method di dalam file ini
- Menerima data soal (`question`, `studentAnswer`, `isAnswerCorrect`, `options`) via constructor dari `question_card_section`
- Tipe: `StatelessWidget` (data datang dari parent via constructor)

### `question_card/essay_question_card.dart`
- Tampilkan question header + student answer box (dengan border hijau/merah) + keyword chips
- Keyword chips hanya tampil jika jawaban salah
- Logic `isEssayAnswerCorrect` dan `parseKeywords` dipanggil dari notifier
- Menerima data soal (`question`, `studentAnswer`) via constructor dari `question_card_section`
- Tipe: `ConsumerWidget` (perlu akses notifier untuk memanggil logic methods)

### `question_card/dialogs/question_navigator_dialog.dart`
- Grid navigasi soal berwarna (hijau/merah/abu)
- Tap → `Navigator.pop` + `notifier.goToQuestion()`
- Akses: `state.questions`, `state.studentAnswers`, `notifier`
- Dipanggil dari AppBar action di screen
- Tipe: `ConsumerWidget` (dibungkus `showDialog`)

---

## Alur Data

```
answer_review_screen.dart
  └── answerReviewProvider (watch)
        ├── isLoading → CircularProgressIndicator
        ├── errorMessage → _buildErrorState()
        ├── questions.isEmpty → _buildEmptyState()
        └── main content:
              ├── ProgressBarSection (watch provider)
              ├── PageView → QuestionCardSection (watch provider)
              │     ├── MCQuestionCard (constructor props)
              │     └── EssayQuestionCard (constructor props + ref untuk notifier logic)
              └── NavigationButtonsSection (watch provider)
```

---

## Penanganan Error

- Error di `loadReviewData` → set `state.errorMessage` → screen tampilkan `_buildErrorState()`
- Error "Review belum tersedia" → pesan khusus di `errorMessage`
- Debug logging menggunakan prefix `[AnswerReview]`

---

## Fase Implementasi

Mengikuti blueprint:

1. **Fase 1** — Buat folder + `answer_review_notifier.dart` (State + Notifier + Provider)
2. **Fase 2** — Buat section widgets (simpel → kompleks):
   - `progress_bar_section.dart`
   - `navigation_buttons_section.dart`
   - `question_navigator_dialog.dart`
   - `mc_question_card.dart`
   - `essay_question_card.dart`
   - `question_card_section.dart`
3. **Fase 3** — Buat `answer_review_screen.dart`
4. **Fase 4** — Update router, hapus file lama, test manual
5. **Fase 5** — Dokumentasi + update blueprint history + commit

---

## Router

File yang perlu diupdate: `lib/router/app_router.dart`
- Ganti import dari `student_answer_review.dart` → `answer_review/answer_review_screen.dart`
- Nama class tetap `StudentAnswerReviewScreen` (atau sesuaikan jika nama berubah)

---

## Checklist Selesai

```
□ dart analyze tanpa error atau warning baru
□ Semua fitur screen lama berjalan di screen baru (MC review, Essay review, navigator dialog)
□ File lama sudah dihapus
□ Route sudah mengarah ke file baru
□ Dokumentasi fitur ditulis di docs/Fitur/Student/
□ Tabel riwayat di blueprint diupdate
□ Commit sudah dibuat
```
