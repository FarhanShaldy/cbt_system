# StudentResultDetailScreen Refactor Design

**Tanggal:** 2026-04-10
**Blueprint:** `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`
**Plan:** `docs/superpowers/plans/2026-04-10-student-result-detail-refactor.md`

## Motivasi

File asli `student_result_detail_screen.dart` (641 baris) memenuhi syarat refactoring:
- > 500 baris
- Ada 4 section UI berbeda
- Business logic (cek review availability) langsung di widget build
- State management dengan setState di StatefulWidget

## Struktur Folder Baru

```
lib/screens/student/student_result_detail/
├── student_result_detail_screen.dart       # Scaffold + AppBar + section dispatch (~120 baris)
├── student_result_detail_notifier.dart     # State + business logic (~160 baris)
└── sections/
    ├── score_overview_section.dart          # Kartu nilai, grade, persentase
    ├── exam_details_section.dart            # Tabel 11 baris detail ujian
    ├── performance_analysis_section.dart    # Kartu benar/salah + progress bar
    └── answer_review_section.dart           # Tombol review jawaban
```

## Keputusan Desain

### Provider Family
`studentResultDetailProvider` menggunakan `autoDispose.family<..., String>` karena
`resultId` berasal dari route param. Setiap section menerima `resultId` sebagai
constructor param (bukan state — ini identifier, bukan prop drilling).

### Logika Review Availability
`checkReviewAvailability()` ada di notifier: menangani try/catch, menampilkan warning
via `notificationProvider`, dan return `bool`. Section yang memanggil, dan jika `true`
section melakukan navigasi ke `/student/review/$resultId`.

### `subjectId` Getter di State
`StudentResultDetailState` memiliki getter `subjectId` yang mengekstrak `subject_id`
dari nested map `result['exams']['subject_id']` secara type-safe. Ini mencegah
raw map traversal di screen layer (`_handleBack()`).

### `_formatDate` dan `_convertUtcToWib` sebagai Static Methods
Keduanya adalah pure formatting utilities tanpa akses ke `this`, sehingga dijadikan
`static` di `ExamDetailsSection` — satu-satunya konsumer.

### Static Methods yang Dapat Di-test
- `getScoreColor(double percentage)` — threshold warna score
- `formatTimeUntil(Duration)` — format teks waktu tersisa review (dengan edge case guard)

## Test Coverage
`test/student_result_detail_notifier_test.dart` — 11 test cases:
- `getScoreColor`: 3 groups (green/yellow/red thresholds)
- `formatTimeUntil`: 4 happy path + 2 edge cases (Duration.zero dan negatif)
- `forTest()` initialization: 2 tests (default state + null-passthrough)

## File Lama
`lib/screens/student/student_result_detail_screen.dart` — dihapus.
