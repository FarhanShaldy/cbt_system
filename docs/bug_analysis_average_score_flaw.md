# 🐛 BUG ANALYSIS: Flaw Perhitungan `average_score` di student_progress View

## 🔍 Problem Description

Terdapat **FLAW KRITIS** dalam perhitungan `average_score` di view `student_progress` yang menyebabkan **ketidakadilan** dalam penilaian siswa.

---

## 📊 Data Nyata dari Database

### **Siswa di Kelas 10 A (Total 4 Ujian):**

| Siswa | exams_taken | exams_passed | current_avg_score | Detail Ujian |
|-------|-------------|--------------|-------------------|--------------|
| **Putri Nur Ashri Prabowo** | 4 | 3 | **83.33%** | quiz bahasa inggris (33.33%), quiz kimia (100%), UAS Sejarah (100%), UAS Kimia (100%) |
| **siswa2** | 2 | 1 | **83.34%** | UAS Sejarah (66.67%), UAS Kimia (100%) |

### ❌ **Masalah Utama:**

```
Putri: (33.33 + 100 + 100 + 100) / 4 = 83.33%  ✅ Menghitung semua 4 ujian
siswa2: (66.67 + 100) / 2 = 83.34%            ❌ HANYA menghitung 2 ujian yang dikerjakan!
```

**Tidak masuk akal karena:**
1. Putri mengerjakan **4 ujian**, lulus 3, rata-rata 83.33%
2. siswa2 HANYA mengerjakan **2 ujian** dari 4 yang tersedia, lulus 1
3. Tapi average_score mereka **SAMA!**

---

## 🔴 Flaw Logic

### **Query Saat Ini (WRONG):**
```sql
AVG(sr.percentage) AS average_score
```

**Masalah:**
- ❌ Hanya menghitung rata-rata dari ujian yang **DITUGASKAN/DIKERJAKAN**
- ❌ Tidak memperhitungkan ujian yang **TIDAK DIKERJAKAN** sebagai nilai 0
- ❌ Mengakibatkan siswa yang malas mendapatkan rata-rata yang lebih tinggi secara tidak adil

### **Contoh Numerik:**

```
Kelas 10 A memiliki 4 ujian:
1. Quiz Bahasa Inggris
2. Quiz Kimia
3. UAS Sejarah
4. UAS Kimia

Putri (mengerjakan semua):
  (33.33 + 100 + 100 + 100) / 4 = 83.33%  ✅

siswa2 (hanya 2 ujian):
  Query saat ini: (66.67 + 100) / 2 = 83.34%  ❌ SALAH!
  Seharusnya: (66.67 + 100 + 0 + 0) / 4 = 41.67%  ✅ BENAR!
```

---

## 💡 Solusi yang Benar

### **Konsep:**
Ujian yang tidak dikerjakan harus dihitung sebagai **0 (nol)** dalam perhitungan rata-rata, agar:
1. ✅ Adil bagi siswa yang mengerjakan semua ujian
2. ✅ Memotivasi siswa untuk mengerjakan semua ujian
3. ✅ Mencerminkan kelengkapan pengerjaan ujian

### **Query yang Benar:**

```sql
WITH class_exams AS (
  -- Ambil SEMUA ujian yang tersedia di kelas siswa
  SELECT
    s.user_id,
    c.id AS class_id,
    c.name AS class_name,
    e.id AS exam_id,
    e.title AS exam_title,
    ROW_NUMBER() OVER (PARTITION BY s.user_id, e.id ORDER BY sr.created_at DESC) AS result_rn
  FROM students s
  JOIN classes c ON s.class_id = c.id
  CROSS JOIN exams e  -- CROSS JOIN untuk mendapatkan SEMUA ujian di kelas
  LEFT JOIN student_results sr ON sr.student_id = s.user_id AND sr.exam_id = e.id
  WHERE s.user_id IN (SELECT user_id FROM users WHERE role = 'Student')
),
all_exams_with_scores AS (
  -- Berikan skor, 0 jika tidak ada result
  SELECT
    user_id,
    class_id,
    exam_id,
    -- Gunakan result terakhir jika ada, otherwise 0
    COALESCE(sr.percentage, 0) AS exam_score,
    sr.passed,
    sr.created_at
  FROM class_exams ce
  LEFT JOIN LATERAL (
    SELECT percentage, passed, created_at
    FROM student_results sr
    WHERE sr.student_id = ce.user_id AND sr.exam_id = ce.exam_id
    ORDER BY created_at DESC
    LIMIT 1
  ) sr ON true
  WHERE ce.result_rn = 1 OR ce.result_rn IS NULL
)
SELECT
  u.id AS student_id,
  u.full_name,
  u.email,
  c.name AS class_name,
  -- Hitung exams yang TIDAK NULL (bukan 0)
  COUNT(CASE WHEN aes.exam_score != 0 THEN 1 END) AS exams_taken,
  -- Hitung exams yang passed
  COUNT(CASE WHEN aes.passed THEN 1 END) AS exams_passed,
  -- ✅ FIX: Average dari SEMUA ujian (termasuk yang 0)
  ROUND(AVG(aes.exam_score)::numeric, 2) AS average_score,
  COUNT(DISTINCT ses.id) AS active_sessions,
  MAX(aes.created_at) AS last_exam_date
FROM users u
LEFT JOIN students s ON u.id = s.user_id
LEFT JOIN classes c ON s.class_id = c.id
LEFT JOIN all_exams_with_scores aes ON u.id = aes.user_id AND aes.class_id = c.id
LEFT JOIN student_exam_sessions ses ON u.id = ses.student_id AND ses.status = 'In Progress'
WHERE u.role = 'Student'
GROUP BY u.id, u.full_name, u.email, c.name;
```

---

## 🧪 Pengujian Query

### **Test Query untuk Putri dan siswa2:**

```sql
WITH class_exams AS (
  SELECT
    s.user_id,
    c.id AS class_id,
    e.id AS exam_id,
    e.title AS exam_title
  FROM students s
  JOIN classes c ON s.class_id = c.id
  CROSS JOIN exams e
  WHERE c.name = '10 A' AND s.user_id IN (
    SELECT id FROM users WHERE email IN ('siswa1@gmail.com', 'siswa2@gmail.com')
  )
),
exam_scores AS (
  SELECT
    ce.user_id,
    ce.exam_id,
    ce.exam_title,
    COALESCE(sr.percentage, 0) AS exam_score,
    sr.passed,
    ROW_NUMBER() OVER (PARTITION BY ce.user_id, ce.exam_id ORDER BY sr.created_at DESC) AS rn
  FROM class_exams ce
  LEFT JOIN student_results sr ON sr.student_id = ce.user_id AND sr.exam_id = ce.exam_id
),
latest_scores AS (
  SELECT
    user_id,
    exam_title,
    exam_score,
    passed
  FROM exam_scores
  WHERE rn = 1 OR rn IS NULL
)
SELECT
  u.full_name,
  u.email,
  COUNT(*) AS total_exams_in_class,
  STRING_AGG(exam_title || ' = ' || exam_score || '%', '; ' ORDER BY exam_title) AS all_scores,
  SUM(exam_score) AS total_score,
  ROUND(AVG(exam_score)::numeric, 2) AS correct_average_score
FROM users u
JOIN latest_scores ls ON u.id = ls.user_id
GROUP BY u.full_name, u.email
ORDER BY u.full_name;
```

**Expected Output:**
```
Putri Nur Ashri Prabowo:
  Total exams: 4
  All scores: "Quiz Bahasa Inggris = 33.33%; Quiz Kimia = 100%; UAS Kimia = 100%; UAS Sejarah = 100%"
  Total score: 333.33
  Average: 333.33 / 4 = 83.33% ✅

siswa2:
  Total exams: 4
  All scores: "Quiz Bahasa Inggris = 0%; Quiz Kimia = 0%; UAS Kimia = 100%; UAS Sejarah = 66.67%"
  Total score: 166.67
  Average: 166.67 / 4 = 41.67% ✅ (Bukan 83.34%!)
```

---

## 📋 Perbandingan: Lama vs Baru

### **Query Lama (BUGGY):**
```sql
AVG(sr.percentage)  -- Hanya menghitung ujian yang dikerjakan
```
- Putri: 83.33% ✅
- siswa2: 83.34% ❌ (seharusnya 41.67%)
- **Selisih: ~42%!**

### **Query Baru (FIXED):**
```sql
AVG(COALESCE(sr.percentage, 0))  -- Menghitung semua ujian, 0 jika tidak dikerjakan
```
- Putri: 83.33% ✅ (tetap sama)
- siswa2: 41.67% ✅ (turun drastis karena 2 ujian tidak dikerjakan)
- **Adil dan akurat!**

---

## 🎯 Dampak Perubahan

### **Positif:**
1. ✅ **Keadilan:** Siswa yang mengerjakan semua ujian tidak dirugikan
2. ✅ **Motivasi:** Siswa termotivasi untuk mengerjakan semua ujian
3. ✅ **Akurasi:** Rata-rata mencerminkan performa sebenarnya di kelas
4. ✅ **Transparansi:** Jelas siapa yang rajin dan siapa yang malas

### **Negatif (Perlu Dikomunikasikan):**
1. ⚠️ Rata-rata banyak siswa akan **TURUN DRASTIS**
2. ⚠️ Perlu sosialisasi ke guru/siswa tentang perubahan metode
3. ⚠️ Perlu pertimbangan untuk ujian yang memang "wajib" vs "opsional"

---

## 🤔 Pertanyaan yang Perlu Dipertimbangkan

### **1. Apakah SEMUA ujian wajib dikerjakan?**

Jika ada ujian yang **opsional**, mungkin perlu penandaan di database:

```sql
-- Tambah kolom ke tabel exams
ALTER TABLE exams ADD COLUMN is_mandatory BOOLEAN DEFAULT true;

-- Query yang menghitung hanya ujian mandatory
AVG(CASE
  WHEN e.is_mandatory THEN COALESCE(sr.percentage, 0)
  ELSE sr.percentage  -- Skip optional exams dari average
END)
```

### **2. Bagaimana dengan ujian yang belum dimulai (scheduled)?**

Jika ujian **belum mulai** (masih upcoming), seharusnya tidak dihitung:

```sql
-- Filter hanya ujian yang sudah selesai (end_time < NOW())
WHERE e.end_time < NOW()  -- Hanya ujian yang sudah lewat deadline
```

### **3. Apakah perlu tolerance date?**

Jika siswa baru masuk kelas di tengah semester:

```sql
-- Hanya hitung ujian yang dibuat SETELAH siswa join kelas
WHERE e.created_at >= s.enrolled_at  -- Jika ada enrollment date
```

---

## ✅ Rekomendasi Implementasi

### **Approach #1: Simple Fix (RECOMMENDED untuk sekarang)**

```sql
-- Update view sederhana
CREATE OR REPLACE VIEW public.student_progress AS
WITH class_exams AS (
  -- Ambil semua ujian di kelas siswa
  SELECT
    s.user_id,
    e.id AS exam_id,
    e.end_time,  -- Filter ujian yang sudah lewat
    COALESCE(sr.percentage, 0) AS exam_score,
    sr.passed,
    ROW_NUMBER() OVER (PARTITION BY s.user_id, e.id ORDER BY sr.created_at DESC) AS rn
  FROM students s
  JOIN classes c ON s.class_id = c.id
  JOIN exams e ON e.class_id = c.id
  LEFT JOIN student_results sr ON sr.student_id = s.user_id AND sr.exam_id = e.id
  WHERE e.end_time < NOW()  -- ✅ Hanya ujian yang sudah selesai
)
SELECT
  u.id AS student_id,
  u.full_name,
  u.email,
  c.name AS class_name,
  COUNT(CASE WHEN ce.exam_score != 0 THEN 1 END) AS exams_taken,
  COUNT(CASE WHEN ce.passed THEN 1 END) AS exams_passed,
  ROUND(AVG(ce.exam_score)::numeric, 2) AS average_score,  -- ✅ FIX: Include 0s
  COUNT(DISTINCT ses.id) AS active_sessions,
  MAX(CASE WHEN ce.exam_score != 0 THEN sr.created_at END) AS last_exam_date
FROM users u
LEFT JOIN students s ON u.id = s.user_id
LEFT JOIN classes c ON s.class_id = c.id
LEFT JOIN class_exams ce ON u.id = ce.user_id AND c.id = (SELECT class_id FROM students WHERE user_id = u.id) AND (ce.rn = 1 OR ce.rn IS NULL)
LEFT JOIN student_results sr ON u.id = sr.student_id
LEFT JOIN student_exam_sessions ses ON u.id = ses.student_id AND ses.status = 'In Progress'
WHERE u.role = 'Student'
GROUP BY u.id, u.full_name, u.email, c.name;
```

**Kelebihan:**
- ✅ Sederhana dan mudah dipahami
- ✅ Menghitung 0 untuk ujian tidak dikerjakan
- ✅ Hanya menghitung ujian yang sudah selesai (end_time < NOW())
- ✅ Menggunakan result terakhir (untuk handle retake)

**Kekurangan:**
- ⚠️ Semua ujian dianggap mandatory
- ⚠️ Tidak ada tolerance untuk siswa baru

### **Approach #2: Advanced (dengan flag is_mandatory)**

Jika nanti ada requirement untuk ujian opsional:

```sql
-- Tambah kolom is_mandatory
ALTER TABLE exams ADD COLUMN is_mandatory BOOLEAN DEFAULT true;

-- Query yang menghitung hanya mandatory exams
WITH class_exams AS (
  SELECT
    s.user_id,
    e.id AS exam_id,
    CASE
      WHEN e.is_mandatory THEN COALESCE(sr.percentage, 0)
      ELSE NULL  -- Skip dari average
    END AS exam_score,
    sr.passed
  FROM students s
  JOIN classes c ON s.class_id = c.id
  JOIN exams e ON e.class_id = c.id AND e.is_mandatory = true  -- ✅ Only mandatory
  LEFT JOIN student_results sr ON sr.student_id = s.user_id AND sr.exam_id = e.id
  WHERE e.end_time < NOW()
)
SELECT
  ...,
  ROUND(AVG(ce.exam_score)::numeric, 2) AS average_score  -- ✅ Exclude NULL (optional exams)
```

---

## 📊 Simulasi Hasil Perubahan

### **Before (Bug):**
| Siswa | Exams Taken | Average |
|-------|-------------|---------|
| Putri | 4/4 (100%) | 83.33% |
| siswa2 | 2/4 (50%) | 83.34% |

❌ **Tidak adil!** siswa2 hanya mengerjakan 50% tapi rata-ratanya sama!

### **After (Fixed):**
| Siswa | Exams Taken | Average | Kelengkapan |
|-------|-------------|---------|------------|
| Putri | 4/4 (100%) | 83.33% | ✅ Complete |
| siswa2 | 2/4 (50%) | 41.67% | ⚠️ Incomplete |

✅ **Adil!** siswa2 yang malas mengerjakan ujian mendapatkan rata-rata yang lebih rendah!

---

## 🎓 Kesimpulan

### **Flaw Utama:**
Query lama hanya menghitung rata-rata dari ujian yang **dikerjakan**, tidak memperhitungkan ujian yang **tidak dikerjakan**.

### **Solusi:**
Gunakan `CROSS JOIN` untuk mendapatkan **SEMUA ujian di kelas**, lalu gunakan `COALESCE(sr.percentage, 0)` untuk memberikan nilai 0 pada ujian yang tidak dikerjakan.

### **Impact:**
- ✅ Lebih adil untuk siswa rajin
- ✅ Motivasi untuk mengerjakan semua ujian
- ✅ Rata-rata mencerminkan kelengkapan, bukan hanya performa

---

**Dokumentasi dibuat:** 4 Februari 2026
**Severity:** HIGH (Critical fairness issue)
**Status:** Identified, solution proposed, awaiting implementation
**Author:** Claude Code Analysis
