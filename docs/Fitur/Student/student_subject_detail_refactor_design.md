# StudentSubjectDetailScreen Refactor Design

**Tanggal:** 2026-04-10
**Branch:** refactor/student-subject-detail

## Ringkasan

Refactoring `student_subject_detail_screen.dart` (575 baris, flat) ke struktur
folder + notifier + sections sesuai blueprint.

## Struktur Baru

```
lib/screens/student/student_subject_detail/
├── student_subject_detail_screen.dart
├── student_subject_detail_notifier.dart
└── sections/
    ├── bottom_nav_section.dart
    └── exam_list/
        ├── exam_list_section.dart
        ├── completed_exam_card.dart
        └── incomplete_exam_card.dart
```

## Keputusan Penting

- Provider: `autoDispose.family<..., String>` karena butuh `subjectId` dari route param
- Score thresholds: `>=80` hijau, `>=60` kuning, `<60` merah
- `_formatDate` dan `_convertUtcToWib` → static method di notifier
- Error/empty state → private method di screen (blueprint rule #10)
- `exam_list` subfolder karena ada 2 file pendukung (blueprint rule subfolder)
- Null guard untuk `result['id']` dan `result['completion_time']` di `CompletedExamCard`
