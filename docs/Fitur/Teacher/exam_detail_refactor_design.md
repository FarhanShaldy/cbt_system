# Refactor: TeacherExamDetailScreen

**Tanggal:** 2026-03-22
**Screen lama:** `lib/screens/teacher/exam_detail_screen.dart` (823 baris, dihapus)
**Screen baru:** `lib/screens/teacher/exam_detail/` (folder)

## Struktur Baru

```
lib/screens/teacher/exam_detail/
├── exam_detail_screen.dart       # ConsumerWidget, ~150 baris
├── exam_detail_notifier.dart     # StateNotifier + autoDispose.family, ~180 baris
└── sections/
    ├── exam_info_section.dart    # Info ujian + status badge + info grid
    ├── questions_section.dart    # Soal MC & Essay (collapsible)
    └── sessions_section.dart     # Sesi siswa + status + skor
```

## Perubahan Penting

- Provider menggunakan `autoDispose.family<..., String>` — examId dioper sebagai parameter
- `deleteExam()` mengembalikan `bool` — navigasi ditangani di screen setelah dapat result
- Back navigation: dari `context.go('/teacher/exams')` → `context.pop()` (lebih konvensional)
- Expand/collapse state soal dipindahkan ke Notifier (dari local StatefulWidget state)

## Catatan Schema DB

- `student_exam_sessions` **tidak memiliki kolom `score`** — skor disimpan di tabel `student_results`
- Query sessions menggunakan join: `student_results(score)` untuk mengambil skor via relasi `session_id`
- Nilai status di DB: `'In Progress'`, `'Completed'`, `'Terminated'` (title case, bukan lowercase)
- Status mapping di `sessions_section.dart` menggunakan nilai DB yang benar
