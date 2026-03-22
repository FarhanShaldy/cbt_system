# Refactor: ExamMonitorScreen

**Tanggal:** 2026-03-23
**Screen lama:** `lib/screens/teacher/exam_monitor_screen.dart` (871 baris, dihapus)
**Screen baru:** `lib/screens/teacher/exam_monitor/` (folder)

---

## Apa yang Dilakukan ExamMonitorScreen

ExamMonitorScreen adalah halaman monitoring ujian real-time untuk guru. Halaman ini
menampilkan tiga tab:

- **Aktif** — siswa yang sedang mengerjakan ujian (status `'In Progress'`)
- **Selesai** — siswa yang sudah menyelesaikan ujian (status `'Completed'`)
- **Semua** — seluruh peserta ujian tanpa filter

Fitur utama:
- Header ujian dengan ringkasan statistik (total peserta, sedang mengerjakan, selesai)
- Kartu sesi aktif: nama siswa, durasi pengerjaan, sisa waktu
- Kartu sesi selesai: nama siswa, waktu mulai/selesai, persentase nilai
- Tombol "Akhiri Sesi" untuk menghentikan sesi siswa secara paksa
- Auto-refresh data setiap 5 detik via timer polling

---

## Struktur Folder

```
lib/screens/teacher/exam_monitor/
├── exam_monitor_screen.dart          # ConsumerStatefulWidget, ~170 baris
├── exam_monitor_notifier.dart        # ExamMonitorState + StateNotifier, ~280 baris
└── sections/
    ├── exam_header_section.dart      # Header info ujian + stat cards
    ├── active_sessions_section.dart  # Tab sesi aktif
    ├── completed_sessions_section.dart # Tab sesi selesai
    ├── all_sessions_section.dart     # Tab semua sesi
    ├── empty_state_widget.dart       # Widget kosong generik
    └── session_cards/
        ├── active_session_card.dart      # Kartu sesi aktif
        ├── completed_session_card.dart   # Kartu sesi selesai
        └── end_session_dialog.dart       # Dialog konfirmasi akhiri sesi
```

---

## Keputusan Arsitektur

### 1. Timer Polling, bukan Supabase Realtime

Data sesi diperbarui setiap 5 detik menggunakan `Timer.periodic`. Pendekatan ini
dipilih karena lebih sederhana dan tidak memerlukan konfigurasi channel Supabase
Realtime. Polling dihentikan otomatis saat notifier di-dispose (via `autoDispose`).

```dart
// Di ExamMonitorNotifier.startPolling()
_pollingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
  loadExamData(examId);
});
```

### 2. autoDispose.family Provider

Provider menggunakan `StateNotifierProvider.autoDispose.family<..., String>` dengan
`examId` sebagai parameter family. Ini memastikan:
- State dibersihkan otomatis saat guru meninggalkan halaman
- Setiap `examId` memiliki instance state yang terisolasi
- Timer polling berhenti saat notifier di-dispose

```dart
final examMonitorProvider = StateNotifierProvider.autoDispose
    .family<ExamMonitorNotifier, ExamMonitorState, String>(
  (ref, examId) => ExamMonitorNotifier(ref, examId),
);
```

### 3. Normalisasi student_results

Supabase dapat mengembalikan `student_results` sebagai `List` atau `Map` tergantung
relasi. Notifier menormalisasi data ini ke `Map<String, dynamic>?` sebelum masuk state:

```dart
// Normalisasi di ExamMonitorNotifier._normalizeStudentResults()
if (data is List && data.isNotEmpty) return data.first as Map<String, dynamic>;
if (data is Map<String, dynamic>) return data;
return null;
```

### 4. Fallback Bertingkat untuk Data Siswa

Karena RLS (Row Level Security) membatasi akses guru ke tabel `users`, pengambilan
nama siswa menggunakan fallback bertingkat:
1. Coba via `students` table (join ke `users`) — akses lebih longgar untuk guru
2. Coba langsung ke `users` table
3. Fallback: tampilkan truncated UUID sebagai nama (`"Siswa abc12345..."`)

---

## File dan Tanggung Jawab

| File | Tanggung Jawab |
|---|---|
| `exam_monitor_screen.dart` | Scaffold, AppBar, TabBar, routing ke section |
| `exam_monitor_notifier.dart` | State management, Supabase calls, polling timer |
| `exam_header_section.dart` | Header info ujian + tiga stat card |
| `active_sessions_section.dart` | ListView sesi aktif atau empty state |
| `completed_sessions_section.dart` | ListView sesi selesai atau empty state |
| `all_sessions_section.dart` | ListView semua sesi, delegasi ke card masing-masing |
| `active_session_card.dart` | Kartu sesi aktif: nama, durasi, sisa waktu, tombol akhiri |
| `completed_session_card.dart` | Kartu sesi selesai: nama, waktu, persentase nilai |
| `end_session_dialog.dart` | Dialog konfirmasi + eksekusi akhiri sesi ke Supabase |
| `empty_state_widget.dart` | Widget generik untuk state kosong per tab |

---

## Catatan Schema DB

- `student_exam_sessions` tidak memiliki kolom `score` — skor ada di tabel `student_results`
- Query sessions menggunakan join: `student_results(percentage, score, grade, passed)`
- Nilai status di DB: `'In Progress'`, `'Completed'`, `'Terminated'` (title case)
- `remaining_time` disimpan dalam detik (bisa bertipe `int`, `double`, atau `String`)
