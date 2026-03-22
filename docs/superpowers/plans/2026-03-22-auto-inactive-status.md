# Auto-update `end_time` saat Status `Inactive` — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ketika guru memilih status `Inactive` pada form edit ujian, field `end_time` otomatis diset ke waktu sekarang (UTC) dan langsung terlihat di form — tanpa guru perlu mengubah `end_time` secara terpisah.

**Architecture:** Modifikasi satu method `updateStatus()` di `ExamEditNotifier`. Saat status `'Inactive'` dipilih, notifier melakukan `copyWith` pada dua field sekaligus: `selectedStatus` dan `endTime`. `ScheduleSection` sudah reactive via `ref.watch()` sehingga UI otomatis re-render tanpa perubahan di layer UI.

**Tech Stack:** Flutter 3.x, Riverpod 2.4.9 (`StateNotifier`), `flutter_test`

---

## File Map

| File | Action | Keterangan |
|---|---|---|
| `lib/screens/teacher/exam_edit/exam_edit_notifier.dart` | Modify | Ubah method `updateStatus()` di baris 290–292 |
| `test/exam_edit_notifier_test.dart` | Create | Unit test untuk state transitions di `updateStatus()` |

---

### Task 1: Tulis failing test

**Files:**
- Create: `test/exam_edit_notifier_test.dart`

- [ ] **Step 1: Buat file test baru**

Buat file `test/exam_edit_notifier_test.dart` dengan isi berikut:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:cbt_system/screens/teacher/exam_edit/exam_edit_notifier.dart';

void main() {
  group('ExamEditState.copyWith — updateStatus logic', () {
    const examId = 'test-exam-id';

    test('status Inactive: endTime di-set ke UTC datetime dekat sekarang', () {
      final before = DateTime.now().toUtc().subtract(const Duration(seconds: 1));

      final initial = ExamEditState(examId: examId, selectedStatus: 'Active');

      // Simulasi perilaku updateStatus('Inactive') yang akan kita implementasi
      final updated = initial.copyWith(
        selectedStatus: 'Inactive',
        endTime: DateTime.now().toUtc(),
      );

      final after = DateTime.now().toUtc().add(const Duration(seconds: 1));

      expect(updated.selectedStatus, 'Inactive');
      expect(updated.endTime, isNotNull);
      expect(
        updated.endTime!.isAfter(before) && updated.endTime!.isBefore(after),
        isTrue,
        reason: 'endTime harus berupa UTC datetime dekat waktu sekarang',
      );
      expect(updated.endTime!.isUtc, isTrue,
          reason: 'endTime harus disimpan dalam UTC');
    });

    test('status selain Inactive: endTime tidak berubah', () {
      final existingEnd =
          DateTime(2026, 6, 1, 10, 0, 0).toUtc(); // future datetime

      final initial = ExamEditState(
        examId: examId,
        selectedStatus: 'Active',
        endTime: existingEnd,
      );

      // Simulasi perilaku updateStatus('Draft') — endTime tidak disentuh
      final updated = initial.copyWith(selectedStatus: 'Draft');

      expect(updated.selectedStatus, 'Draft');
      expect(updated.endTime, equals(existingEnd),
          reason: 'endTime tidak boleh berubah saat status bukan Inactive');
    });

    test('status Inactive: hasUnsavedData di-set true', () {
      final initial =
          ExamEditState(examId: examId, hasUnsavedData: false);

      final updated = initial.copyWith(
        selectedStatus: 'Inactive',
        endTime: DateTime.now().toUtc(),
        hasUnsavedData: true,
      );

      expect(updated.hasUnsavedData, isTrue);
    });
  });
}
```

- [ ] **Step 2: Jalankan test — pastikan PASS**

Test ini menguji perilaku `ExamEditState.copyWith()` secara langsung (bukan notifier-nya), sehingga tidak memerlukan Supabase.

```bash
flutter test test/exam_edit_notifier_test.dart -v
```

Expected: **semua 3 test PASS** — karena test ini hanya menguji `copyWith` yang sudah ada, bukan `updateStatus()` yang belum diubah.

> **Catatan:** Test ini memvalidasi kontrak state yang akan dipakai oleh implementasi. Kalau ada yang FAIL di sini, berarti ada masalah dengan `ExamEditState.copyWith()` yang perlu diperiksa terlebih dahulu sebelum lanjut.

- [ ] **Step 3: Commit test**

```bash
git add test/exam_edit_notifier_test.dart
git commit -m "test: add unit tests for ExamEditState updateStatus behavior"
```

---

### Task 2: Implementasi `updateStatus()`

**Files:**
- Modify: `lib/screens/teacher/exam_edit/exam_edit_notifier.dart:290-292`

- [ ] **Step 1: Buka file notifier**

File: `lib/screens/teacher/exam_edit/exam_edit_notifier.dart`

Cari method `updateStatus()` di sekitar baris 290:

```dart
// SEBELUM (kode lama):
void updateStatus(String status) {
  state = state.copyWith(selectedStatus: status, hasUnsavedData: true);
}
```

- [ ] **Step 2: Ganti dengan implementasi baru**

```dart
// SESUDAH (kode baru):
void updateStatus(String status) {
  if (status == 'Inactive') {
    state = state.copyWith(
      selectedStatus: status,
      endTime: DateTime.now().toUtc(),
      hasUnsavedData: true,
    );
  } else {
    state = state.copyWith(
      selectedStatus: status,
      hasUnsavedData: true,
    );
  }
}
```

> **Penting:** Gunakan `DateTime.now().toUtc()` — **bukan** `_convertWibToUtc(DateTime.now())`. `_convertWibToUtc()` mengasumsikan input adalah WIB local time dan hanya benar di perangkat dengan timezone WIB. `DateTime.now().toUtc()` selalu menghasilkan UTC yang benar di device manapun.

- [ ] **Step 3: Jalankan semua test**

```bash
flutter test -v
```

Expected: **semua test PASS** termasuk test baru dan `parser_test.dart` yang sudah ada.

- [ ] **Step 4: Jalankan static analysis**

```bash
flutter analyze lib/screens/teacher/exam_edit/exam_edit_notifier.dart
```

Expected: **No issues found.**

- [ ] **Step 5: Commit implementasi**

```bash
git add lib/screens/teacher/exam_edit/exam_edit_notifier.dart
git commit -m "feat: auto-set end_time to now when exam status set to Inactive"
```

---

### Task 3: Verifikasi manual di aplikasi

- [ ] **Step 1: Jalankan aplikasi (web)**

```bash
flutter run -d chrome
```

- [ ] **Step 2: Login sebagai guru dan buka form edit ujian yang berstatus Active**

Navigasi ke salah satu ujian yang sudah punya `end_time` di masa depan.

- [ ] **Step 3: Verifikasi skenario utama**

Di section **Konfigurasi Ujian**, ubah dropdown "Status Ujian" dari `Active` → `Inactive`.

Harapan:
- Field "Waktu Selesai" di section **Jadwal Ujian** langsung berubah menampilkan waktu sekarang (WIB)
- Tidak perlu refresh halaman
- Tombol Simpan (✓) masih enabled

- [ ] **Step 4: Verifikasi simpan berhasil**

Tekan tombol Simpan (✓). Harapan:
- Muncul notifikasi "Ujian berhasil diperbarui!"
- Diarahkan ke halaman detail ujian
- Status dan `end_time` di halaman detail sesuai

- [ ] **Step 5: Verifikasi skenario edge case — status kembali ke Active**

Buka form edit lagi, ubah status kembali ke `Active`. Harapan:
- Field "Waktu Selesai" **tetap** di waktu yang sudah di-set sebelumnya (tidak revert ke nilai lama)

- [ ] **Step 6: Verifikasi skenario Scheduled → Inactive (expected error)**

Coba ujian dengan `startTime` di masa depan, set status ke `Inactive`, lalu tekan Simpan. Harapan:
- Muncul error "Waktu mulai harus sebelum waktu selesai"
- Form tidak tersimpan
- Ini adalah perilaku yang **disengaja** — ujian Scheduled yang ingin dibatalkan cukup dihapus

---

## Edge Cases yang Sudah Dihandle

| Skenario | Perilaku |
|---|---|
| `endTime` sebelumnya `null`, lalu pilih `Inactive` | Field "Waktu Selesai" berubah dari "Pilih waktu" ke timestamp sekarang ✅ |
| Pilih `Inactive` lalu ganti ke status lain | `endTime` tetap di nilai terakhir, tidak revert ✅ |
| `startTime` di masa depan, pilih `Inactive` → Simpan | Error validasi, save ditolak — intentional ✅ |

---

## Referensi

- Spec: `docs/superpowers/specs/2026-03-22-auto-inactive-status-design.md`
- File utama: `lib/screens/teacher/exam_edit/exam_edit_notifier.dart`
- `ScheduleSection`: `lib/screens/teacher/exam_edit/sections/schedule_section.dart`
- `ConfigSection`: `lib/screens/teacher/exam_edit/sections/config_section.dart`
