# Analisis Sistem Penilaian CBT System

## 📊 Overview
Dokumentasi ini menjelaskan bagaimana sistem penilaian (grading system) bekerja dalam CBT System, mulai dari pengumpulan jawaban siswa hingga perhitungan nilai akhir.

---

## 🔄 Alur Penilaian (End-to-End Flow)

### 1. **Siswa Menjawab Soal**
```
Student Exam Screen → submitAnswer() → student_answers table
```

**Detail:**
- Fungsi: `ExamService.submitAnswer()` di `lib/services/exam_service.dart:187-212`
- Setiap jawaban disimpan ke tabel `student_answers` dengan informasi:
  - `student_id`: ID siswa
  - `exam_id`: ID ujian
  - `question_id`: ID soal
  - `selected_option_id`: ID jawaban yang dipilih
  - `answer_time`: Waktu jawaban
- Menggunakan **UPSERT** dengan `ON CONFLICT` untuk menghindari duplikasi

### 2. **Siswa Menyelesaikan Ujian**
```
Finish Exam Button → finishExam() → Update session + Calculate results
```

**Detail:**
- Fungsi: `ExamService.finishExam()` di `lib/services/exam_service.dart:238-262`
- Melakukan 2 operasi:
  1. Update `student_exam_sessions` set `status = 'Completed'` dan `end_time`
  2. Memanggil RPC function `auto_store_exam_results()`

---

## 🧮 Perhitungan Nilai (Scoring Logic)

### **Core Function: `calculate_exam_score()`**

Lokasi: Supabase Database Function (PostgreSQL)

**📌 Input Parameters:**
```sql
p_student_id UUID
p_exam_id UUID
```

**📌 Output Fields:**
- `score` - Nilai mentah (jumlah jawaban benar)
- `total_questions` - Total soal
- `correct_answers` - Jumlah jawaban benar
- `wrong_answers` - Jumlah jawaban salah
- `unanswered_questions` - Jumlah soal tidak dijawab
- `percentage` - Persentase nilai (0-100)
- `passed` - Status lulus/tidak (boolean)
- `grade` - Nilai huruf (A/B/C/D/F)
- `time_taken_minutes` - Waktu mengerjakan (dalam menit)

---

## 🔍 Step-by-Step Perhitungan

### **Step 1: Hitung Total Soal & Passing Score**
```sql
SELECT
  COUNT(q.id),              -- Total soal
  et.passing_score,         -- Nilai minimum untuk lulus
  et.duration_minutes       -- Durasi ujian
FROM exams e
JOIN exam_types et ON e.exam_type_id = et.id
LEFT JOIN questions q ON e.id = q.exam_id
WHERE e.id = p_exam_id
GROUP BY et.passing_score, et.duration_minutes;
```

**Hasil:**
- `v_total_questions` = Total soal dalam ujian
- `v_exam_type_passing_score` = Nilai minimum lulus (default: 70)
- `v_time_taken_minutes` = Durasi ujian dalam menit

---

### **Step 2: Hitung Jawaban Benar**
```sql
SELECT COUNT(*)
INTO v_correct_answers
FROM student_answers sa
JOIN options o ON sa.selected_option_id = o.id
WHERE sa.student_id = p_student_id
  AND sa.exam_id = p_exam_id
  AND o.is_correct = true;  -- ✅ Kunci: Filter jawaban benar
```

**Logika:**
- Join `student_answers` dengan `options`
- Filter hanya jawaban yang `is_correct = true`
- Hitung jumlah record yang match

---

### **Step 3: Hitung Jawaban Salah**
```sql
SELECT COUNT(*)
INTO v_wrong_answers
FROM student_answers sa
JOIN options o ON sa.selected_option_id = o.id
WHERE sa.student_id = p_student_id
  AND sa.exam_id = p_exam_id
  AND o.is_correct = false;  -- ❌ Kunci: Filter jawaban salah
```

**Logika:**
- Sama seperti Step 2, tapi filter `is_correct = false`

---

### **Step 4: Hitung Soal Tidak Dijawab**
```sql
v_unanswered_questions := v_total_questions - (v_correct_answers + v_wrong_answers);
```

**Logika:**
- Total soal dikurangi (jawaban benar + jawaban salah)
- Contoh:
  - Total soal: 10
  - Benar: 7
  - Salah: 2
  - **Tidak dijawab: 10 - (7 + 2) = 1**

---

### **Step 5: Hitung Persentase Nilai**
```sql
IF v_total_questions > 0 THEN
  v_percentage := (v_correct_answers::DECIMAL / v_total_questions::DECIMAL) * 100;
ELSE
  v_percentage := 0;
END IF;
```

**Rumus:**
```
Percentage = (Jumlah Benar / Total Soal) × 100

Contoh:
- Benar: 8
- Total: 10
- Percentage = (8 / 10) × 100 = 80%
```

**Catatan:**
- Menggunakan konversi ke `DECIMAL` untuk presisi
- Jika `total_questions = 0`, percentage = 0

---

### **Step 6: Hitung Waktu Mengerjakan**
```sql
SELECT (et.duration_minutes * 60.0 - COALESCE(ses.remaining_time, et.duration_minutes * 60.0)) / 60.0
INTO v_time_taken_minutes
FROM exam_types et
JOIN exams e ON e.exam_type_id = et.id
LEFT JOIN student_exam_sessions ses ON ses.exam_id = e.id AND ses.student_id = p_student_id
WHERE e.id = p_exam_id;
```

**Rumus:**
```
Time Taken = (Duration in seconds - Remaining Time) / 60

Contoh:
- Durasi ujian: 45 menit = 2700 detik
- Sisa waktu: 1200 detik
- Time Taken = (2700 - 1200) / 60 = 25 menit
```

**Catatan:**
- `COALESCE()` digunakan untuk handle NULL (jika `remaining_time` tidak ada)
- Menghitung dari durasi dikurangi sisa waktu, bukan dari `start_time` dan `end_time`

---

### **Step 7: Tentukan Status Lulus**
```sql
v_passed := v_percentage >= v_exam_type_passing_score;
```

**Logika:**
```
IF Percentage >= Passing Score THEN
  Passed = TRUE
ELSE
  Passed = FALSE
END IF

Contoh:
- Percentage: 75%
- Passing Score: 70
- Result: 75 >= 70 = TRUE ✅ LULUS
```

---

### **Step 8: Tentukan Nilai Huruf (Grade)**
```sql
CASE
  WHEN v_percentage >= 90 THEN 'A'
  WHEN v_percentage >= 80 THEN 'B'
  WHEN v_percentage >= 70 THEN 'C'
  WHEN v_percentage >= 60 THEN 'D'
  ELSE 'F'
END AS grade
```

**Skema Penilaian:**
| Range Persentase | Grade | Keterangan |
|------------------|-------|------------|
| 90% - 100% | A | Sangat Baik |
| 80% - 89% | B | Baik |
| 70% - 79% | C | Cukup |
| 60% - 69% | D | Kurang |
| 0% - 59% | F | Gagal |

---

### **Step 9: Simpan Hasil ke Database**
Function: `auto_store_exam_results()`

```sql
INSERT INTO student_results (
  student_id,
  exam_id,
  score,                    -- Jumlah benar
  total_questions,
  correct_answers,
  wrong_answers,
  unanswered_questions,
  percentage,              -- Persentase (0-100)
  time_taken_minutes,
  completion_time,
  grade,                   -- A/B/C/D/F
  passed,                  -- TRUE/FALSE
  session_id
)
VALUES (
  p_student_id,
  p_exam_id,
  result.score,
  result.total_questions,
  result.correct_answers,
  result.wrong_answers,
  result.unanswered_questions,
  result.percentage,
  result.time_taken_minutes,
  NOW(),
  result.grade,
  result.passed,
  v_session_id
)
ON CONFLICT (student_id, exam_id)
DO UPDATE SET ...;  -- Update jika sudah ada
```

**Catatan:**
- Menggunakan `ON CONFLICT` untuk handle **re-take exam**
- Jika siswa mengulang ujian, record yang lama akan diupdate

---

## 📋 Contoh Nyata (Real Example)

Dari database yang ada:

### **Data Siswa:**
- Nama: Putri Nur Ashri Prabowo
- Exam: UAS Kimia
- Passing Score: 75

### **Jawaban Siswa:**
| Question | Selected Option | Is Correct |
|----------|-----------------|------------|
| 1 | Meningkatkan pemahaman konsep dasar | ✅ True |
| 2 | Analisis dan sintesis | ✅ True |
| 3 | Berlatih secara teratur | ✅ True |

### **Perhitungan:**
```
1. Total Questions = 3
2. Correct Answers = 3
3. Wrong Answers = 0
4. Unanswered = 3 - (3 + 0) = 0
5. Percentage = (3 / 3) × 100 = 100%
6. Time Taken = 0 menit (data tidak lengkap)
7. Passed = 100 >= 75 = TRUE ✅
8. Grade = 100 >= 90 = 'A' ✅
```

### **Hasil Akhir di Database:**
```json
{
  "score": 3,
  "total_questions": 3,
  "correct_answers": 3,
  "wrong_answers": 0,
  "unanswered_questions": 0,
  "percentage": "100.00",
  "time_taken_minutes": 0,
  "grade": "A",
  "passed": true
}
```

---

## 🔗 Tabel-Tabel Terkait

### **1. questions**
```sql
- id: UUID (PK)
- exam_id: UUID (FK)
- question_number: INTEGER
- question_text: TEXT
- question_type: TEXT ('MultipleChoice', 'TrueFalse', 'Essay')
- points: INTEGER (default: 1)  -- ⚠️ Saat ini tidak dipakai
```

### **2. options**
```sql
- id: UUID (PK)
- question_id: UUID (FK)
- option_text: TEXT
- is_correct: BOOLEAN  -- ✅ KUNCI PENILAIAN
- option_letter: CHAR (A, B, C, D, etc.)
```

### **3. student_answers**
```sql
- id: UUID (PK)
- student_id: UUID (FK)
- exam_id: UUID (FK)
- question_id: UUID (FK)
- selected_option_id: UUID (FK)  -- Jawaban siswa
- answer_time: TIMESTAMPTZ
- time_spent_seconds: INTEGER
```

### **4. student_results**
```sql
- id: UUID (PK)
- student_id: UUID (FK)
- exam_id: UUID (FK)
- session_id: UUID (FK)
- score: INTEGER
- total_questions: INTEGER
- correct_answers: INTEGER
- wrong_answers: INTEGER
- unanswered_questions: INTEGER
- percentage: NUMERIC(5,2)
- time_taken_minutes: INTEGER
- completion_time: TIMESTAMPTZ
- grade: TEXT
- passed: BOOLEAN
```

### **5. exam_types**
```sql
- id: UUID (PK)
- name: TEXT ('Ujian Harian', 'UTS', 'UAS')
- duration_minutes: INTEGER
- passing_score: INTEGER  -- ✅ KUNJI LULUS/TIDAK
```

---

## ⚠️ Catatan Penting

### **1. Points per Question Tidak Dipakai**
- Setiap soal memiliki field `points` di tabel `questions`
- Namun, dalam perhitungan saat ini, **semua soal dianggap bernilai sama**
- `score` = jumlah benar (bukan total points)

### **2. Weighted Scoring Belum Implement**
Jika ingin membuat soal dengan bobot berbeda, perlu modifikasi:
```sql
-- Saat ini (simple scoring):
v_correct_answers := COUNT(*)

-- Weighted scoring (future enhancement):
v_correct_answers := SUM(q.points)
FROM student_answers sa
JOIN questions q ON sa.question_id = q.id
JOIN options o ON sa.selected_option_id = o.id
WHERE o.is_correct = true
```

### **3. Essay Questions**
- Tipe soal `Essay` ada di database
- Namun, penilaian essay **belum otomatis** (memerlukan manual grading)
- Field `is_reviewed` di `student_answers` untuk tracking

---

## 🎯 Kesimpulan

Sistem penilaian CBT System menggunakan pendekatan **simple scoring**:
1. ✅ Setiap jawaban benar = 1 poin
2. ✅ Persentase = (Benar / Total) × 100
3. ✅ Grade berdasarkan range persentase
4. ✅ Lulus jika persentase ≥ passing_score
5. ✅ Menggunakan PostgreSQL RPC function untuk efisiensi

**Kelebihan:**
- ✅ Cepat dan efisien
- ✅ Akurat untuk pilihan ganda
- ✅ Transactional (aman dari data corruption)

**Kekurangan:**
- ⚠️ Tidak support weighted scoring per soal
- ⚠️ Essay belum ter-grading otomatis
- ⚠️ Tidak ada sistem partial credit

---

## 📝 Referensi Kode

### **Flutter (Dart):**
- `lib/services/exam_service.dart:238-262` - `finishExam()`
- `lib/services/exam_service.dart:187-212` - `submitAnswer()`

### **Supabase (PostgreSQL):**
- `public.auto_store_exam_results()` - RPC function utama
- `public.calculate_exam_score()` - Core calculation logic
- `public.validate_exam_setup()` - Validasi soal

---

**Dokumentasi dibuat:** 4 Februari 2026
**Versi CBT System:** 1.10.0 Alpha
**Author:** Claude Code Analysis
