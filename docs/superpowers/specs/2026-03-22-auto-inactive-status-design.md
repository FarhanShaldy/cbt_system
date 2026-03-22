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

Hanya **1 file** yang berubah:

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

**Catatan implementasi — timezone:**
- Gunakan `DateTime.now().toUtc()` secara langsung, **bukan** `_convertWibToUtc(DateTime.now())`
- `_convertWibToUtc()` mengasumsikan input adalah WIB, sedangkan `DateTime.now()` mengembalikan local time perangkat yang bisa berbeda timezone di emulator/laptop developer
- `DateTime.now().toUtc()` selalu menghasilkan UTC yang benar, konsisten dengan field `endTime` lainnya di state

---

## Alur Lengkap

```
Guru pilih "Inactive" di dropdown (config_section.dart)
        ↓
notifier.updateStatus('Inactive') dipanggil
        ↓
state.selectedStatus = 'Inactive'
state.endTime = DateTime.now().toUtc()
state.hasUnsavedData = true
        ↓
ScheduleSection re-render otomatis via ref.watch()
→ ScheduleSection memanggil notifier.toWib(state.endTime!) untuk konversi tampilan
→ Field "Waktu Selesai" menampilkan waktu sekarang dalam WIB
  Jika sebelumnya endTime = null, tampilan berubah dari "Pilih waktu"
  menjadi timestamp — ini perilaku yang disengaja (intentional)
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

## Edge Cases

### 1. `endTime` sebelumnya `null`
Jika guru belum pernah mengisi "Waktu Selesai", field menampilkan "Pilih waktu". Setelah status diset `Inactive`, `endTime` menjadi non-null dan tampilan berubah ke timestamp sekarang (WIB). Ini perilaku yang **disengaja dan diinginkan**.

### 2. `startTime` di masa depan (status `Scheduled` → `Inactive`)
Jika `startTime` masih di masa depan dan guru set status ke `Inactive`, maka `endTime` (= sekarang) akan lebih awal dari `startTime`. Validasi di `submit()` akan **menolak** simpan dengan error:
> *"Waktu mulai harus sebelum waktu selesai"*

Ini adalah **perilaku yang disengaja**. Business rule: jika ujian berstatus `Scheduled` dan guru ingin membatalkan, ujian cukup **dihapus** — bukan di-Inactive-kan. `Inactive` diperuntukkan untuk ujian yang sudah berjalan (`Active`) dan ingin dihentikan lebih awal.

### 3. Operasi bersamaan (picker + dropdown)
Jika guru membuka picker "Waktu Selesai" (operasi async) dan saat picker terbuka juga memilih `Inactive` di dropdown, keduanya menulis ke `state.endTime`. Yang menang adalah **operasi yang selesai terakhir** (last-write-wins). Ini perilaku yang dapat diterima karena skenario ini sangat jarang dan tidak mengakibatkan data corrupt.

---

## Yang Tidak Berubah

- `config_section.dart` — tidak ada perubahan; `onChanged` tetap memanggil `notifier.updateStatus(v)`. Dropdown menggunakan `initialValue`, bukan `value` — ini pre-existing dan tidak mempengaruhi fitur ini karena perubahan `selectedStatus` selalu berasal dari interaksi user dengan dropdown itu sendiri (bukan dari external state change)
- `schedule_section.dart` — tidak ada perubahan; sudah reactive via `ref.watch()`
- `submit()` di notifier — tidak ada perubahan; validasi bahwa `startTime` harus sebelum `endTime` tetap berlaku
- Database schema — tidak ada perubahan
- Supabase triggers — tidak ada perubahan

---

## Out of Scope

- Auto-update status dari sisi server (cron job / DB trigger) — sudah ada cron terpisah
- Perubahan dua arah (misal: ubah `end_time` ke masa lalu → auto `Inactive`) — tidak diimplementasi
- Revert `end_time` ke nilai semula jika status diubah kembali dari `Inactive` — tidak diimplementasi
- Relaksasi validasi `startTime < endTime` untuk status `Inactive` — tidak diimplementasi; guru cukup hapus ujian jika ingin membatalkan ujian `Scheduled`
