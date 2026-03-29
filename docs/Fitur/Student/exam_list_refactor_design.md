# ExamListScreen Refactor

**Tanggal:** 2026-03-29
**Status:** Selesai

## Ringkasan

Refactor `lib/screens/student/exam_list_screen.dart` (903 baris, setState-based) ke struktur modular di `lib/screens/student/exam_list/` dengan Riverpod StateNotifier.

## Masalah yang Diperbaiki

1. **N+1 query** — `FutureBuilder<bool>` per card diganti dengan batch-fetch `getCompletedExamResultIds()` sekali saat load
2. **State tersebar** — semua state dipindahkan ke `ExamListState` + `ExamListNotifier`
3. **File monolitik** — 903 baris dipecah jadi 9 file dengan tanggung jawab yang jelas

## Struktur Baru

```
lib/screens/student/exam_list/
├── exam_list_screen.dart        (~150 baris)
├── exam_list_notifier.dart      (~180 baris)
└── sections/
    ├── bottom_nav_section.dart
    ├── exam_list_section.dart
    ├── exam_card.dart
    └── search_filter/
        ├── search_filter_section.dart
        ├── subject_filter_dialog.dart
        └── exam_type_filter_dialog.dart
```

## Referensi

- Spec: `docs/superpowers/specs/2026-03-29-exam-list-refactor-design.md`
- Blueprint: `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`
- Tests: `test/exam_list_notifier_test.dart`
