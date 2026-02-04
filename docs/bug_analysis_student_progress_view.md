# 🐛 BUG ANALYSIS: student_progress View

## 🔍 Problem Description

Terdapat **FLAW KRITIS** dalam query `student_progress` view yang menyebabkan **perhitungan `exams_passed` yang tidak akurat**.

---

## 📊 Current Query (BUGGY)

```sql
SELECT
  u.id AS student_id,
  u.full_name,
  u.email,
  c.name AS class_name,
  COUNT(DISTINCT sr.exam_id) AS exams_taken,
  COUNT(DISTINCT CASE WHEN sr.passed THEN sr.exam_id ELSE NULL END) AS exams_passed, -- ❌ BUG
  AVG(sr.percentage) AS average_score,
  COUNT(DISTINCT ses.id) AS active_sessions,
  MAX(sr.created_at) AS last_exam_date
FROM users u
LEFT JOIN students s ON u.id = s.user_id
LEFT JOIN classes c ON s.class_id = c.id
LEFT JOIN student_results sr ON u.id = sr.student_id
LEFT JOIN student_exam_sessions ses ON u.id = ses.student_id AND ses.status = 'In Progress'
WHERE u.role = 'Student'
GROUP BY u.id, u.full_name, u.email, c.name;
```

---

## 🐛 The Bug: `exams_passed` Logic

### **Masalah Utama:**
Query menggunakan `COUNT(DISTINCT ... CASE WHEN sr.passed THEN sr.exam_id)` yang **TIDAK MEMPERHATIKAN RETAKE**.

### **Apa yang Terjadi?**

#### **Skenario Nyata dari Database:**

Siswa: **Putri Nur Ashri Prabowo**
- Mengambil ujian yang sama **beberapa kali**
- Setiap attempt menghasilkan record baru di `student_results`

**Data Sebenarnya:**
| exam_id | exam_title | percentage | passed | created_at |
|---------|------------|------------|--------|------------|
| 27d01a3c... | UAS Kimia | 100.00 | true | 2026-02-03 |
| 3f719105... | UAS Sejarah | 100.00 | true | 2026-02-03 |
| 02fbeb53... | quiz kimia | 100.00 | true | 2026-01-29 |
| 5f978398... | quiz bahasa inggris | 33.33 | false | 2026-01-26 |

**Hasil View:**
```
exams_taken: 4     ✅ BENAR (4 ujian berbeda)
exams_passed: 3    ❌ SALAH (seharusnya menghitung unik exam yang LULUS)
average_score: 83.33
```

---

## 🔴 Masalah-detail

### **Bug #1: Tidak Handle Retake dengan Benar**

**Query saat ini:**
```sql
COUNT(DISTINCT CASE WHEN sr.passed THEN sr.exam_id ELSE NULL END) AS exams_passed
```

**Masalah:**
- Query menghitung `exam_id` yang memiliki **setidaknya satu result dengan `passed = true`**
- Jika siswa mengulang ujian dan **PADA AKHIRNYA LULUS**, ujian tersebut dihitung sebagai "passed"
- TAPI jika siswa mengulang ujian yang **SUDAH LULUS** dan kemudian **GAGAL**, query masih menghitungnya sebagai "passed"

**Contoh Skenario:**
```
Attempt 1: Matematika → 85% → passed = true
Attempt 2: Matematika → 45% → passed = false

Hasil query saat ini:
exams_passed = 1 (karena ada minimal 1 record dengan passed=true)

Padahal yang seharusnya dihitung:
- Result TERAKHIR untuk setiap ujian
- Jika result terakhir passed = true → hitung sebagai passed
- Jika result terakhir passed = false → jangan hitung sebagai passed
```

### **Bug #2: Tidak Mengambil Result Terakhir**

Query menggunakan **SEMUA** record di `student_results` tanpa memfilter yang mana adalah result terakhir untuk setiap exam.

**Dampak:**
- `exams_taken` bisa salah jika ada retake
- `average_score` bisa salah (menghitung semua attempts, bukan hanya terakhir)
- `exams_passed` bisa salah (seperti dijelaskan di atas)

---

## 💡 Solusi yang Benar

### **Approach #1: Gunakan Window Function (RECOMMENDED)**

```sql
WITH latest_results AS (
  SELECT
    sr.*,
    ROW_NUMBER() OVER (
      PARTITION BY sr.student_id, sr.exam_id
      ORDER BY sr.created_at DESC
    ) AS rn
  FROM student_results sr
)
SELECT
  u.id AS student_id,
  u.full_name,
  u.email,
  c.name AS class_name,
  COUNT(lr.exam_id) AS exams_taken,
  COUNT(CASE WHEN lr.passed THEN 1 END) AS exams_passed,
  AVG(lr.percentage) AS average_score,
  COUNT(DISTINCT ses.id) AS active_sessions,
  MAX(lr.created_at) AS last_exam_date
FROM users u
LEFT JOIN students s ON u.id = s.user_id
LEFT JOIN classes c ON s.class_id = c.id
LEFT JOIN latest_results lr ON u.id = lr.student_id AND lr.rn = 1  -- ✅ Only latest result
LEFT JOIN student_exam_sessions ses ON u.id = ses.student_id AND ses.status = 'In Progress'
WHERE u.role = 'Student'
GROUP BY u.id, u.full_name, u.email, c.name;
```

**Penjelasan:**
1. `ROW_NUMBER() OVER (PARTITION BY student_id, exam_id ORDER BY created_at DESC)` → Memberikan nomor urut untuk setiap result, di mana result terbaru = 1
2. `lr.rn = 1` → Filter hanya result terakhir untuk setiap ujian
3. `COUNT(CASE WHEN lr.passed THEN 1 END)` → Menghitung hanya ujian yang status result terakhirnya = passed

---

### **Approach #2: Subquery dengan DISTINCT ON**

```sql
SELECT
  u.id AS student_id,
  u.full_name,
  u.email,
  c.name AS class_name,
  COUNT(DISTINCT lr.exam_id) AS exams_taken,
  COUNT(CASE WHEN lr.passed THEN 1 END) AS exams_passed,
  AVG(lr.percentage) AS average_score,
  COUNT(DISTINCT ses.id) AS active_sessions,
  MAX(lr.created_at) AS last_exam_date
FROM users u
LEFT JOIN students s ON u.id = s.user_id
LEFT JOIN classes c ON s.class_id = c.id
LEFT JOIN (
  SELECT DISTINCT ON (student_id, exam_id)
    student_id, exam_id, percentage, passed, created_at
  FROM student_results
  ORDER BY student_id, exam_id, created_at DESC
) lr ON u.id = lr.student_id
LEFT JOIN student_exam_sessions ses ON u.id = ses.student_id AND ses.status = 'In Progress'
WHERE u.role = 'Student'
GROUP BY u.id, u.full_name, u.email, c.name;
```

**Penjelasan:**
- `DISTINCT ON (student_id, exam_id)` → Mengambil 1 record per kombinasi student-exam
- `ORDER BY student_id, exam_id, created_at DESC` → Pastikan yang diambil adalah yang terbaru

---

## 🧪 Pengujian Solusi

Mari kita test dengan data nyata:

```sql
-- Test Query: Ambil hanya result terakhir per ujian
WITH latest_results AS (
  SELECT
    sr.*,
    ROW_NUMBER() OVER (
      PARTITION BY sr.student_id, sr.exam_id
      ORDER BY sr.created_at DESC
    ) AS rn
  FROM student_results sr
  WHERE sr.student_id = 'a9bd2800-dce0-4fe3-8c74-d544969b0da9'
)
SELECT
  u.full_name,
  lr.exam_id,
  e.title AS exam_title,
  lr.percentage,
  lr.passed,
  lr.created_at,
  lr.rn
FROM users u
JOIN latest_results lr ON u.id = lr.student_id
LEFT JOIN exams e ON lr.exam_id = e.id
WHERE u.id = 'a9bd2800-dce0-4fe3-8c74-d544969b0da9'
  AND lr.rn = 1  -- Only latest result
ORDER BY lr.created_at DESC;
```

**Expected Output:**
| full_name | exam_title | percentage | passed | created_at |
|-----------|------------|------------|--------|------------|
| Putri Nur Ashri Prabowo | UAS Kimia | 100.00 | true | 2026-02-03 |
| Putri Nur Ashri Prabowo | UAS Sejarah | 100.00 | true | 2026-02-03 |
| Putri Nur Ashri Prabowo | quiz kimia | 100.00 | true | 2026-01-29 |
| Putri Nur Ashri Prabowo | quiz bahasa inggris | 33.33 | false | 2026-01-26 |

**Hasil Agregasi:**
```
exams_taken = 4     ✅
exams_passed = 3    ✅ (hanya 3 yang passed=true)
average_score = (100+100+100+33.33)/4 = 83.33  ✅
```

---

## 📋 Perbandingan: Lama vs Baru

### **Saat Ini (BUGGY):**
```sql
exams_passed = COUNT(DISTINCT CASE WHEN sr.passed THEN sr.exam_id END)
```
- Menghitung exam_id yang memiliki **minimal 1 result passed**
- Tidak membedakan result terbaru vs lama
- **Salah jika ada retake dengan status berbeda**

### **Yang Benar (FIXED):**
```sql
-- Hanya hitung result terakhir per exam
WITH latest_results AS (
  SELECT *, ROW_NUMBER() OVER (PARTITION BY student_id, exam_id ORDER BY created_at DESC) AS rn
  FROM student_results
)
COUNT(CASE WHEN lr.passed THEN 1 END) -- WHERE lr.rn = 1
```
- Hanya menghitung result **terbaru** untuk setiap exam
- Memperhitungkan retake dengan benar
- **Akurat untuk semua skenario**

---

## 🎯 Impact Analysis

### **Dampak Bug:**

1. **Dashboard Guru**
   - Guru melihat jumlah siswa yang "lulus" tidak akurat
   - Siswa yang retake dan gagal di attempt terakhir masih dihitung "lulus"

2. **Laporan Progress**
   - `exams_passed` bisa lebih tinggi dari seharusnya
   - `average_score` mungkin tidak menggambarkan performa terbaru

3. **Keputusan Akademik**
   - Remedial mungkin tidak diberikan ke siswa yang membutuhkan
   - Analisis performa siswa tidak akurat

---

## ✅ Rekomendasi

### **Priority: HIGH**

**Action Items:**
1. ✅ Update view `student_progress` dengan menggunakan **Approach #1** (Window Function)
2. ✅ Test query dengan data nyata sebelum deploy
3. ✅ Monitor dashboard guru setelah perbaikan
4. ✅ Dokumentasikan perubahan ke tim

### **Migration Script:**

```sql
-- Drop view lama
DROP VIEW IF EXISTS public.student_progress;

-- Buat view baru dengan fix
CREATE OR REPLACE VIEW public.student_progress AS
WITH latest_results AS (
  SELECT
    sr.*,
    ROW_NUMBER() OVER (
      PARTITION BY sr.student_id, sr.exam_id
      ORDER BY sr.created_at DESC
    ) AS rn
  FROM student_results sr
)
SELECT
  u.id AS student_id,
  u.full_name,
  u.email,
  c.name AS class_name,
  COUNT(lr.exam_id) AS exams_taken,
  COUNT(CASE WHEN lr.passed THEN 1 END) AS exams_passed,
  AVG(lr.percentage) AS average_score,
  COUNT(DISTINCT ses.id) AS active_sessions,
  MAX(lr.created_at) AS last_exam_date
FROM users u
LEFT JOIN students s ON u.id = s.user_id
LEFT JOIN classes c ON s.class_id = c.id
LEFT JOIN latest_results lr ON u.id = lr.student_id AND lr.rn = 1
LEFT JOIN student_exam_sessions ses ON u.id = ses.student_id AND ses.status = 'In Progress'::text
WHERE u.role = 'Student'::text
GROUP BY u.id, u.full_name, u.email, c.name;
```

---

## 📝 Tambahan: Edge Cases

### **Edge Case #1: Siswa Belum Pernah Exam**
```
exams_taken = 0
exams_passed = 0
average_score = NULL
```
✅ Handle dengan benar (NULL average)

### **Edge Case #2: Retake dengan Status Berubah**
```
Attempt 1: 45% → passed = false
Attempt 2: 85% → passed = true

Hasil query lama: exams_passed = 1 (benar secara kebetulan)
Hasil query baru: exams_passed = 1 (benar dengan logika yang tepat)
```

### **Edge Case #3: Retake dari Passed ke Failed**
```
Attempt 1: 85% → passed = true
Attempt 2: 45% → passed = false

Hasil query lama: exams_passed = 1 (SALAH! seharusnya 0)
Hasil query baru: exams_passed = 0 (BENAR!)
```

---

## 🎓 Kesimpulan

Bug ini terjadi karena:
1. ❌ Query tidak memfilter hanya **result terakhir** per exam
2. ❌ Menggunakan `COUNT(DISTINCT ... CASE WHEN passed)` yang tidak memperhitungkan retake
3. ❌ Menganggap semua result di `student_results` equally important

**Fix:**
- ✅ Gunakan Window Function `ROW_NUMBER()` untuk filter result terakhir
- ✅ Hitung `exams_passed` berdasarkan status result terakhir
- ✅ Pastikan `average_score` hanya menghitung result terakhir

---

**Dokumentasi dibuat:** 4 Februari 2026
**Severity:** HIGH
**Status:** Identified, awaiting fix
**Author:** Claude Code Analysis
