# Refactoring Design: StudentSubjectDetailScreen

**Tanggal:** 2026-04-10
**Branch:** refactor/student-subject-detail
**Blueprint:** docs/superpowers/Blueprints/refactoring-screen-blueprint.md
**File Target:** lib/screens/student/student_subject_detail_screen.dart (575 baris)

---

## Kondisi Refactor Terpenuhi

- [x] File screen > 500 baris (575 baris)
- [x] Ada lebih dari 3 section UI (exam list, 2 jenis card, empty state, error state, bottom nav)
- [x] Ada logika bisnis langsung di widget (`_loadExams`, `_formatDate`, `_convertUtcToWib`, `_getBackgroundIconSize`)
- [x] Sulit memahami isi file tanpa membaca dari atas ke bawah

---

## Struktur Target

```
lib/screens/student/student_subject_detail/
├── student_subject_detail_screen.dart     (~120 baris)
├── student_subject_detail_notifier.dart   (~130 baris)
└── sections/
    ├── bottom_nav_section.dart            (~50 baris)
    └── exam_list/
        ├── exam_list_section.dart         (~60 baris)
        ├── completed_exam_card.dart       (~120 baris)
        └── incomplete_exam_card.dart      (~80 baris)
```

`exam_list` menggunakan subfolder karena memiliki 2 file pendukung (2 jenis card),
sesuai aturan blueprint: "Section kompleks punya subfolder sendiri jika memiliki >1 file pendukung."

---

## State

```dart
class StudentSubjectDetailState {
  final String subjectId;        // required, dari route param
  final String subjectName;      // default: 'Mata Pelajaran'
  final String subjectIcon;      // default: 'subject'
  final List<Map<String, dynamic>> exams;
  final bool isLoading;
  final String? errorMessage;    // null-passthrough di copyWith
}
```

---

## Notifier

**Provider type:** `autoDispose.family<StudentSubjectDetailNotifier, StudentSubjectDetailState, String>`
— karena butuh `subjectId` dari route param (pola sama dengan `studentResultDetailProvider`).

**Methods:**
- `loadData()` — load subject lalu exams secara sequential (exams bergantung pada subjectId, bukan subject data, jadi bisa dioptimasi ke parallel jika mau — tapi untuk konsistensi dengan kode lama, sequential)
- `refresh()` — dipanggil oleh RefreshIndicator

**Static helpers (pindah dari screen):**
- `static Color getScoreColor(double percentage)` — logika warna berdasarkan persentase
- `static String formatDate(String dateString)` — format tanggal ke WIB
- `static DateTime convertUtcToWib(DateTime utc)` — konversi UTC +7

**Constructor forTest:** tersedia untuk unit test tanpa Supabase.

---

## Screen

- `ConsumerWidget` (bukan `StatefulWidget` — tidak ada state lokal)
- Scaffold + AppBar dengan `state.subjectName`
- Background icon overlay inline (structural UI, bukan section)
- `_buildBody()` private method — dispatch ke `ExamListSection`, loading, atau state handler
- `_buildErrorState()` private method — per blueprint rule #10
- `_buildEmptyState()` private method — per blueprint rule #10
- `bottomNavigationBar: const BottomNavSection()` — mobile only
- Web layout: `automaticallyImplyLeading: false`
- `ResponsiveLayoutWrapper` tetap digunakan

---

## Sections

### `bottom_nav_section.dart`
- `ConsumerWidget`, `currentIndex: 2` (Mata Pelajaran)
- Navigasi: dashboard(0), exams(1), courses(2), profile(3)

### `exam_list/exam_list_section.dart`
- `ConsumerWidget`
- `ListView.builder` dari `state.exams`
- Dispatch: jika `exam['student_results']` tidak kosong → `CompletedExamCard`, sebaliknya → `IncompleteExamCard`

### `exam_list/completed_exam_card.dart`
- `ConsumerWidget`
- Menerima `exam` data via constructor (data object, bukan state field — ini bukan prop drilling karena card adalah presentational widget per-item list)
- Menampilkan: judul, score badge (warna dari `StudentSubjectDetailNotifier.getScoreColor()`), subject, durasi, tanggal dikerjakan, progress bar
- `onTap`: `context.go('/student/result/$resultId')`

### `exam_list/incomplete_exam_card.dart`
- `ConsumerWidget`
- Menerima `exam` data via constructor (sama seperti completed card)
- Menampilkan: judul, badge "Telah Berakhir", subject, durasi

---

## Keputusan Desain

| Topik | Keputusan | Alasan |
|---|---|---|
| Provider type | `autoDispose.family<..., String>` | Butuh `subjectId` dari route param |
| `_formatDate` + `_convertUtcToWib` | Static method di notifier | Business/data logic, bukan UI |
| Score color logic | `static getScoreColor()` di notifier | Logic terkait data, reusable |
| Navigasi di card | `context.go()` di card widget | UI navigation, bukan business logic |
| Error/Empty state | Private method di screen | Rule #10 blueprint — sederhana, jarang tampil |
| Background icon size | Inline di screen | Helper UI murni, tidak perlu ke notifier |
| Card constructor param | `final Map<String, dynamic> exam` | Per-item presentational widget, bukan prop drilling state |
| `_getBackgroundIconSize` | Inline helper di screen | Pure UI calculation, bukan business logic |

---

## Router Update

```dart
// app_router.dart — ganti import
// Dari:
import 'screens/student/student_subject_detail_screen.dart';
// Ke:
import 'screens/student/student_subject_detail/student_subject_detail_screen.dart';
```

Provider di screen menggunakan `.family`:
```dart
final state = ref.watch(studentSubjectDetailProvider(widget.subjectId));
```

---

## Urutan Implementasi (per Blueprint)

1. **Fase 1** — Setup folder + `student_subject_detail_notifier.dart` + `dart analyze`
2. **Fase 2** — Buat sections (bottom_nav → incomplete_card → completed_card → exam_list_section)
3. **Fase 3** — Buat `student_subject_detail_screen.dart` baru di dalam folder
4. **Fase 4** — Update `app_router.dart`, test manual
5. **Fase 5** — Dokumentasi, hapus file lama, update blueprint riwayat

---

## Dokumentasi Fitur

Akan ditulis di: `docs/Fitur/Student/student_subject_detail_refactor_design.md`
