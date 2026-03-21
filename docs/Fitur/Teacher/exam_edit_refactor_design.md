# Exam Edit Screen — Refactor Design
**Tanggal:** 2026-03-22
**Status:** Selesai Diimplementasi

## Overview

`exam_edit_screen.dart` telah direfactor dari file monolitik (±1.719 baris) menjadi 10 file terstruktur menggunakan pendekatan **Riverpod StateNotifier.family + Feature Folder**.

## Perbandingan Sebelum & Sesudah

| | Sebelum | Sesudah |
|---|---|---|
| Jumlah file | 1 | 10 |
| Total baris | ±1.719 | ±1.090 |
| State management | Local StatefulWidget + setState | Riverpod StateNotifier.family |
| Provider | — | `examEditProvider` (autoDispose.family) |
| Lokasi file | `lib/screens/teacher/exam_edit_screen.dart` | `lib/screens/teacher/exam_edit/` |

## Struktur Folder

```
lib/screens/teacher/exam_edit/
├── exam_edit_screen.dart              # Entry point, ~150 baris
├── exam_edit_notifier.dart            # State + business logic, ~350 baris
└── sections/
    ├── basic_info_section.dart        # ~60 baris
    ├── config_section.dart            # ~130 baris
    ├── schedule_section.dart          # ~70 baris
    ├── settings_section.dart          # ~50 baris
    ├── status_indicator_section.dart  # ~60 baris
    └── questions/
        ├── question_section.dart      # ~120 baris
        ├── mc_question_dialog.dart    # ~150 baris
        └── essay_question_dialog.dart # ~150 baris
```

## Tanggung Jawab Tiap File

| File | Tanggung Jawab |
|---|---|
| `exam_edit_screen.dart` | Scaffold, AppBar, PopScope, Form, susunan sections, `_handleBack()`, `_handleSubmit()` |
| `exam_edit_notifier.dart` | `ExamEditState`, `ExamEditNotifier`, semua Supabase calls, `_updateQuestions()`, `hasUnsavedData` |
| `basic_info_section.dart` | Form judul dan deskripsi ujian |
| `config_section.dart` | Dropdown mapel, kelas, jenis ujian, tipe ujian, durasi, status |
| `schedule_section.dart` | Date/time picker waktu mulai & selesai (WIB ↔ UTC) |
| `settings_section.dart` | Toggle acak soal + tampilkan hasil langsung |
| `status_indicator_section.dart` | Panel status saat ini (warna + ikon + deskripsi) |
| `question_section.dart` | Orchestrator render MC / Essay / Campuran + weight input |
| `mc_question_dialog.dart` | Dialog tambah & edit soal pilihan ganda |
| `essay_question_dialog.dart` | Dialog tambah & edit soal essay — enkoding keyword ke `options` rows |

## Perbedaan dengan Screen Lama

1. **State management**: Menggunakan `StateNotifier.family` — state terpusat, tidak tersebar di `setState()`
2. **hasUnsavedData**: Fitur baru — dialog konfirmasi saat user menekan back dengan data belum tersimpan
3. **PopScope**: Menangkap gesture back Android/iOS sehingga unsaved data check selalu berjalan
4. **Bug fix `_updateQuestions`**: `existingMaxNumber` sekarang mengecualikan IDs yang akan dihapus sebelum menghitung nomor soal baru
5. **No TextEditingController di screen**: Semua text field dikelola via `onChanged` ke notifier

## Konvensi Sections

Semua sections adalah `ConsumerWidget` yang menerima `examId` sebagai satu-satunya constructor parameter:

```dart
class BasicInfoSection extends ConsumerWidget {
  final String examId;
  const BasicInfoSection({super.key, required this.examId});

  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examEditProvider(examId));
    final notifier = ref.read(examEditProvider(examId).notifier);
    // ...
  }
}
```
