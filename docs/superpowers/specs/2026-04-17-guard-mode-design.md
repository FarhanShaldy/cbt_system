# Guard Mode — Design Spec
**Date:** 2026-04-17  
**Status:** Approved  
**Scope:** Fitur keamanan anti-kecurangan ujian (mobile + web desktop)

---

## Ringkasan

Guard Mode adalah sistem keamanan dua lapis (prevention + detection) yang dapat diaktifkan guru per ujian. Saat aktif, siswa dikunci ke layar ujian dan tidak dapat keluar. Jika berhasil keluar, alarm berbunyi di HP siswa dan pengawas mendapat peringatan visual di halaman monitoring.

---

## Fitur yang Diimplementasi

1. **Toggle Guard Mode** — guru aktifkan/nonaktifkan saat buat atau edit ujian
2. **Prevention + Detection Mobile** — Screen Pinning Android + alarm tidak bisa diheningkan
3. **Prevention + Detection Web Desktop** — Fullscreen lock + keyboard blocking + overlay
4. **Terminate Sesi + Score 0** — guru hentikan paksa sesi siswa, hapus jawaban, nilai 0

---

## Database Changes

### Tabel `exams` — kolom baru
```sql
ALTER TABLE exams ADD COLUMN guard_mode BOOLEAN DEFAULT false;
```

### Tabel `student_exam_sessions` — kolom baru
```sql
ALTER TABLE student_exam_sessions
ADD COLUMN violation_count INTEGER DEFAULT 0;
```
`violation_count` mencatat berapa kali siswa tertangkap keluar layar. Ditampilkan di kartu monitoring guru.

### File migrasi
`supabase/migrations/20260417_guard_mode.sql`

---

## Komponen Baru

| File | Fungsi |
|---|---|
| `lib/services/guard_mode_service.dart` | Koordinator utama, platform-aware. Mengelola activation, violation handling, alarm, dan deactivation. |
| `lib/screens/student/exam/widgets/guard_mode_overlay.dart` | Overlay fullscreen untuk web saat siswa keluar fullscreen. Blokir akses ujian sampai siswa kembali ke fullscreen. |
| `android/app/src/main/kotlin/.../ScreenPinningChannel.kt` | Native Android MethodChannel. Memanggil `startLockTask()` dan `stopLockTask()`. |
| `web/guard_mode.js` | JavaScript untuk keyboard blocking, fullscreen API, dan event detection (blur, visibilitychange, fullscreenchange, beforeunload). |
| `supabase/migrations/20260417_guard_mode.sql` | SQL migration untuk kolom baru. |

---

## Komponen yang Dimodifikasi

| File | Perubahan |
|---|---|
| `lib/screens/student/exam/exam_screen.dart` | Integrasi Guard Mode lifecycle: activate saat masuk, deactivate saat selesai. Handle Screen Pinning dialog result. |
| `lib/screens/student/exam/exam_notifier.dart` | Tambah field `guardModeEnabled` di state. Method `onViolationDetected()`. |
| `lib/screens/teacher/exam_creation/sections/settings_section.dart` | Tambah SwitchListTile Guard Mode. |
| `lib/screens/teacher/exam_creation/exam_creation_notifier.dart` | Tambah field `guardMode` di state + `toggleGuardMode()`. Include `guard_mode` saat `createExam()`. |
| `lib/screens/teacher/exam_edit/sections/settings_section.dart` | Tambah SwitchListTile Guard Mode. |
| `lib/screens/teacher/exam_edit/exam_edit_notifier.dart` | Tambah field `guardMode` di state + `toggleGuardMode()`. Load `guard_mode` dari DB. Include saat `updateExam()`. |
| `lib/services/teacher/teacher_exam_service.dart` | Include `guard_mode` di semua query `SELECT`. Include di payload `createExam()` dan `updateExam()`. |
| `lib/services/teacher/teacher_session_service.dart` | Tambah `terminateStudentSession(sessionId)`: hapus jawaban, update status=Terminated, insert student_results score=0. |
| `lib/services/student/student_session_service.dart` | Tambah `recordViolation(examId)`: update `is_flagged=true`, increment `violation_count`, set `flag_reason`. |
| `lib/screens/teacher/exam_monitor/exam_monitor_notifier.dart` | Tambah `terminateStudentSession()`. Sort sesi flagged ke atas list. |
| `lib/screens/teacher/exam_monitor/sections/session_cards/active_session_card.dart` | Highlight merah + badge "CURANG" + tampilkan `violation_count` jika `is_flagged=true`. |
| `lib/screens/teacher/exam_monitor/sections/session_cards/end_session_dialog.dart` | Upgrade menjadi `terminate_session_dialog.dart` dengan warning score 0 dan daftar konsekuensi. |
| `lib/screens/teacher/exam_monitor/exam_monitor_screen.dart` | Rename referensi dialog. |

---

## Alur Kerja Per Fitur

### Fitur 1 — Toggle Guard Mode (Guru)

```
Buat Ujian / Edit Ujian → Settings Section
→ SwitchListTile "Guard Mode"
→ Subtitle: "Aktifkan keamanan anti-kecurangan"
→ Icon perisai (Icons.shield)
→ Tersimpan ke kolom guard_mode di tabel exams
```

Guard Mode bisa diubah kapan saja selama ujian belum berstatus Active.

---

### Fitur 2 — Prevention + Detection Mobile (Android)

#### Saat Masuk Ujian
```
ExamScreen.initState()
→ Load exam details (sudah ada)
→ Cek guard_mode dari examDetails
→ Jika guard_mode = true:
   └─ GuardModeService.activate()
      ├─ Platform mobile: panggil ScreenPinningChannel.startLockTask()
      │  └─ Android Dialog muncul:
      │     "Sematkan aplikasi ini?" [BATAL] [MULAI]
      │
      │  Jika BATAL:
      │  └─ Tampilkan GuardModeRequiredScreen:
      │     "Guard Mode Diperlukan"
      │     "Kamu harus menerima pengamanan layar untuk melanjutkan."
      │     [Keluar] → hapus sesi yang baru dibuat dari DB
      │               → kembali ke daftar ujian
      │     [Coba Lagi] → panggil startLockTask() lagi
      │
      │  Jika MULAI:
      │  └─ Screen pinning aktif
      │     immersiveSticky mode aktif (nav bar tersembunyi)
      │     PopScope aktif (back button diblokir)
      │     Ujian berjalan normal
      │
      └─ Platform web: GuardModeService.activateWeb()
         (lihat Fitur 3)
```

#### Saat Siswa Berhasil Keluar (Detection)
```
AppLifecycleState.paused terdeteksi di exam_screen.dart
→ exam_notifier.onViolationDetected()
   ├─ StudentSessionService.recordViolation(examId)
   │  └─ is_flagged=true, violation_count++
   │     flag_reason='Student exited exam screen'
   ├─ GuardModeService.triggerAlarm()
   │  └─ flutter_local_notifications:
   │     channel: guard_mode_alarm
   │     importance: Importance.max
   │     bypassDnd: true  ← tidak bisa diheningkan
   │     sound: alarm custom
   │     vibration: true
   └─ Supabase realtime update diterima exam_monitor_notifier
      └─ Kartu siswa pindah ke atas list + highlight merah
```

#### Saat Siswa Kembali ke Ujian
```
AppLifecycleState.resumed
→ Ujian lanjut normal (timer sudah ada mekanismenya)
→ is_flagged tetap true (tidak di-reset, sudah tercatat)
→ violation_count tidak berkurang
```

#### Saat Ujian Selesai
```
finishExam() dipanggil
→ GuardModeService.deactivate()
   └─ ScreenPinningChannel.stopLockTask()
      └─ HP kembali normal
```

---

### Fitur 3 — Prevention + Detection Web Desktop

#### Saat Masuk Ujian
```
GuardModeService.activateWeb()
→ Panggil guard_mode.js via dart:js / dart:html:
   ├─ document.documentElement.requestFullscreen()
   ├─ Pasang keydown listener → blokir shortcut berbahaya:
   │   Ctrl+W, Ctrl+T, Ctrl+N, Ctrl+Tab, Ctrl+R, Ctrl+L
   │   Ctrl+Shift+I, F5, F11, Alt+F4, Ctrl+Esc
   │   (semua huruf/angka/tanda baca dibiarkan → essay tetap bisa diketik)
   ├─ Pasang beforeunload listener → cegah close/refresh browser
   ├─ Pasang fullscreenchange listener
   ├─ Pasang visibilitychange listener
   └─ Pasang blur listener pada window
```

#### Saat Pelanggaran Terdeteksi (web)
```
Event fullscreenchange / visibilitychange / blur terpanggil
→ GuardModeService.onWebViolation()
   ├─ Tampilkan GuardModeOverlay di atas seluruh konten ujian:
   │  ┌────────────────────────────────────────┐
   │  │  ⚠️  PERINGATAN                        │
   │  │  Kamu terdeteksi keluar dari           │
   │  │  layar ujian.                          │
   │  │  Aktivitas ini telah dicatat.          │
   │  │                                        │
   │  │  [Kembali ke Layar Ujian]              │
   │  └────────────────────────────────────────┘
   ├─ Panggil StudentSessionService.recordViolation(examId)
   └─ Supabase realtime → kartu siswa highlight merah di monitor guru

Siswa klik [Kembali ke Layar Ujian]
→ requestFullscreen() dipanggil lagi
→ Overlay ditutup
→ Ujian lanjut
```

#### Shortcut yang Diblokir vs Diizinkan
| Diblokir | Diizinkan |
|---|---|
| Ctrl+W (tutup tab) | Semua huruf a-z |
| Ctrl+T (tab baru) | Semua angka 0-9 |
| Ctrl+N (window baru) | Spasi, Enter, Backspace |
| Ctrl+Tab (pindah tab) | Tanda baca |
| Ctrl+R / F5 (refresh) | Ctrl+A/C/V/X (copy-paste essay) |
| Ctrl+L (address bar) | Ctrl+Z (undo) |
| Ctrl+Shift+I (devtools) | Arrow keys (navigasi soal) |
| F11 (toggle fullscreen) | |
| Alt+F4 (tutup browser) | |
| Ctrl+Esc (Start menu) | |

---

### Fitur 4 — Terminate Sesi + Score 0 (Guru)

#### Dialog Konfirmasi (upgrade dari EndSessionDialog)
```
TerminateSessionDialog menampilkan:
- Nama siswa
- Jumlah pelanggaran (violation_count)
- Daftar konsekuensi:
  • Semua jawaban dihapus
  • Nilai 0 diberikan
  • Siswa dikeluarkan dari ujian
- Peringatan: tindakan tidak bisa dibatalkan
- Tombol: [Batal] [Hentikan & Nilai 0]
```

#### Proses Terminate
```
Guru konfirmasi → TeacherSessionService.terminateStudentSession(sessionId)
  ├─ DELETE FROM student_answers WHERE student_id=... AND exam_id=...
  ├─ UPDATE student_exam_sessions SET
  │    status='Terminated', end_time=now()
  │    WHERE id=sessionId
  └─ INSERT INTO student_results (score=0, percentage=0, grade='0', passed=false)
     (atau UPDATE jika sudah ada)

ExamNotifier siswa mendeteksi terminasi via polling 5 detik:
→ _onTick() setiap 5 detik memanggil checkSessionStatus(examId)
→ Jika status = 'Terminated':
   → state.examCompleted = true
   → state.terminatedByProctor = true
   → exam_screen navigasi ke halaman hasil
   → Halaman hasil menampilkan:
     "Sesi ujian Anda telah dihentikan oleh pengawas."
     Nilai: 0

Catatan: checkSessionStatus() adalah method baru di
StudentSessionService — query kolom status dari student_exam_sessions.
```

---

## Alarm Detail

```dart
// Guard Mode Alarm Channel — tidak bisa di-mute
const AndroidNotificationChannel guardAlarmChannel = AndroidNotificationChannel(
  'guard_mode_alarm',
  'Guard Mode Alarm',
  importance: Importance.max,
  playSound: true,
  sound: RawResourceAndroidNotificationSound('guard_alarm'),
  enableVibration: true,
  bypassDnd: true,   // bypass Silent, DND, semua mode senyap
);

// Notification detail
const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
  'guard_mode_alarm',
  'Guard Mode Alarm',
  channelDescription: 'Alarm pelanggaran ujian',
  importance: Importance.max,
  priority: Priority.max,
  fullScreenIntent: true,
  bypassDnd: true,
  playSound: true,
  enableVibration: true,
  ongoing: true,     // tidak bisa di-dismiss manual
  autoCancel: false,
);
```

Alarm berhenti otomatis saat:
- Siswa kembali ke halaman ujian (AppLifecycleState.resumed), ATAU
- Sesi diterminasi oleh guru

---

## UI Active Session Card

### Normal State
```
┌─────────────────────────────────────┐
│ 👤 Nama Siswa              [Aktif]  │
│    email@siswa.com                  │
│ Durasi: 12m  Soal: 5  Sisa: 48m   │
│                       [Akhiri Sesi] │
└─────────────────────────────────────┘
```

### Flagged State (is_flagged = true) — di atas list
```
┌─────────────────────────────────────┐  background: Colors.red
│ ⚠️ Nama Siswa           [CURANG]   │  text: Colors.white
│    email@siswa.com    🚨 2x keluar  │  badge: merah solid
│ Durasi: 12m  Soal: 5  Sisa: 48m   │
│              [Hentikan & Nilai 0]   │  tombol lebih prominent
└─────────────────────────────────────┘
```

---

## Sorting Logic di Monitor Guru

```
activeSessions diurutkan:
1. is_flagged = true → paling atas (sorted by violation_count desc)
2. is_flagged = false → di bawah (sorted by start_time asc)
```

Sorting dilakukan di `exam_monitor_notifier.dart` saat data di-load/reload.

---

## Error Handling

| Skenario | Penanganan |
|---|---|
| `startLockTask()` gagal (bukan Device Owner) | Fallback: hanya immersiveSticky + PopScope. Detection layer tetap aktif. |
| `requestFullscreen()` ditolak browser | Log warning, lanjutkan dengan detection saja. |
| `recordViolation()` gagal (network) | Retry silent 1x. Alarm tetap berbunyi meskipun DB update gagal. |
| `terminateStudentSession()` gagal | Tampilkan error ke guru, tidak lanjutkan. |
| Siswa tidak punya audio (silent hardware) | Alarm tetap mencoba berbunyi + vibrasi sebagai backup. |

---

## Yang Tidak Dicakup (Out of Scope)

- Screen recording detection
- Virtual machine detection  
- Multiple monitor detection
- iOS Screen Pinning (berbeda mekanisme, bisa ditambahkan di iterasi berikutnya)
- Notifikasi push ke guru saat ada pelanggaran (realtime polling sudah cukup)
