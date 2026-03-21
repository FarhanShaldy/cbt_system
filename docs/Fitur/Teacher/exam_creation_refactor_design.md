# Exam Creation Screen — Refactor Design
**Tanggal:** 2026-03-21
**Status:** Selesai Diimplementasi

## Overview

`exam_creation_screen.dart` telah direfactor dari file monolitik (±2.473 baris) menjadi 11 file terstruktur menggunakan pendekatan **Riverpod StateNotifier + Feature Folder**.

## Perbandingan Sebelum & Sesudah

| | Sebelum | Sesudah |
|---|---|---|
| Jumlah file | 1 | 11 |
| Total baris | ±2.473 | ±2.356 |
| State management | Local StatefulWidget + setState | Riverpod StateNotifier |
| Provider | — | `examCreationProvider` (autoDispose) |
| Lokasi file | `lib/screens/teacher/exam_creation_screen.dart` | `lib/screens/teacher/exam_creation/` |

## Struktur Folder

```
lib/screens/teacher/exam_creation/
├── exam_creation_screen.dart          # Entry point, ~144 baris
├── exam_creation_notifier.dart        # State + business logic, ~1.017 baris
└── sections/
    ├── basic_info_section.dart        # ~61 baris
    ├── config_section.dart            # ~141 baris
    ├── schedule_section.dart          # ~83 baris
    ├── settings_section.dart          # ~46 baris
    ├── status_indicator_section.dart  # ~122 baris
    ├── file_upload_section.dart       # ~256 baris
    └── questions/
        ├── question_section.dart      # ~192 baris
        ├── mc_question_dialog.dart    # ~141 baris
        └── essay_question_dialog.dart # ~153 baris
```

## Tanggung Jawab Tiap File

| File | Tanggung Jawab |
|---|---|
| `exam_creation_screen.dart` | Scaffold, AppBar, Form wrapper, PopScope, susunan sections, `_handleSubmit()`, `_handleBack()` |
| `exam_creation_notifier.dart` | `ExamCreationState`, `ExamCreationNotifier`, semua Supabase calls, file parsing, `hasUnsavedData` |
| `basic_info_section.dart` | Form judul dan deskripsi ujian |
| `config_section.dart` | Dropdown mapel, kelas, jenis ujian, tipe ujian, durasi, status |
| `schedule_section.dart` | Date/time picker waktu mulai & selesai (WIB ↔ UTC) |
| `settings_section.dart` | Toggle acak soal + tampilkan hasil langsung |
| `status_indicator_section.dart` | Panel status saat ini (warna + ikon + deskripsi) |
| `question_section.dart` | Orchestrator render MC / Essay / Campuran + weight input |
| `mc_question_dialog.dart` | Dialog tambah & edit soal pilihan ganda |
| `essay_question_dialog.dart` | Dialog tambah & edit soal essay — enkoding keyword ke `options` rows |
| `file_upload_section.dart` | Upload file soal (.txt/.docx), parsing, preview soal hasil parse |

## Perbedaan dengan Screen Lama

1. **State management**: Menggunakan `StateNotifier` — state terpusat, tidak tersebar di `setState()`
2. **hasUnsavedData**: Fitur baru — dialog konfirmasi saat user menekan back dengan data belum tersimpan
3. **PopScope**: Menangkap gesture back Android/iOS sehingga unsaved data check selalu berjalan
4. **File instances di Notifier**: Raw file bytes/File object disimpan sebagai instance variable Notifier (bukan di state), karena bersifat sementara
5. **No TextEditingController di screen**: Semua text field dikelola via `onChanged` ke notifier

## Konvensi Sections

Semua sections adalah `ConsumerWidget` tanpa constructor parameter — cukup `super.key`:

```dart
class BasicInfoSection extends ConsumerWidget {
  const BasicInfoSection({super.key});

  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(examCreationProvider);
    final notifier = ref.read(examCreationProvider.notifier);
    // ...
  }
}
```

> Berbeda dengan `exam_edit`, sections di sini **tidak membutuhkan `examId`** karena provider bukan family — satu provider untuk satu instance creation screen.

## Provider Definition

```dart
final examCreationProvider =
    StateNotifierProvider.autoDispose<ExamCreationNotifier, ExamCreationState>(
  (ref) => ExamCreationNotifier(ref),
);
```

`autoDispose` memastikan state bersih saat user keluar halaman. Provider bukan `family` karena tidak ada ID dokumen — state dibuat fresh setiap kali halaman dibuka.

## Auto-kalkulasi mc_weight

Saat submit, `mc_weight` dihitung otomatis berdasarkan soal yang ada:

| Kondisi | mc_weight |
|---|---|
| Hanya soal MC (essay kosong) | 100 |
| Hanya soal Essay (MC kosong) | 0 |
| Keduanya kosong | 50 (default) |
| Keduanya ada soal | `state.mcWeight` (input user) |

## Penanganan Timezone

Semua DateTime di state disimpan dalam **UTC**. Konversi WIB ↔ UTC dilakukan di Notifier:

```dart
// WIB → UTC (masuk ke state)
updateStartTime(DateTime wibTime) {
  state = state.copyWith(startTime: wibTime.subtract(const Duration(hours: 7)));
}

// UTC → WIB (untuk tampilan di widget)
DateTime toWib(DateTime utc) => utc.add(const Duration(hours: 7));
```
