# ExamResultScreen Refactor Design

**Tanggal:** 2026-03-30
**Blueprint:** `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`

## Ringkasan

Refactor `lib/screens/student/exam_result_screen.dart` (308 baris, setState-based)
ke folder `lib/screens/student/exam_result/` dengan Riverpod StateNotifier.

## Struktur

```
lib/screens/student/exam_result/
├── exam_result_screen.dart       (ConsumerWidget)
├── exam_result_notifier.dart     (ExamResultState + ExamResultNotifier + provider)
└── sections/
    ├── score_card_section.dart   (lingkaran skor + pesan motivasi)
    └── stats_section.dart        (4 stat cards + tombol kembali)
```

## Keputusan Desain

- **Family provider** — `examResultProvider(examId)` karena examId datang dari parameter navigasi
- **Static helpers** — `getScoreColor()` dan `getScoreMessage()` dipindah ke Notifier sebagai static methods
- **ConsumerWidget** (bukan ConsumerStatefulWidget) — screen read-only, tidak ada widget-level state
- **No PopScope** — screen read-only, tidak ada unsaved data (sama seperti ExamListScreen)

## Tests

9 unit tests di `test/exam_result_notifier_test.dart`:
- `getScoreColor` — 3 threshold boundary tests
- `getScoreMessage` — 3 threshold boundary tests
- `ExamResultState` — 3 state management tests
