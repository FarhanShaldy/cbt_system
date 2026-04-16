# Design: Teacher Service Refactor + Notifier Cleanup

**Tanggal:** 2026-04-16
**Scope:** Split `teacher_exam_service.dart` → 4 domain services + extract SQL dari semua teacher notifier

---

## 1. Latar Belakang

`lib/services/teacher_exam_service.dart` saat ini berisi method dari 3 domain berbeda (exam CRUD, session monitoring, dashboard). Selain itu, 5 dari 6 notifier teacher screen masih punya raw SQL langsung — tidak konsisten dengan pola `services/admin/` dan `services/student/` yang sudah ada.

---

## 2. Tujuan

- Split `teacher_exam_service.dart` menjadi 4 service dengan 1 tanggung jawab masing-masing
- Pindahkan semua SQL dari notifier ke service layer
- Notifier tidak lagi import `supabase_flutter` langsung
- Konsisten dengan pola `lib/services/admin/` dan `lib/services/student/`

---

## 3. Struktur File Baru

```
lib/services/teacher/
  teacher_exam_service.dart      ← exam metadata CRUD + filter options
  teacher_question_service.dart  ← question + options CRUD
  teacher_session_service.dart   ← session monitoring + statistics
  teacher_dashboard_service.dart ← dashboard stats + activities
```

File lama `lib/services/teacher_exam_service.dart` dihapus setelah semua referensi diupdate.

---

## 4. Method per Service

### `teacher_exam_service.dart`
- `getAllExams()` → `List<Map<String, dynamic>>` — fetch exams milik teacher dengan join subjects, classes, exam_types, created_by
- `getExamDetails(String examId)` → `Map<String, dynamic>` — fetch 1 exam lengkap
- `getFilterOptions()` → `Map<String, List>` — fetch subjects, classes, exam_types untuk dropdown (dipakai oleh exams, creation, edit)
- `createExam(Map<String, dynamic> examData)` → `Map<String, dynamic>` — insert exam + trigger EdgeFunctionService.notifyExamCreated
- `updateExam(String examId, Map<String, dynamic> examData)` — update exam metadata
- `deleteExam(String examId)` — delete exam

### `teacher_question_service.dart`
- `getQuestionsForExam(String examId)` → `List<Map<String, dynamic>>` — fetch questions + options, ordered by question_number
- `getQuestionCounts(List<String> examIds)` → `Map<String, int>` — batch count soal per exam
- `saveQuestions(String examId, List mcQuestions, List essayQuestions)` — insert soal + options baru (dipakai creation)
- `updateQuestions(String examId, List mcQuestions, List essayQuestions)` — complex CRUD: delete removed, update existing, insert new (dipakai edit)

### `teacher_session_service.dart`
- `getExamSessions(String examId)` → `List<Map<String, dynamic>>` — fetch sessions + enrich user data (students table → users table → fallback)
- `endStudentSession(String sessionId)` — update status → Completed, end_time → now
- `getExamStatistics(String examId)` → `Map<String, dynamic>` — total/completed participants + avg score (return fallback, tidak throw)

### `teacher_dashboard_service.dart`
- `getDashboardStats()` → `Map<String, dynamic>` — semua stats dashboard teacher
- `getSystemActivities({int limit = 10})` → `List<Map<String, dynamic>>` — sessions + results terbaru dengan timeAgo
- `getRecentActivities()` → `List<Map<String, dynamic>>` — activities dengan warna (dipindah dari service lama)
- `_formatTimeAgo(String dateTimeString)` → `String` — private helper (tetap di service ini)

---

## 5. Mapping Notifier → Service (Import)

| Notifier | Import service baru | Import dihapus |
|---|---|---|
| `dashboard_notifier` | `teacher/teacher_dashboard_service.dart` | `teacher_exam_service.dart` (lama) |
| `exams_notifier` | `teacher/teacher_exam_service.dart` + `teacher/teacher_question_service.dart` | `supabase_flutter` |
| `exam_creation_notifier` | `teacher/teacher_exam_service.dart` + `teacher/teacher_question_service.dart` | `supabase_flutter`, `teacher_exam_service.dart` (lama) |
| `exam_edit_notifier` | `teacher/teacher_exam_service.dart` + `teacher/teacher_question_service.dart` | `supabase_flutter` |
| `exam_detail_notifier` | `teacher/teacher_exam_service.dart` + `teacher/teacher_question_service.dart` + `teacher/teacher_session_service.dart` | `supabase_flutter` |
| `exam_monitor_notifier` | `teacher/teacher_exam_service.dart` + `teacher/teacher_session_service.dart` | `supabase_flutter` |

---

## 6. Error Handling

- Semua service method **throw Exception** kalau gagal — notifier yang catch dan update `state.errorMessage`
- **Pengecualian:** `getExamStatistics` return fallback (tidak throw) karena dipanggil dalam loop di `getDashboardStats` — 1 exam gagal tidak boleh abort semua stats
- Notifier tidak lagi punya `_supabase` static field

---

## 7. Yang Tidak Berubah

- `Uint8List` / `File` / `FilePicker` tetap di notifier (UI concern, bukan SQL)
- Logic filter (`_applyFilters`, `updateSearchQuery`, dsb) tetap di `exams_notifier`
- Format helpers di notifier (`formatDateTime`, `formatDuration`, `getSessionDurationSeconds`) tetap di notifier (display concern)
- `ExamCreationState`, `ExamEditState`, dsb tidak berubah strukturnya

---

## 8. Urutan Implementasi

1. Buat folder `lib/services/teacher/`
2. Buat `teacher_dashboard_service.dart` (pindah dari lama, minimal perubahan)
3. Buat `teacher_session_service.dart` (pindah + SQL baru dari monitor + detail notifier)
4. Buat `teacher_question_service.dart` (SQL dari creation + edit notifier)
5. Buat `teacher_exam_service.dart` (pindah + SQL baru dari semua notifier)
6. Update `dashboard_notifier` — ganti import
7. Update `exams_notifier` — hapus SQL, call service
8. Update `exam_creation_notifier` — hapus SQL, call service
9. Update `exam_edit_notifier` — hapus SQL, call service
10. Update `exam_detail_notifier` — hapus SQL, call service
11. Update `exam_monitor_notifier` — hapus SQL, call service
12. Hapus `lib/services/teacher_exam_service.dart` lama
