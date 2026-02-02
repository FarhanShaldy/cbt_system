# Exam Notification Scheduler - Design Document

**Date:** 2026-02-02
**Author:** CBT System Team
**Status:** Design
**Feature:** Automated Exam Reminder Notifications

---

## 📋 Overview

Sistem notifikasi scheduler otomatis yang mengirim pengingat ujian kepada siswa melalui Firebase Cloud Messaging (FCM) pada waktu-waktu kritis menggunakan pg_cron dan Supabase Edge Functions.

### Tujuan
- Mengotomatis pengiriman notifikasi pengingat ujian
- Meningkatkan kehadiran siswa dengan reminder yang tepat waktu
- Mengurangi manual work untuk mengingatkan siswa

### Jenis Notifikasi
| # | Jenis Notifikasi | Waktu Pengiriman |
|---|------------------|------------------|
| 1 | Saat ujian dibuat | Langsung saat insert |
| 2 | 1 hari sebelum | 24 jam sebelum `start_time` |
| 3 | 2 jam sebelum (Hari H) | 2 jam sebelum `start_time` |
| 4 | 30 menit sebelum | 30 menit sebelum `start_time` |
| 5 | 15 menit sebelum | 15 menit sebelum `start_time` |
| 6 | Saat ujian dimulai | Pada saat `start_time` |
| 7 | 30 menit sebelum deadline | 30 menit sebelum `end_time` |

---

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    pg_cron (setiap 5 menit)                 │
│                    PostgreSQL Extension                      │
└─────────────────────────────────────────────────────────────┘
                           ↓
┌─────────────────────────────────────────────────────────────┐
│  PostgreSQL Function: check_and_queue_notifications()       │
│  - Filter exams yang butuh notifikasi                      │
│  - Cek duplikasi dengan UNIQUE constraint                   │
│  - Insert ke exam_notifications (status: pending)           │
└─────────────────────────────────────────────────────────────┘
                           ↓
┌─────────────────────────────────────────────────────────────┐
│  Supabase Edge Function: send-exam-reminders               │
│  - Query pending notifications                              │
│  - Ambil exam data dengan exam_types & subjects             │
│  - Query students & FCM tokens                              │
│  - Generate pesan dinamis per exam_type                     │
│  - Kirim FCM notification (Android only)                    │
└─────────────────────────────────────────────────────────────┘
                           ↓
┌─────────────────────────────────────────────────────────────┐
│                 Firebase FCM API                            │
│  - OAuth2 authentication (Service Account)                  │
│  - FCM API v1 endpoint                                     │
└─────────────────────────────────────────────────────────────┘
                           ↓
┌─────────────────────────────────────────────────────────────┐
│              Android Device (Siswa)                         │
│  - Foreground: flutter_local_notifications                  │
│  - Background: System notification                          │
│  - Terminated: System notification                          │
└─────────────────────────────────────────────────────────────┘
```

---

## 💾 Database Schema

### Table: `exam_notifications`

Tabel tracking untuk mencegah duplikasi dan audit trail.

```sql
CREATE TABLE exam_notifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  exam_id UUID NOT NULL REFERENCES exams(id) ON DELETE CASCADE,

  notification_type TEXT NOT NULL CHECK (notification_type IN (
    'exam_created',                -- Saat ujian dibuat
    'one_day_before',              -- 24 jam sebelum
    'two_hours_before',            -- 2 jam sebelum
    'thirty_min_before',           -- 30 menit sebelum
    'fifteen_min_before',          -- 15 menit sebelum
    'exam_started',                -- Saat mulai
    'thirty_min_before_deadline'   -- 30 menit sebelum deadline
  )),

  scheduled_for TIMESTAMPTZ NOT NULL,  -- Waktu dijadwalkan (UTC)
  sent_at TIMESTAMPTZ,                  -- Waktu terkirim (UTC)
  status TEXT DEFAULT 'pending' CHECK (status IN ('pending', 'sent', 'failed')),

  recipient_count INTEGER DEFAULT 0,    -- Jumlah penerima
  error_message TEXT,                   -- Error jika gagal

  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Indexes
CREATE INDEX idx_exam_notifications_exam_id ON exam_notifications(exam_id);
CREATE INDEX idx_exam_notifications_status ON exam_notifications(status);
CREATE INDEX idx_exam_notifications_scheduled_for ON exam_notifications(scheduled_for);

-- Mencegah duplikat: 1 exam + 1 type hanya boleh 1 record
CREATE UNIQUE INDEX idx_exam_notifications_unique
ON exam_notifications(exam_id, notification_type);

-- Auto-update updated_at
CREATE TRIGGER exam_notifications_updated_at
BEFORE UPDATE ON exam_notifications
FOR EACH ROW
EXECUTE FUNCTION update_updated_at_column();
```

---

## ⚙️ PostgreSQL Functions

### 1. Main Scheduler Function

**File:** `check_and_queue_notifications()`

Dipanggil oleh pg_cron setiap 5 menit.

**Logic:**
- Cek exams yang `start_time` atau `end_time` dalam window 5 menit ke depan
- Cek apakah notifikasi sudah ada (mencegah duplikat)
- Insert ke `exam_notifications` dengan status `pending`

**Timezone:** Semua perhitungan menggunakan UTC (database default)

---

### 2. Trigger Function

**File:** `handle_exam_created_notification()`

Trigger otomatis saat exam baru dibuat.

**Logic:**
- Insert notifikasi `exam_created` saat INSERT ke tabel `exams`
- Tidak dipanggil oleh pg_cron, langsung trigger

---

### 3. Cleanup Function

**File:** `cleanup_old_notifications()`

Dipanggil oleh pg_cron sekali sehari (jam 2 pagi UTC).

**Logic:**
- Hapus notifikasi 7 hari setelah `exam.end_time`
- Mencegah database bengkak

---

### 4. pg_cron Jobs

```sql
-- Enable extension
CREATE EXTENSION IF NOT EXISTS pg_cron;

-- Job 1: Notification scheduler (setiap 5 menit)
SELECT cron.schedule(
  'exam-notification-scheduler',
  '*/5 * * * *',
  $$SELECT check_and_queue_notifications();$$
);

-- Job 2: Cleanup (sekali sehari jam 02:00 UTC)
SELECT cron.schedule(
  'exam-notification-cleanup',
  '0 2 * * *',
  $$SELECT cleanup_old_notifications();$$
);
```

---

## 🔌 Supabase Edge Function

### File: `supabase/functions/send-exam-reminders/index.ts`

**Purpose:** Mengirim notifikasi FCM ke semua siswa yang terdaftar di kelas exam.

**Flow:**
1. Query `exam_notifications` dengan status `pending` dan `scheduled_for <= NOW()`
2. Untuk setiap notifikasi:
   - Query exam data dengan relasi (`exam_types`, `subjects`)
   - Query students di kelas tersebut
   - Query FCM tokens dari `user_fcm_tokens`
   - Generate pesan dinamis berdasarkan `exam_type` dan `notification_type`
   - Kirim FCM notification ke setiap token
   - Update status menjadi `sent` atau `failed`

**Firebase Authentication:**
- Menggunakan Firebase Service Account
- OAuth2 flow dengan JWT (RS256)
- FCM API v1 endpoint

**Timezone Handling:**
- Database menyimpan UTC
- Menambah +7 jam untuk display WIB di pesan notifikasi
- Format: `DD/MM/YYYY HH:MM WIB`

---

## 📱 Pesan Notifikasi Dinamis

Pesan disesuaikan berdasarkan `exam_types.name` (Final Exam, Mid Term, Quiz, Assignment).

### Template Pesan

| Notification Type | Title Template | Body Template |
|------------------|----------------|---------------|
| `exam_created` | `{examType} Baru Dijadwalkan` | `{examType} {subject}: {title}<br>Mulai: {startTime} WIB` |
| `one_day_before` | `Pengingat {examType}` | `{examType} {subject}: {title}<br>Akan dimulai besok pukul {startTime} WIB` |
| `two_hours_before` | `{examType} Akan Dimulai!` | `{examType} {subject}: {title}<br>Akan dimulai dalam 2 jam` |
| `thirty_min_before` | `Persiapan! {examType} 30 Menit Lagi` | `{examType} {subject}: {title}<br>Segera persiapkan diri` |
| `fifteen_min_before` | `Terakhir! {examType} 15 Menit Lagi` | `{examType} {subject}: {title}<br>Pastikan koneksi stabil` |
| `exam_started` | `{examType} Telah Dimulai!` | `{examType} {subject}: {title}<br>Silakan login dan mulai` |
| `thirty_min_before_deadline` | `Waktu Hampir Habis!` | `{examType} {subject}: {title}<br>30 menit lagi selesai` |

### Contoh Output

**Final Exam:**
```
Title: Final Exam Akan Dimulai!
Body: Final Exam Matematika: Ujian Akhir Semester
       Akan dimulai dalam 2 jam pada pukul 10:00 WIB
```

**Quiz:**
```
Title: Quiz Akan Dimulai!
Body: Quiz Matematika: Kuis Harian
       Akan dimulai dalam 2 jam pada pukul 10:00 WIB
```

---

## 📱 Flutter App Changes

### Tidak Ada Perubahan Signifikan

Infrastruktur FCM sudah ada:
- ✅ `FCMService` - Token management
- ✅ `user_fcm_tokens` table - Sudah ada
- ✅ `flutter_local_notifications` - Sudah terintegrasi
- ✅ AndroidManifest & google-services.json - Sudah ada

### Opsional: Data Payload Handler

Tambahkan logging untuk data payload:

```dart
FirebaseMessaging.onMessage.listen((RemoteMessage message) {
  debugPrint('🔔 FCM: Type = ${message.data['type']}');
  debugPrint('🔔 FCM: Notification Type = ${message.data['notification_type']}');
  debugPrint('🔔 FCM: Exam ID = ${message.data['exam_id']}');

  _showLocalNotification(message);
});
```

---

## 🚀 Deployment Guide

### 1. Setup Database

Jalankan SQL berikut di Supabase SQL Editor:

```sql
-- 1. Buat tabel
CREATE TABLE exam_notifications (...);

-- 2. Buat function dan trigger
CREATE OR REPLACE FUNCTION handle_exam_created_notification() ...;
CREATE TRIGGER exam_created_notification_trigger ...;
CREATE OR REPLACE FUNCTION check_and_queue_notifications() ...;
CREATE OR REPLACE FUNCTION cleanup_old_notifications() ...;

-- 3. Enable pg_cron
CREATE EXTENSION IF NOT EXISTS pg_cron;

-- 4. Schedule jobs
SELECT cron.schedule('exam-notification-scheduler', '*/5 * * * *', ...);
SELECT cron.schedule('exam-notification-cleanup', '0 2 * * *', ...);
```

### 2. Deploy Edge Function

**Via CLI:**
```bash
supabase functions deploy send-exam-reminders --project-ref ajwibhjevezggszfmbyj
```

**Via Dashboard:**
1. Supabase Dashboard → Edge Functions
2. New Function → Name: `send-exam-reminders`
3. Paste code
4. Masukkan Firebase credentials:
   - `FIREBASE_PROJECT_ID`
   - `FIREBASE_CLIENT_EMAIL`
   - `FIREBASE_PRIVATE_KEY`
5. Deploy

### 3. Firebase Credentials

Dapatkan dari Firebase Console → Project Settings → Service Accounts:

1. Download service account JSON file
2. Copy values untuk:
   - `project_id`
   - `client_email`
   - `private_key` (full include BEGIN/END footer)

---

## 🧪 Testing Plan

### Test 1: Database Trigger
```sql
-- Buat exam baru
INSERT INTO exams (title, subject_id, class_id, start_time, end_time, created_by)
VALUES ('Test Exam', 'subject-uuid', 'class-uuid', NOW() + INTERVAL '1 hour', NOW() + INTERVAL '2 hours', 'user-uuid');

-- Cek notifikasi
SELECT * FROM exam_notifications WHERE notification_type = 'exam_created';
```

**Expected:** 1 record dengan status `pending`

---

### Test 2: pg_con Function Manual
```sql
-- Jalankan manual
SELECT check_and_queue_notifications();
```

**Expected:** Output log dengan jumlah notifikasi yang di-queue

---

### Test 3: Edge Function Manual
```bash
curl -X POST "https://ajwibhjevezggszfmbyj.supabase.co/functions/v1/send-exam-reminders" \
  -H "Authorization: Bearer YOUR_ANON_KEY" \
  -H "Content-Type: application/json"
```

**Expected:** JSON response `{ processed: X, success: Y, failed: Z }`

---

### Test 4: Real Device End-to-End

1. **Setup:**
   - Buka Flutter app di Android device
   - Login sebagai siswa
   - Verifikasi FCM token terupload:
     ```sql
     SELECT * FROM user_fcm_tokens;
     ```

2. **Buat Exam:**
   - Buat exam via Flutter app (guru)
   - Set `start_time` = 10 menit dari sekarang
   - Cek notifikasi `exam_created` muncul

3. **Tunggu pg_con:**
   - Tunggu 5 menit
   - Cek notifikasi reminder terbuat otomatis

4. **Cek HP:**
   - Notifikasi muncul di device
   - Buka notifikasi → App membuka (jika deep link diimplementasikan)

---

## 🔍 Monitoring & Debugging

### Cek pg_cron Status
```sql
SELECT * FROM cron.job;
```

### Cek Notifikasi Terkirim
```sql
SELECT
  en.*,
  e.title,
  et.name AS exam_type,
  s.name AS subject
FROM exam_notifications en
JOIN exams e ON e.id = en.exam_id
JOIN exam_types et ON et.id = e.exam_type_id
JOIN subjects s ON s.id = e.subject_id
ORDER BY en.created_at DESC
LIMIT 20;
```

### Cek Failed Notifications
```sql
SELECT * FROM exam_notifications
WHERE status = 'failed'
ORDER BY created_at DESC;
```

### View Logs

**Supabase Dashboard:**
1. Edge Functions → send-exam-reminders
2. Tab Logs
3. Cari:
   - ✅ untuk success
   - ❌ untuk error
   - ⚠️ untuk warning

---

## 🐛 Troubleshooting

### Problem: pg_cron tidak berjalan

**Symptoms:** Tidak ada notifikasi pending yang terbuat

**Solutions:**
1. Cek pg_cron enabled:
   ```sql
   SELECT * FROM pg_extension WHERE extname = 'pg_cron';
   ```
2. Cek job terdaftar:
   ```sql
   SELECT * FROM cron.job WHERE jobname = 'exam-notification-scheduler';
   ```
3. Cek job run history:
   ```sql
   SELECT * FROM cron.job_run_details
   WHERE jobid = (SELECT jobid FROM cron.job WHERE jobname = 'exam-notification-scheduler')
   ORDER BY start_time DESC LIMIT 10;
   ```

---

### Problem: Notifikasi tidak terkirim

**Symptoms:** Status `pending` tidak berubah

**Solutions:**

1. **Cek Edge Function logs**
   - Buka Supabase Dashboard → Edge Functions → Logs
   - Cari error message

2. **Cek Firebase credentials**
   - Pastikan `FIREBASE_PRIVATE_KEY` lengkap dengan header/footer
   - Pastikan `FIREBASE_PROJECT_ID` dan `FIREBASE_CLIENT_EMAIL` benar

3. **Cek FCM tokens**
   ```sql
   SELECT * FROM user_fcm_tokens;
   ```
   - Jika kosong: Siswa belum buka app

4. **Test FCM manually**
   - Gunakan Firebase Console → Cloud Messaging
   - Kirim test notification ke device

---

### Problem: FCM Token UNREGISTERED

**Symptoms:** Edge Function logs error 404 UNREGISTERED

**Cause:** Token expired (app uninstall/reinstall)

**Solution:**
- Siswa buka kembali app
- FCM akan generate token baru
- Token lama di-replace dengan `upsert`

---

### Problem: Waktu notifikasi salah (selisih 7 jam)

**Symptoms:** Notifikasi terkirim tapi waktu di pesan salah

**Solution:**
- Pastikan timezone conversion +7 jam diterapkan di Edge Function
- Cek pesan: Harus ada `WIB` di akhir waktu

---

## 📊 Performance Considerations

### Database Load

**pg_cron every 5 minutes:**
- Query `exams` table dengan filters
- Query `exam_notifications` untuk cek duplikat
- Estimated: < 10ms per execution

**Edge Function:**
- Dipanggil hanya jika ada `pending` notifications
- Batch processing: Kirim semua notifikasi dalam 1 invocation
- Timeout: 2 menit (default Supabase)

### Storage Growth

**Tanpa cleanup:**
- 1 exam × 7 notifications = 7 records
- 1000 exams = 7000 records
- Estimasi 1 tahun: ~35KB (sangat kecil)

**Dengan cleanup (7 hari):**
- Records dihapus setelah exam selesai + 7 hari
- Database tetap ringan

---

## 🔒 Security Considerations

### Firebase Service Account

**Risiko:** Private key exposed → Bisa kirim notifikasi sembarangan

**Mitigasi:**
- ❌ JANGAN commit ke git
- ✅ Gunakan environment variables di production
- ✅ Limit service account permissions (Firebase-only)
- ✅ Rotate keys secara berkala

### RLS Policies

Tabel `exam_notifications` tidak perlu RLS untuk service role:
- Service role membutuhkan full access untuk scheduler
- Tidak ada endpoint client-side yang langsung akses tabel ini

---

## 📚 References

- [Supabase pg_cron Documentation](https://supabase.com/docs/guides/database/cron)
- [Firebase FCM API v1](https://firebase.google.com/docs/cloud-messaging)
- [Flutter Firebase Messaging](https://firebase.google.com/docs/cloud-messaging/flutter/client)

---

## ✅ Checklist

### Implementation
- [ ] Buat tabel `exam_notifications`
- [ ] Buat PostgreSQL functions
- [ ] Setup pg_cron jobs
- [ ] Deploy Edge Function `send-exam-reminders`
- [ ] Konfigurasi Firebase credentials
- [ ] Test trigger exam_created
- [ ] Test pg_cron scheduler
- [ ] Test Edge Function invocation
- [ ] Test real device end-to-end

### Testing
- [ ] Test exam_created notification
- [ ] Test one_day_before (24 jam)
- [ ] Test two_hours_before
- [ ] Test thirty_min_before
- [ ] Test fifteen_min_before
- [ ] Test exam_started
- [ ] Test thirty_min_before_deadline
- [ ] Test cleanup function
- [ ] Test pesan dinamis per exam_type

### Documentation
- [ ] Update README.md
- [ ] Add troubleshooting guide
- [ ] Create monitoring dashboard (optional)

---

## 🎯 Success Criteria

1. ✅ Siswa menerima notifikasi otomatis pada waktu yang tepat
2. ✅ Tidak ada notifikasi duplikat (UNIQUE constraint)
3. ✅ Pesan disesuaikan dengan exam_type ( dinamis)
4. ✅ Database tetap ringan (auto-cleanup 7 hari)
5. ✅ System berjalan tanpa manual intervention
6. ✅ Mudah dimonitor dan debug

---

**Document Version:** 1.0
**Last Updated:** 2026-02-02
