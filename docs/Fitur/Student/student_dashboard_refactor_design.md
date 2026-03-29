# StudentDashboardScreen Refactor

**Tanggal:** 2026-03-29
**Lokasi baru:** `lib/screens/student/dashboard/`
**File lama:** `lib/screens/student/student_dashboard_screen.dart` (dihapus)

## Perubahan

- Dipecah dari 1 file monolitik (922 baris) ke 9 file modular
- State management: `setState` → `DashboardNotifier` (Riverpod `StateNotifier.autoDispose`)
- Fix N+1 query: `FutureBuilder` per card → batch-fetch `completedExamResultIds` di notifier
- Dead code `_loadStudentClassInfo()` dihapus

## Struktur Baru

```
lib/screens/student/dashboard/
├── dashboard_screen.dart
├── dashboard_notifier.dart
└── sections/
    ├── welcome_section.dart
    ├── quick_stats_section.dart
    ├── bottom_nav_section.dart
    ├── available_exams/
    │   ├── available_exams_section.dart
    │   └── exam_card.dart
    └── recent_results/
        ├── recent_results_section.dart
        └── result_card.dart
```

## ExamService

Tambah `getCompletedExamResultIds(List<String> examIds) → Future<Map<String, String>>`:
- 1 query `WHERE exam_id IN (...)` menggantikan N query per card
- Return: Map examId → resultId
