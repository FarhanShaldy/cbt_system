# ExamsScreen Refactor Design

**Tanggal:** 2026-03-23
**Spec:** `docs/superpowers/specs/2026-03-23-exams-screen-refactor-design.md`

## Perubahan

File lama `lib/screens/teacher/exams_screen.dart` (~1090 baris) dipecah menjadi:

```
lib/screens/teacher/exams/
├── exams_screen.dart           # ~150 baris
├── exams_notifier.dart         # ~300 baris
└── sections/
    ├── bottom_nav_section.dart
    ├── exam_list_section.dart
    ├── exam_card.dart
    └── search_filter/
        ├── search_filter_section.dart
        ├── subject_filter_dialog.dart
        ├── class_filter_dialog.dart
        ├── status_filter_dialog.dart
        └── exam_type_filter_dialog.dart
```

## Keputusan Desain

- `selectedStatus` menyimpan DB value ('Active', 'Draft', dll) — bukan display name. Menyederhanakan logika filter.
- `loadData()` juga reload filter options saat refresh (improvement dari original yang hanya reload exams).
- `TextEditingController` tetap di screen (UI state), bukan di notifier.
- Tidak ada `_handleBack()` — screen read-only tanpa data entry.
