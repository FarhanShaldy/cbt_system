# Skip Deadline Notification for Completed Students - Design Document

**Date:** 2026-02-03
**Author:** CBT System Team
**Status:** Design
**Feature:** Optimize deadline notifications by skipping students who already completed the exam

---

## 📋 Overview

Optimasi notifikasi `thirty_min_before_deadline` dengan **skip otomatis** untuk siswa yang sudah menyelesaikan ujian (memiliki record di `student_results`).

**Problem:** Saat ini, notifikasi deadline dikirim ke SEMUA siswa, termasuk yang sudah menyelesaikan ujian. Ini tidak efisien dan mengganggu siswa.

**Solution:** Filter siswa yang sudah selesai saat mengirim notifikasi deadline. Hanya siswa yang BELUM selesai yang mendapatkan notifikasi.

**Scope:**
- Hanya untuk notification_type: `thirty_min_before_deadline`
- Hanya di Edge Function `send-exam-reminders`
- Tidak ubah schema database
- Tidak ubah pg_cron function
- Tidak perlu audit trail per-student

---

## 🎯 Requirements

### Functional Requirements

1. **Skip Logic:**
   - Cek `student_results` untuk exam yang bersangkutan
   - Exclude students yang sudah punya hasil ujian dari notifikasi
   - Hanya kirim FCM ke students yang belum selesai

2. **Notification Types:**
   - **AFFECTED:** `thirty_min_before_deadline` (skip students yang sudah selesai)
   - **NOT AFFECTED:** exam_created, one_day_before, two_hours_before, thirty_min_before, fifteen_min_before, exam_started

3. **Recipient Count:**
   - `recipient_count` di `exam_notifications` harus mencatat jumlah yang BENAR-BENAR menerima notifikasi
   - Jika semua siswa sudah selesai, `recipient_count = 0`

4. **Edge Cases:**
   - Jika semua siswa sudah selesai → recipient_count = 0, status = 'sent' (valid scenario)
   - Jika query `student_results` gagal → fall back kirim ke semua students (safe default)

---

## 🏗️ Architecture

### Current Flow (All Notifications)

```
pg_cron (setiap 5 menit)
  ↓
check_and_queue_notifications()
  → INSERT ke exam_notifications (status: 'pending')
  ↓
cron-job.org (setiap 5 menit)
  → POST /send-exam-reminders
  ↓
send-exam-reminders Edge Function:
  1. Query pending notifications
  2. Query students in class
  3. Query FCM tokens
  4. Send FCM to all students
  5. UPDATE status='sent', recipient_count
```

### New Flow (thirty_min_before_deadline Only)

```
pg_cron → check_and_queue_notifications() → INSERT exam_notifications (seperti biasa)
  ↓
cron-job.org → POST /send-exam-reminders
  ↓
send-exam-reminders Edge Function:
  1. Query pending notifications
  2. Query students in class
  3. ⭐ CHECK: notification_type
  4. ⭐ IF thirty_min_before_deadline:
     - Query student_results untuk exam ini
     - Filter: exclude students yang sudah ada hasil
     - Log: "Skipped X students who already completed"
  5. Query FCM tokens untuk eligible students SAJA
  6. Send FCM to eligible students
  7. UPDATE status='sent', recipient_count (eligible count)
```

---

## 🔧 Implementation

### File to Change

**supabase/functions/send-exam-reminders/index.ts**

### Location
After line 330 (after query students, before fetch FCM tokens)

### Current Code (Line 313-337)

```typescript
// Query students in class
const { data: students } = await supabase
  .from('students')
  .select('user_id')
  .eq('class_id', examData.class_id);

if (!students || students.length === 0) {
  console.log(`⚠️ No students found for class ${examData.class_id}`);
  await supabase
    .from('exam_notifications')
    .update({
      status: 'failed',
      error_message: 'No students in class'
    })
    .eq('id', notificationId);
  failedCount++;
  continue;
}

// Fetch FCM tokens
const userIds = students.map((s) => s.user_id);
const { data: tokens } = await supabase
  .from('user_fcm_tokens')
  .select('fcm_token')
  .in('user_id', userIds);
```

### New Code (Modified)

```typescript
// Query students in class
const { data: students } = await supabase
  .from('students')
  .select('user_id')
  .eq('class_id', examData.class_id);

if (!students || students.length === 0) {
  console.log(`⚠️ No students found for class ${examData.class_id}`);
  await supabase
    .from('exam_notifications')
    .update({
      status: 'failed',
      error_message: 'No students in class'
    })
    .eq('id', notificationId);
  failedCount++;
  continue;
}

// ⭐ NEW: Filter students who already completed
let eligibleStudentIds = students.map((s) => s.user_id);

// Hanya untuk thirty_min_before_deadline
if (notificationType === 'thirty_min_before_deadline') {
  try {
    // Query students yang sudah ada hasil ujian
    const { data: completedStudents } = await supabase
      .from('student_results')
      .select('student_id')
      .eq('exam_id', examId);

    if (completedStudents && completedStudents.length > 0) {
      const completedIds = completedStudents.map((s) => s.student_id);

      // Exclude students yang sudah selesai
      eligibleStudentIds = eligibleStudentIds.filter(
        (id) => !completedIds.includes(id)
      );

      console.log(`📊 Skipped ${completedIds.length} students who already completed the exam`);
    }
  } catch (error) {
    console.error('⚠️ Failed to query student_results, sending to all students:', error);
    // Fall back: Kirim ke semua students (safe default)
  }
}

// ⭐ MODIFIED: Gunakan eligibleStudentIds
const userIds = eligibleStudentIds;

// Edge case: Semua siswa sudah selesai
if (userIds.length === 0) {
  console.log(`✅ All students completed. No notifications needed.`);

  await supabase
    .from('exam_notifications')
    .update({
      status: 'sent',
      sent_at: new Date().toISOString(),
      recipient_count: 0
    })
    .eq('id', notificationId);

  successCount++;
  continue;
}

// Fetch FCM tokens (kode selanjutnya tidak berubah)
const { data: tokens } = await supabase
  .from('user_fcm_tokens')
  .select('fcm_token')
  .in('user_id', userIds);
```

---

## ⚠️ Error Handling

### Error Scenarios

| Scenario | Handling | Status |
|-----------|----------|--------|
| Query student_results gagal | Log error, fall back: kirim ke semua students | sent (fallback) |
| Semua siswa sudah selesai | recipient_count = 0 | sent (valid) |
| Tidak ada FCM tokens | Log warning, skip FCM send | sent (valid) |

### Fallback Strategy

Jika query `student_results` gagal (network error, timeout, dll):
- Log error: `⚠️ Failed to query student_results, sending to all students`
- Kirim notifikasi ke SEMUA siswa (safe default)
- Tidak membiarkan sistem gagal mengirim notifikasi penting

---

## 🧪 Testing Strategy

### Test Case 1: Normal Case - Semua Siswa Belum Selesai

```
Setup:
- Exam: UAS Matematika
- Kelas: 10 A (5 siswa)
- student_results: 0 siswa completed
- Scheduled: 30 menit sebelum deadline

Expected:
- ✅ 5 notifikasi terkirim
- ✅ recipient_count = 5
- ✅ status = 'sent'
- ✅ Log: "Skipped 0 students who already completed"
```

### Test Case 2: Mixed Case - Sebagian Selesai

```
Setup:
- Exam: UAS Fisika
- Kelas: 11 A (10 siswa)
- student_results: 6 siswa completed
- Scheduled: 30 menit sebelum deadline

Expected:
- ✅ 4 notifikasi terkirim (hanya yang belum selesai)
- ✅ recipient_count = 4
- ✅ status = 'sent'
- ✅ Log: "Skipped 6 students who already completed"
```

### Test Case 3: Edge Case - Semua Siswa Sudah Selesai

```
Setup:
- Exam: UAS Biologi
- Kelas: 12 A (8 siswa)
- student_results: 8 siswa completed
- Scheduled: 30 menit sebelum deadline

Expected:
- ✅ 0 notifikasi terkirim
- ✅ recipient_count = 0
- ✅ status = 'sent'
- ✅ Log: "All students completed. No notifications needed."
```

### Test Case 4: Notification Lain Tidak Terpengaruh

```
Setup:
- Exam: UAS Kimia
- notification_type: exam_created, fifteen_min_before, dll.
- student_results: 5 siswa completed

Expected:
- ✅ Tetap kirim ke semua 5 siswa
- ✅ recipient_count = 5
- ✅ Log skip TIDAK muncul (hanya untuk thirty_min_before_deadline)
```

### Testing Steps

1. **Setup Database:**
   ```sql
   -- Buat exam baru
   INSERT INTO exams (title, subject_id, class_id, start_time, end_time, created_by)
   VALUES ('UJS Test Skip Logic', 'subject-uuid', 'class-uuid',
     NOW() + INTERVAL '1 hour', NOW() + INTERVAL '2 hours', 'user-uuid');

   -- Simulasi students yang sudah selesai
   INSERT INTO student_results (student_id, exam_id, score, total_questions)
   VALUES
     ('student-1', 'exam-uuid', 80, 100),
     ('student-2', 'exam-uuid', 85, 100);
   ```

2. **Trigger pg_cron Manual:**
   ```sql
   SELECT check_and_queue_notifications();
   ```

3. **Trigger Edge Function Manual:**
   ```bash
   curl -X POST "https://.../functions/v1/send-exam-reminders" \
     -H "Authorization: Bearer [anon-key]" \
     -H "Content-Type: application/json" \
     -d "{}"
   ```

4. **Verify Results:**
   ```sql
   SELECT
     notification_type,
     recipient_count,
     status,
     sent_at
   FROM exam_notifications
   WHERE exam_id = '...'
   ORDER BY created_at DESC;
   ```

---

## 📊 Performance Impact

### Additional Queries

| Operation | Frequency | Impact |
|-----------|-----------|--------|
| Query student_results | Hanya untuk thirty_min_before_deadline | Minimal |
| Array filter operation | Per notification | O(n) where n = students, negligible |

### Estimated Performance

- **Extra query time:** ~10-50ms per notification (index on exam_id, student_id)
- **Filtering time:** < 1ms (in-memory array operation)
- **Total impact:** Negligible (< 0.1 seconds)

---

## 📈 Rollback Plan

Jika ada masalah setelah deployment:

1. **Quick Rollback:**
   ```bash
   git revert HEAD
   # Deploy ulang versi sebelumnya (v5)
   ```

2. **Manual Rollback:**
   - Restore file `send-exam-reminders/index.ts` ke versi sebelumnya
   - Deploy via Supabase MCP

3. **Verification:**
   - Test manual kirim notifikasi
   - Pastikan notifikasi dikirim ke semua siswa (tanpa skip)

---

## 🎯 Success Criteria

- ✅ Notifikasi `thirty_min_before_deadline` TIDAK dikirim ke siswa yang sudah selesai
- ✅ `recipient_count` mencatat jumlah yang benar-benar menerima
- ✅ Notification lain TIDAK terpengaruh
- ✅ System tetap berjalan jika query `student_results` gagal
- ✅ Log memuat informasi berapa siswa yang di-skip
- ✅ Tidak ada error saat semua siswa sudah selesai

---

## 📚 References

- Current implementation: `docs/docs_2026/02/2026-02-03-exam-notification-implementation-progress.md`
- Edge Function: `supabase/functions/send-exam-reminders/index.ts`
- Schema: `exam_notifications`, `student_results`, `students`

---

**Document Version:** 1.0
**Last Updated:** 2026-02-03
**Status:** Ready for Implementation
