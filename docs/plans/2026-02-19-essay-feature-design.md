# Fitur Essay - Design Document

## Overview

Dokumen ini menjelaskan design dan implementasi fitur Essay untuk CBT System.

---

## 1. Jenis Ujian

| Jenis | Deskripsi |
|-------|-----------|
| Pilihan Ganda | Ujian dengan soal MC saja (sudah ada) |
| Essay | Ujian dengan soal Essay saja |
| Campuran | Campuran soal MC dan Essay |

---

## 2. Keyword Matching (Sistem Penilaian)

| Parameter | Value |
|-----------|-------|
| Threshold minimum | **50%** keyword cocok = benar |
| Minimum keyword | 2 kata kunci atau 4 suku kata |
| Case sensitivity | Case-insensitive ('Budi' = 'budi' = 'BUDI') |
| Keyword input | Guru bisa masukkan kalimat lengkap atau beberapa keyword |

---

## 3. Database Schema

### Tables yang Sudah Ada (Tidak Perlu Ubah)

| Table | Kolom | Penggunaan |
|-------|-------|-----------|
| `questions` | question_type | 'Essay' untuk soal essay |
| `options` | option_text, is_correct | Simpan keyword (is_correct=true) |
| `student_answers` | answer_text | Simpan jawaban essay siswa |

### Tables Baru

**Tidak ada tabel baru** - menggunakan struktur yang sudah ada.

---

## 4. Database Functions

### Fungsi Baru: `calculate_keyword_match`

```sql
CREATE OR REPLACE FUNCTION calculate_keyword_match(
  p_student_answer TEXT,
  p_question_id UUID
) RETURNS NUMERIC AS $$
DECLARE
  v_total_keywords INTEGER;
  v_matched_keywords INTEGER;
  v_match_percentage NUMERIC;
  v_keyword RECORD;
BEGIN
  -- 1. Hitung total keyword untuk soal ini
  SELECT COUNT(*) INTO v_total_keywords
  FROM options
  WHERE question_id = p_question_id 
    AND is_correct = true;
  
  -- Jika tidak ada keyword, return 0
  IF v_total_keywords = 0 THEN
    RETURN 0;
  END IF;
  
  -- 2. Hitung keyword yang cocok (case-insensitive)
  v_matched_keywords := 0;
  FOR v_keyword IN 
    SELECT option_text FROM options 
    WHERE question_id = p_question_id 
      AND is_correct = true
  LOOP
    -- Cek apakah keyword ada dalam jawaban siswa (case-insensitive)
    IF LOWER(p_student_answer) LIKE '%' || LOWER(v_keyword.option_text) || '%' THEN
      v_matched_keywords := v_matched_keywords + 1;
    END IF;
  END LOOP;
  
  -- 3. Hitung persentase
  v_match_percentage := (v_matched_keywords::NUMERIC / v_total_keywords::NUMERIC) * 100;
  
  RETURN v_match_percentage;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
```

### Modifikasi: `calculate_exam_score`

Fungsi yang ada perlu ditambah logika untuk bedakan MC vs Essay:

```sql
-- Lihat file: docs/sql/essay_feature_migration.sql
```

---

## 5. Frontend - Exam Creation (Guru)

### UI Design

```
┌──────────────────────┐  ┌──────────────────────┐
│ 📋 SOAL MC           │  │ 📝 SOAL ESSAY        │
│ [+ Tambah]          │  │ [+ Tambah]          │
├──────────────────────┤  ├──────────────────────┤
│ soal 1 [Edit][Del]  │  │ soal 1 [Edit][Del]   │
│ [+ Tambah]           │  │ [+ Tambah]           │
└──────────────────────┘  └──────────────────────┘
```

### State Management

- Gunakan **2 list terpisah**: `_mcQuestions` + `_essayQuestions`

### Form Tambah Essay

- **Field**: Pertanyaan + Input Keyword
- **Validasi**: Minimal 2 keyword atau 4 suku kata

---

## 6. Frontend - Exam Screen (Siswa)

| Tipe soal | UI |
|-----------|-----|
| Pilihan Ganda | Radio button A/B/C/D (sudah ada) |
| Essay | TextField untuk jawaban essay → simpan ke `answer_text` |

---

## 7. Frontend - Answer Review (Siswa)

| Tipe soal | UI |
|-----------|-----|
| Pilihan Ganda | Opsi dengan warna hijau/merah (sudah ada) |
| Essay | Tampilkan jawaban siswa + keyword + hasil (✅/❌ + persentase match) |

---

## 8. Files yang Perlu Diubah

### Database
- File: `docs/sql/essay_feature_migration.sql`

### Frontend
| File | Action |
|------|--------|
| `lib/screens/teacher/exam_creation_screen.dart` | UI buat soal MC + Essay |
| `lib/screens/student/exam_screen.dart` | UI jawab soal MC + Essay |
| `lib/screens/student/student_answer_review.dart` | Review jawaban MC + Essay |

---

## 9. Yang Di-Skip (Belum jadi prioritas)

- Teacher Override (penilaian manual oleh guru)

---

## 10. Cara Migrasi

1. Jalankan SQL dari `docs/sql/essay_feature_migration.sql` di Supabase SQL Editor
2. Rebuild Flutter app
3. Test fitur Essay

---

## 11. Catatan Penting

- Semua keyword disimpan di tabel `options` dengan `is_correct = true`
- Untuk MC, jawaban benar hanya 1 opsi
- Untuk Essay, jawaban benar bisa多个 keyword
- Case-insensitive matching

---

**Dibuat:** 2026-02-19
**Versi:** 1.0
