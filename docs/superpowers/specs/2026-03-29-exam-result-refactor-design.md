# Design Spec: ExamResultScreen Refactor
**Tanggal:** 2026-03-29
**Blueprint:** `docs/superpowers/Blueprints/refactoring-screen-blueprint.md`
**File asal:** `lib/screens/student/exam_result_screen.dart` (308 baris)

---

## Latar Belakang

`exam_result_screen.dart` memenuhi 2 kondisi refactor dalam blueprint:

- ❌ > 500 baris (hanya 308 baris)
- ✅ > 3 section UI berbeda (score card, stats row 1, stats row 2, action button, empty state)
- ❌ Ada dialog yang bisa berdiri sendiri
- ✅ Business logic langsung di widget: `_loadExamResult()`, `_getScoreColor()`, `_getScoreMessage()` — semuanya di dalam widget state, bukan Notifier
- ❌ Sulit dipahami tanpa baca dari atas ke bawah

**2 kondisi terpenuhi → layak direfactor.**

**Masalah yang ditemukan:**
- `_isLoading` dan `_examResult` dikelola via `setState` — tidak menggunakan Riverpod StateNotifier
- Helper `_getScoreColor()` dan `_getScoreMessage()` mengandung business rule (threshold skor) yang seharusnya di Notifier
- Kode yang dikomentari (`//final percentage`, `// 'dari 100'`) perlu dibersihkan

---

## Struktur Folder Target

```
lib/screens/student/exam_result/
├── exam_result_screen.dart       # Scaffold + AppBar + switch state → sections + empty state
├── exam_result_notifier.dart     # ExamResultState + ExamResultNotifier + provider
└── sections/
    ├── score_card_section.dart   # Lingkaran skor + pesan motivasi
    └── stats_section.dart        # 4 stat cards + tombol action
```

Tidak ada subfolder karena tidak ada section dengan >1 file pendukung.

---

## State

```dart
class ExamResultState {
  final Map<String, dynamic>? examResult;
  final bool isLoading;

  const ExamResultState({
    this.examResult,
    this.isLoading = false,
  });

  ExamResultState copyWith({
    Map<String, dynamic>? examResult,
    bool? isLoading,
  }) {
    return ExamResultState(
      examResult: examResult ?? this.examResult,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}
```

**Catatan copyWith:**
- `examResult` menggunakan `??` karena tidak ada skenario "hapus hasil" — null hanya berarti "belum dimuat"
- Tidak ada field `errorMessage` di state — error ditampilkan via `notificationProvider` (sama seperti screen asli)

---

## Notifier

**Class:** `ExamResultNotifier extends StateNotifier<ExamResultState>`
**Provider:** `examResultProvider` — `StateNotifierProvider.autoDispose.family<ExamResultNotifier, ExamResultState, String>`
**Debug prefix:** `[ExamResult]` — digunakan konsisten di semua `debugPrint`

```dart
final examResultProvider = StateNotifierProvider.autoDispose
    .family<ExamResultNotifier, ExamResultState, String>(
  (ref, examId) => ExamResultNotifier(ref, examId),
);
```

**Alasan family:** `examId` datang dari parameter navigasi screen — notifier harus menerima examId saat dibuat agar bisa langsung `loadExamResult()` di constructor tanpa menunggu screen memanggil method secara eksplisit.

### Method Groups

#### GROUP: Inisialisasi

- `loadExamResult()` — dipanggil di constructor. Ambil data via `ExamService.getExamResult(_examId)`, set state. Error → `notificationProvider.showError()`

#### GROUP: Helper (static)

- `static Color getScoreColor(double percentage)` — threshold: `>= 81` hijau, `>= 75` biru, `< 75` merah
- `static String getScoreMessage(double percentage)` — threshold: `>= 81` "Sangat Baik!", `>= 75` "Baik!", `< 75` "Perlu perbaikan."

Helper ini **static** agar bisa dipanggil dari section widget tanpa instance notifier.

---

## Screen

**Class:** `ExamResultScreen extends ConsumerWidget`

Alasan `ConsumerWidget` (bukan `ConsumerStatefulWidget`): screen read-only, tidak ada `TextEditingController`, tidak ada `GlobalKey<FormState>` — tidak ada widget-level state yang diperlukan.

**Tidak ada `PopScope`** — screen read-only, tidak ada unsaved data. Pengecualian blueprint rule 11 yang justified (sama dengan ExamListScreen student).

**build():**
- `Scaffold` dengan `AppBar` "Hasil Ujian" + `IconButton` home → `/student/exams`
- Body logic (urutan cek):
  1. `state.isLoading` → `CircularProgressIndicator`
  2. `state.examResult == null` → `_buildNoResultState()` (private method — blueprint rule 10)
  3. else → `SingleChildScrollView` berisi `ScoreCardSection` + `StatsSection`

**Private methods di screen (blueprint rule 10):**
- `_buildNoResultState(BuildContext context)` — icon quiz, teks "Hasil Tidak Tersedia", tombol "Kembali ke Beranda"

---

## Sections

### `score_card_section.dart`

```
// FILE   : score_card_section.dart
// SECTION: Score Card
// Fungsi : Menampilkan lingkaran skor besar + pesan motivasi
// State  : ExamResultState via examResultProvider(examId)
// Methods: (read-only)
```

- `ConsumerWidget` dengan constructor parameter: `final String examId`
  - Pengecualian rule 3 yang justified: diperlukan untuk watch family provider `examResultProvider(examId)` — bukan state data
- Akses data: `state.examResult!['percentage']`
- Lingkaran skor: `Container` 120×120 dengan warna dari `ExamResultNotifier.getScoreColor(score)`
- Teks skor: `'$score'` (double ditampilkan as-is, tanpa `.toStringAsFixed`)
- Pesan motivasi: `ExamResultNotifier.getScoreMessage(score)`

### `stats_section.dart`

```
// FILE   : stats_section.dart
// SECTION: Statistics + Action
// Fungsi : 4 stat cards (benar/salah/total/persentase) + tombol kembali
// State  : ExamResultState via examResultProvider(examId)
// Methods: (read-only)
```

- `ConsumerWidget` dengan constructor parameter: `final String examId`
  - Pengecualian rule 3 yang justified: sama seperti ScoreCardSection
- 4 stat cards dalam 2 Row:
  - Row 1: "Jawaban Benar" (`correctAnswers`, hijau) + "Jawaban Salah" (`totalQuestions - correctAnswers`, merah)
  - Row 2: "Total Soal" (`totalQuestions`, biru) + "Persentase" (`'${score.toStringAsFixed(1)}%'`, kuning)
- Helper `_buildStatCard()` sebagai private method di dalam section ini
- Tombol "Kembali ke Daftar Ujian" → `context.go('/student/exams')`

---

## Alur Data

```
ExamResultNotifier (constructor) — menerima examId
  → loadExamResult()
    → ExamService.getExamResult(examId)
    → state = copyWith(examResult: result, isLoading: false)
    → Error → notificationProvider.showError()

Screen build()
  → ref.watch(examResultProvider(widget.examId))
  → isLoading → CircularProgressIndicator
  → examResult == null → _buildNoResultState()
  → else → ScoreCardSection(examId) + StatsSection(examId)

ScoreCardSection / StatsSection
  → ref.watch(examResultProvider(examId))
  → Baca state.examResult secara langsung (sudah pasti non-null karena screen sudah cek)
```

---

## Error Handling

- Error saat load → `notificationProvider.showError('Gagal memuat hasil: ${e.toString()}')` — sama seperti perilaku screen asli
- `state.examResult` tetap `null` jika load gagal → screen tampilkan `_buildNoResultState()` (parity dengan perilaku asli)

---

## Urutan Implementasi (sesuai blueprint)

1. **Fase 1** — Buat folder + `exam_result_notifier.dart` (State + Notifier + provider), `dart analyze`
2. **Fase 2** — Buat sections:
   - `score_card_section.dart`
   - `stats_section.dart`
   - (verifikasi `dart analyze` tiap file)
3. **Fase 3** — Buat `exam_result_screen.dart`, `dart analyze`
4. **Fase 4** — Update `app_router.dart`, test manual
5. **Fase 5** — Hapus file lama, tulis feature doc, update blueprint history, commit

---

## Checklist Selesai

```
□ dart analyze tanpa error atau warning baru
□ Semua fitur screen lama berjalan di screen baru:
  □ Loading indicator muncul saat load
  □ Skor ditampilkan dalam lingkaran dengan warna yang sesuai threshold
  □ 4 stat cards tampil dengan nilai yang benar
  □ Pesan motivasi muncul sesuai threshold skor
  □ Tombol home di AppBar → /student/exams
  □ Tombol "Kembali ke Daftar Ujian" → /student/exams
  □ Empty state muncul jika examResult null
  □ Error load → notifikasi error muncul
□ File lama lib/screens/student/exam_result_screen.dart sudah dihapus
□ Route sudah mengarah ke lib/screens/student/exam_result/exam_result_screen.dart
□ docs/Fitur/Student/exam_result_refactor_design.md sudah dibuat
□ Tabel riwayat di refactoring-screen-blueprint.md sudah diupdate
□ Commit sudah dibuat
```
