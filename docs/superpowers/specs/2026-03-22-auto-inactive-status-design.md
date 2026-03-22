# Design Spec: Auto-update `end_time` saat Status Ujian Diset `Inactive`

**Tanggal**: 2026-03-22
**Status**: Approved
**Scope**: `lib/screens/teacher/exam_edit/exam_edit_notifier.dart`

---

## Latar Belakang

Saat ini, status ujian dikelola sepenuhnya secara manual oleh guru. Jika guru ingin menghentikan ujian lebih awal, mereka harus:
1. Mengubah `end_time` ke waktu lampau, DAN
2. Mengubah status ke `Inactive`

Ini tidak efisien. Guru seharusnya cukup melakukan **satu aksi** untuk menghentikan ujian.

---

## Tujuan

Ketika guru memilih status `Inactive` pada form edit ujian:
- Field `end_time` otomatis diperbarui ke waktu **sekarang** (saat guru memilih)
- Perubahan **langsung terlihat** di form (field "Waktu Selesai" di `ScheduleSection`)
- Guru tidak perlu mengubah `end_time` secara terpisah
- Jika guru mengubah status kembali (misal ke `Active`), `end_time` **tetap** di nilai terakhir — guru yang ubah manual jika perlu

---

## Pendekatan

**One-way sync, client-side, via modifikasi `updateStatus()` di notifier.**

Logika ditempatkan di Flutter notifier (bukan database trigger), sehingga:
- Guru dapat melihat perubahan `end_time` di form *sebelum* menekan Simpan
- Guru masih bisa membatalkan perubahan (tidak jadi simpan)
- Tidak perlu setup database trigger di Supabase

---

## Perubahan File

### `lib/screens/teacher/exam_edit/exam_edit_notifier.dart`

Method `updateStatus()` dimodifikasi dari:

```dart
void updateStatus(String status) {
  state = state.copyWith(selectedStatus: status, hasUnsavedData: true);
}
```

Menjadi:

```dart
void updateStatus(String status) {
  if (status == 'Inactive') {
    state = state.copyWith(
      selectedStatus: status,
      endTime: _convertWibToUtc(DateTime.now()),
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

**Catatan implementasi:**
- `_convertWibToUtc(DateTime.now())` menggunakan method yang sudah ada di notifier: `wib.subtract(const Duration(hours: 7))`
- `state.endTime` disimpan dalam UTC, konsisten dengan field lainnya
- `ScheduleSection` sudah menggunakan `ref.watch()` sehingga akan otomatis re-render ketika `endTime` berubah — **tidak ada perubahan di UI layer**

---

## Alur Lengkap

```
Guru pilih "Inactive" di dropdown (config_section.dart)
        ↓
notifier.updateStatus('Inactive') dipanggil
        ↓
state.selectedStatus = 'Inactive'
state.endTime = DateTime.now() dikonversi ke UTC
state.hasUnsavedData = true
        ↓
ScheduleSection re-render otomatis via ref.watch()
→ Field "Waktu Selesai" menampilkan waktu sekarang (WIB)
        ↓
Guru tekan tombol Simpan (✓)
        ↓
submit() → Supabase UPDATE exams SET
  status = 'Inactive',
  end_time = <now UTC>,
  updated_at = <now>
WHERE id = examId
```

---

## Yang Tidak Berubah

- `config_section.dart` — tidak ada perubahan, `onChanged` tetap memanggil `notifier.updateStatus(v)`
- `schedule_section.dart` — tidak ada perubahan, sudah reactive via `ref.watch()`
- `submit()` di notifier — tidak ada perubahan, `state.endTime` sudah berisi nilai yang benar
- Database schema — tidak ada perubahan
- Supabase triggers — tidak ada perubahan

---

## Out of Scope

- Auto-update status dari sisi server (cron job / DB trigger) — sudah ada cron terpisah
- Perubahan dua arah (misal: ubah `end_time` ke masa lalu → auto `Inactive`) — tidak diimplementasi
- Revert `end_time` ke nilai semula jika status diubah kembali dari `Inactive` — tidak diimplementasi
