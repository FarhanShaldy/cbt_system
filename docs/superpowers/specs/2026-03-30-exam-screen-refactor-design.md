# Design Spec: ExamScreen Refactor
**Tanggal:** 2026-03-30
**Branch:** `refactor/exam-screen`
**Blueprint referensi:** `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`

---

## Latar Belakang

`lib/screens/student/exam_screen.dart` saat ini memiliki **~1250 baris** dan memenuhi semua syarat refactor dari blueprint:

- [x] File > 500 baris
- [x] Ada lebih dari 3 section UI yang berbeda
- [x] Ada dialog yang bisa berdiri sendiri (submit confirmation, question navigator, keyboard shortcuts)
- [x] Logika bisnis langsung di widget: timer, session management, Supabase calls
- [x] Sulit dipahami tanpa membaca dari atas ke bawah

---

## Struktur Folder Target

```
lib/screens/student/exam/
├── exam_screen.dart                              # ConsumerStatefulWidget, ~150 baris
├── exam_notifier.dart                            # ExamState + ExamNotifier + provider
└── sections/
    ├── exam_header_section.dart                  # AppBar bottom: timer badge + "Soal X/Y"
    ├── navigation_buttons_section.dart           # Row Prev/Next/Submit
    └── question_card/
        ├── question_card_section.dart            # Dispatcher MC vs Essay
        ├── mc_question_card.dart                 # Soal MC + option cards
        ├── essay_question_card.dart              # Soal Essay + TextFormField
        └── dialogs/
            ├── submit_confirmation_dialog.dart
            ├── question_navigator_dialog.dart
            └── keyboard_shortcuts_dialog.dart
```

---

## Bagian 1: State & Notifier

### ExamState

```dart
class ExamState {
  final Map<String, dynamic>? examDetails;
  final List<Map<String, dynamic>> questions;
  final List<Map<String, dynamic>> answers;       // {question_id, selected_option_id?, answer_text?}
  final Map<String, dynamic>? examSession;
  final int currentQuestionIndex;
  final Duration remainingTime;
  final bool isLoading;
  final bool isSubmitting;
  final bool examCompleted;
  final bool isWarningTime;                       // true jika sisa waktu ≤ 25% total

  // Computed getters (bukan field state):
  int get answeredCount => answers.length;
  int get unansweredCount => questions.length - answeredCount;
  String? get examTitle => examDetails?['title'];
  String get formattedTime {
    final h = remainingTime.inHours;
    final m = remainingTime.inMinutes.remainder(60);
    final s = remainingTime.inSeconds.remainder(60);
    if (h > 0) return '${h.toString().padLeft(2,'0')}:${m.toString().padLeft(2,'0')}:${s.toString().padLeft(2,'0')}';
    return '${m.toString().padLeft(2,'0')}:${s.toString().padLeft(2,'0')}';
  }
}
```

### ExamNotifier — Method Groups

| Group | Methods |
|---|---|
| **Inisialisasi** | `loadExam()` — fetch examDetails, startExam, getAnswers, lalu `_startTimer()` + `loadRemainingTimeFromDatabase()` + `updateSessionOnPageEnter()` + `navigateToFirstUnanswered()` |
| **Timer** | `_startTimer()`, `_onTick()` (decrement, warning check, DB save setiap 5 detik, auto-finish), `_cancelTimer()` |
| **Lifecycle** | `onAppBackgrounded()` — warning notification + saveRemainingTime; `onAppResumed()` — warning notification + loadRemainingTime |
| **Navigasi** | `navigateToQuestion(int index)`, `navigateToFirstUnanswered()` |
| **Jawaban** | `selectOption(String questionId, String optionId)` — submit MC + auto-advance index |
| **Essay** | `saveEssayAnswer(String questionId, String text)` — skip jika text kosong |
| **Session** | `updateSessionOnPageEnter()`, `updateSessionOnPageExit()`, `updateSessionOnExamCompleted()` |
| **Persistence** | `saveRemainingTimeToDatabase()`, `loadRemainingTimeFromDatabase()` |
| **Finish** | `finishExam()` — cancel timer, update session, ExamService.finishExam(); return `true`/`false` |

### Provider

```dart
final examProvider = StateNotifierProvider
    .autoDispose
    .family<ExamNotifier, ExamState, String>(
  (ref, examId) => ExamNotifier(ref, examId),
);
```

`examId` sebagai family key — konsisten dengan pola `exam_result_notifier.dart`.

---

## Bagian 2: Screen & Sections

### exam_screen.dart

`ConsumerStatefulWidget` — tetap stateful karena memegang UI controllers:

**State UI yang tetap di screen:**
- `PageController _pageController`
- `Map<String, TextEditingController> _essayControllers`
- `FocusNode _focusNode`

**Lifecycle:**
- `initState` → `loadExam()`, `addObserver(this)`
- `dispose` → dispose semua controllers + focusNode, `removeObserver(this)`, `updateSessionOnPageExit()`
- `didChangeAppLifecycleState` → delegasi ke `onAppBackgrounded()` / `onAppResumed()` di notifier

**ref.listen:**
```dart
ref.listen<ExamState>(examProvider(widget.examId), (prev, next) {
  if (prev?.currentQuestionIndex != next.currentQuestionIndex) {
    _pageController.animateToPage(next.currentQuestionIndex, ...);
  }
});
```

**build() berisi:**
- `KeyboardListener` + `Scaffold`
- `AppBar` dengan `ExamHeaderSection` di `PreferredSize bottom`
- Body: `LinearProgressIndicator` + `PageView` → `QuestionCardSection`
- Bottom: `NavigationButtonsSection`
- FAB: answered count + tap → `_showQuestionNavigator()`
- `_buildLoadingState()`, `_buildEmptyState()` sebagai private method (blueprint Rule #10)

### Sections

| File | Tanggung Jawab | Provider Access |
|---|---|---|
| `exam_header_section.dart` | Timer badge (warna normal/warning) + teks "Soal X/Y" | watch `remainingTime`, `isWarningTime`, `currentQuestionIndex`, `questions.length` |
| `question_card_section.dart` | Dispatcher: cek `question_type`, render MC atau Essay | Terima `examId` + `TextEditingController?` via constructor |
| `mc_question_card.dart` | Question header + list option cards (A/B/C/D) | watch `answers`, `currentQuestionIndex` — panggil `selectOption()` |
| `essay_question_card.dart` | Question header + Essay badge + TextFormField | Terima controller dari screen, panggil `saveEssayAnswer()` |
| `navigation_buttons_section.dart` | Row Sebelumnya / Selanjutnya / Kumpulkan | watch `currentQuestionIndex`, `questions.length` — panggil `navigateToQuestion()` |

**Catatan `EssayQuestionCard`:** `TextEditingController` diteruskan via constructor — pengecualian dari Rule #3 yang diizinkan karena `TextEditingController` adalah UI object murni (lifecycle terikat screen), bukan state bisnis.

### Dialogs

Dipanggil dari `exam_screen.dart` sebagai private method:

| File | Dipanggil dari |
|---|---|
| `submit_confirmation_dialog.dart` | `_showSubmitConfirmation()` di screen |
| `question_navigator_dialog.dart` | FAB + AppBar grid icon |
| `keyboard_shortcuts_dialog.dart` | AppBar action (opsional) |

---

## Bagian 3: Tests

**File:** `test/exam_notifier_test.dart`
**Target:** ~12-15 unit tests, mock `ExamService` dan `Supabase`

| Group | Test Cases |
|---|---|
| **loadExam** | sukses → state terisi questions/answers/examSession; gagal → showError dipanggil |
| **Timer** | `_onTick()` decrement remainingTime; `isWarningTime` true saat ≤ 25%; time = 0 → `finishExam()` dipanggil |
| **navigateToQuestion** | index valid → `currentQuestionIndex` berubah; index out of range → tidak berubah |
| **selectOption** | jawaban tersimpan di `answers`; auto-advance index ke soal berikutnya |
| **saveEssayAnswer** | text kosong → tidak memanggil service; text valid → answers diupdate |
| **finishExam** | sukses → `examCompleted` true, `isSubmitting` false; gagal → `examCompleted` false, showError dipanggil |
| **formattedTime getter** | < 1 jam → "MM:SS"; ≥ 1 jam → "HH:MM:SS" |

---

## Bagian 4: Migration & Cleanup

### Router Update

```dart
// app_router.dart — satu baris berubah:
// Sebelum:
import '.../student/exam_screen.dart';
// Sesudah:
import '.../student/exam/exam_screen.dart';
```

Nama class `ExamScreen` tidak berubah → tidak ada perubahan di tempat lain.

### Cleanup Steps

1. `dart analyze` — pastikan clean
2. Hapus `lib/screens/student/exam_screen.dart` (file lama)
3. Update tabel Riwayat di `refactoring-screen-blueprint.md`
4. Update memory project di `C:\Users\User\.claude\projects\E--Kuliah-Repo-cbt_system\memory\`

---

## Fase Implementasi

| Fase | Pekerjaan |
|---|---|
| **1** | Buat folder + `exam_notifier.dart` (ExamState + ExamNotifier + provider) |
| **2** | Buat sections: `exam_header_section`, `mc_question_card`, `essay_question_card`, `question_card_section`, `navigation_buttons_section` |
| **3** | Buat dialogs: `submit_confirmation_dialog`, `question_navigator_dialog`, `keyboard_shortcuts_dialog` |
| **4** | Buat `exam_screen.dart` baru, susun semua sections, tambah `ref.listen` + `WidgetsBindingObserver` |
| **5** | Update router, `dart analyze`, hapus file lama |
| **6** | Tulis unit tests di `test/exam_notifier_test.dart` |
| **7** | Dokumentasi + cleanup |
