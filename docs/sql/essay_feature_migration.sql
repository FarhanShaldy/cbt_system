-- =====================================================
-- ESSAY FEATURE MIGRATION
-- CBT System - Database Migration
-- =====================================================
-- Created: 2026-02-19
-- Description: Menambahkan fungsi keyword matching untuk soal Essay
-- =====================================================

-- =====================================================
-- 1. DROP EXISTING FUNCTIONS (Jika sudah ada)
-- =====================================================

DROP FUNCTION IF EXISTS calculate_keyword_match(UUID);
DROP FUNCTION IF EXISTS calculate_exam_score(UUID, UUID);

-- =====================================================
-- 2. FUNGSI: calculate_keyword_match
-- =====================================================
-- Fungsi untuk menghitung persentase kemiripan jawaban essay
-- dengan keyword yang benar (case-insensitive)
--
-- Parameter:
--   p_student_answer: TEXT - Jawaban siswa
--   p_question_id: UUID - ID soal essay
--
-- Return:
--   NUMERIC (0-100) - Persentase keyword yang cocok
--
-- Contoh:
--   SELECT calculate_keyword_match('Fotosintesis menggunakan klorofil', 'uuid-soal');
--   Returns: 25.00 (jika 1 dari 4 keyword cocok)
-- =====================================================

DROP FUNCTION IF EXISTS calculate_keyword_match;

CREATE OR REPLACE FUNCTION calculate_keyword_match(
  p_student_answer TEXT,
  p_question_id UUID
) RETURNS NUMERIC AS $$
DECLARE
  v_total_keywords INTEGER;
  v_matched_keywords INTEGER;
  v_match_percentage NUMERIC;
  v_keyword TEXT;
  v_keywords_json JSONB;
  v_keyword_array TEXT[];
  v_is_json_format BOOLEAN := false;
BEGIN
  IF p_student_answer IS NULL OR p_student_answer = '' THEN
    RETURN 0;
  END IF;

  SELECT 
    CASE WHEN option_text::jsonb IS NOT NULL THEN true ELSE false END,
    option_text::jsonb
  INTO v_is_json_format, v_keywords_json
  FROM options
  WHERE question_id = p_question_id AND is_correct = true
  ORDER BY id ASC
  LIMIT 1;

  IF v_is_json_format AND v_keywords_json IS NOT NULL THEN
    v_keyword_array := ARRAY(SELECT jsonb_array_elements_text(v_keywords_json));
    v_total_keywords := array_length(v_keyword_array, 1);
  ELSE
    SELECT COUNT(*) INTO v_total_keywords
    FROM options
    WHERE question_id = p_question_id AND is_correct = true;
  END IF;
  
  IF COALESCE(v_total_keywords, 0) = 0 THEN
    RETURN 0;
  END IF;
  
  v_matched_keywords := 0;
  
  IF v_is_json_format AND v_keywords_json IS NOT NULL THEN
    FOR v_keyword IN SELECT jsonb_array_elements_text(v_keywords_json)
    LOOP
      IF LOWER(p_student_answer) LIKE '%' || LOWER(v_keyword) || '%' THEN
        v_matched_keywords := v_matched_keywords + 1;
      END IF;
    END LOOP;
  ELSE
    FOR v_keyword IN 
      SELECT option_text FROM options 
      WHERE question_id = p_question_id AND is_correct = true
    LOOP
      IF LOWER(p_student_answer) LIKE '%' || LOWER(v_keyword) || '%' THEN
        v_matched_keywords := v_matched_keywords + 1;
      END IF;
    END LOOP;
  END IF;
  
  v_match_percentage := (v_matched_keywords::NUMERIC / v_total_keywords::NUMERIC) * 100;
  
  RETURN v_match_percentage;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;


-- =====================================================
-- 3. FUNGSI: calculate_exam_score (MODIFIED)
-- =====================================================
-- Modifikasi fungsi calculate_exam_score untuk support soal Essay
-- dengan keyword matching
--
-- CATATAN: Fungsi ini MEMANGGIL fungsi calculate_keyword_match
-- Pastikan fungsi di atas sudah dibuat terlebih dahulu!
-- =====================================================

CREATE OR REPLACE FUNCTION calculate_exam_score(
  p_student_id UUID,
  p_exam_id UUID
) RETURNS TABLE (
  score INTEGER,
  total_questions INTEGER,
  correct_answers INTEGER,
  wrong_answers INTEGER,
  unanswered_questions INTEGER,
  percentage NUMERIC,
  passed BOOLEAN,
  grade TEXT
) AS $$
DECLARE
  v_total_questions INTEGER;
  v_mc_questions INTEGER;
  v_essay_questions INTEGER;
  v_mc_correct INTEGER;
  v_essay_correct INTEGER;
  v_correct_answers INTEGER;
  v_wrong_answers INTEGER;
  v_unanswered_questions INTEGER;
  v_percentage NUMERIC;
  v_passed BOOLEAN;
  v_exam_type_passing_score INTEGER;
  v_question RECORD;
  v_student_answer TEXT;
  v_essay_match NUMERIC;
  v_total_keywords INTEGER;
  v_matched_keywords INTEGER;
  v_keyword RECORD;
BEGIN
  -- Get exam details and passing score
  SELECT
    COUNT(q.id),
    et.passing_score,
    COUNT(CASE WHEN q.question_type = 'MultipleChoice' THEN 1 END),
    COUNT(CASE WHEN q.question_type = 'Essay' THEN 1 END)
  INTO v_total_questions, v_exam_type_passing_score, v_mc_questions, v_essay_questions
  FROM exams e
  JOIN exam_types et ON e.exam_type_id = et.id
  LEFT JOIN questions q ON e.id = q.exam_id
  WHERE e.id = p_exam_id
  GROUP BY et.passing_score;

  -- ====== HITUNG PILIHAN GANDA ======
  SELECT COUNT(*)
  INTO v_mc_correct
  FROM student_answers sa
  JOIN questions q ON sa.question_id = q.id
  JOIN options o ON sa.selected_option_id = o.id
  WHERE sa.student_id = p_student_id
    AND sa.exam_id = p_exam_id
    AND q.question_type = 'MultipleChoice'
    AND o.is_correct = true;

  -- ====== HITUNG ESSAY ======
  v_essay_correct := 0;
  FOR v_question IN 
    SELECT id, question_text FROM questions 
    WHERE exam_id = p_exam_id AND question_type = 'Essay'
  LOOP
    -- Ambil jawaban siswa untuk soal ini
    SELECT sa.answer_text INTO v_student_answer
    FROM student_answers sa
    WHERE sa.student_id = p_student_id
      AND sa.question_id = v_question.id
      AND sa.exam_id = p_exam_id;
    
    -- Jika siswa menjawab, hitung match
    IF v_student_answer IS NOT NULL AND v_student_answer != '' THEN
      -- Hitung jumlah keyword total untuk soal ini
      SELECT COUNT(*) INTO v_total_keywords
      FROM options
      WHERE question_id = v_question.id AND is_correct = true;
      
      -- Hitung keyword yang cocok
      v_matched_keywords := 0;
      FOR v_keyword IN 
        SELECT option_text FROM options 
        WHERE question_id = v_question.id AND is_correct = true
      LOOP
        IF LOWER(v_student_answer) LIKE '%' || LOWER(v_keyword.option_text) || '%' THEN
          v_matched_keywords := v_matched_keywords + 1;
        END IF;
      END LOOP;
      
      -- Hitung threshold dinamis: ceil(total_keywords / 2)
      -- Jika 1 keyword â†’ butuh 1 (100%)
      -- Jika 2 keyword â†’ butuh 1 (50%)
      -- Jika 3 keyword â†’ butuh 2 (67%)
      -- Jika 4 keyword â†’ butuh 2 (50%)
      -- Dll
      v_percentage := CEIL(v_total_keywords::NUMERIC / 2);
      
      -- Jika matched >= threshold, anggap benar
      IF v_matched_keywords >= v_percentage AND v_total_keywords > 0 THEN
        v_essay_correct := v_essay_correct + 1;
      END IF;
    END IF;
  END LOOP;

  -- ====== GABUNGKAN HASIL ======
  -- Correct answers = MC correct + Essay correct
  v_correct_answers := COALESCE(v_mc_correct, 0) + COALESCE(v_essay_correct, 0);

  -- Calculate wrong answers (for MC only - Essay tidak dihitung salah secara langsung)
  SELECT COUNT(*)
  INTO v_wrong_answers
  FROM student_answers sa
  JOIN questions q ON sa.question_id = q.id
  JOIN options o ON sa.selected_option_id = o.id
  WHERE sa.student_id = p_student_id
    AND sa.exam_id = p_exam_id
    AND q.question_type = 'MultipleChoice'
    AND o.is_correct = false;

  -- Calculate unanswered questions
  -- MC: tidak jawab = salah
  -- Essay: tidak jawab = tidak dihitung (tidak dianggap salah untuk sekarang)
  v_unanswered_questions := v_total_questions - (v_correct_answers + v_wrong_answers);

  -- Calculate percentage
  IF v_total_questions > 0 THEN
    v_percentage := (v_correct_answers::NUMERIC / v_total_questions::NUMERIC) * 100;
  ELSE
    v_percentage := 0;
  END IF;

  -- Determine if passed
  v_passed := v_percentage >= v_exam_type_passing_score;

  -- Return results
  RETURN QUERY SELECT
    v_correct_answers AS score,
    v_total_questions,
    v_correct_answers,
    v_wrong_answers,
    v_unanswered_questions,
    v_percentage,
    v_passed,
    CASE
      WHEN v_percentage >= 90 THEN 'A'
      WHEN v_percentage >= 80 THEN 'B'
      WHEN v_percentage >= 70 THEN 'C'
      WHEN v_percentage >= 60 THEN 'D'
      ELSE 'F'
    END AS grade;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- 4. CATATAN MIGRASI
-- =====================================================

/*
LANGKAH MIGRASI:

1. Jalankan script ini di Supabase SQL Editor
   - Urutan: å…ˆ buat calculate_keyword_match, baru calculate_exam_score

2. Verifikasi fungsi dibuat dengan benar:
   SELECT calculate_keyword_match('Fotosintesis menggunakan klorofil dan cahaya', 'uuid-test');
   
3. Test dengan data sample:
   - Buat soal Essay dengan keyword
   - Coba fungsi grading
   
4. Jika ada error, bisa di-drop dan dibuat ulang:
   DROP FUNCTION IF EXISTS calculate_keyword_match(UUID);
   DROP FUNCTION IF EXISTS calculate_exam_score(UUID, UUID);

CATATAN PENTING:
- Untuk soal Essay, keyword disimpan di tabel options dengan is_correct = true
- Case-insensitive: 'klorofil' = 'Klorofil' = 'KLOROFIL'
- Threshold: 50% keyword cocok = benar
*/

-- =====================================================
-- UPDATE: JSON ARRAY SUPPORT (2026-02-19)
-- =====================================================
-- Fungsi baru yang mendukung format JSON array
-- Jalankan ini di Supabase SQL Editor untuk update fungsi
-- 
-- DROP OLD FUNCTION FIRST:
-- DROP FUNCTION IF EXISTS calculate_keyword_match(TEXT, UUID);
--
-- =====================================================

CREATE OR REPLACE FUNCTION calculate_keyword_match(
  p_student_answer TEXT,
  p_question_id UUID
) RETURNS NUMERIC AS $
DECLARE
  v_total_keywords INTEGER;
  v_matched_keywords INTEGER;
  v_match_percentage NUMERIC;
  v_keyword TEXT;
  v_keywords_json JSONB;
  v_keyword_array TEXT[];
  v_is_json_format BOOLEAN := false;
BEGIN
  IF p_student_answer IS NULL OR p_student_answer = '' THEN
    RETURN 0;
  END IF;

  SELECT 
    CASE WHEN option_text::jsonb IS NOT NULL THEN true ELSE false END,
    option_text::jsonb
  INTO v_is_json_format, v_keywords_json
  FROM options
  WHERE question_id = p_question_id AND is_correct = true
  ORDER BY id ASC
  LIMIT 1;

  IF v_is_json_format AND v_keywords_json IS NOT NULL THEN
    v_keyword_array := ARRAY(SELECT jsonb_array_elements_text(v_keywords_json));
    v_total_keywords := array_length(v_keyword_array, 1);
  ELSE
    SELECT COUNT(*) INTO v_total_keywords
    FROM options
    WHERE question_id = p_question_id AND is_correct = true;
  END IF;
  
  IF COALESCE(v_total_keywords, 0) = 0 THEN
    RETURN 0;
  END IF;
  
  v_matched_keywords := 0;
  
  IF v_is_json_format AND v_keywords_json IS NOT NULL THEN
    FOR v_keyword IN SELECT jsonb_array_elements_text(v_keywords_json)
    LOOP
      IF LOWER(p_student_answer) LIKE '%' || LOWER(v_keyword) || '%' THEN
        v_matched_keywords := v_matched_keywords + 1;
      END IF;
    END LOOP;
  ELSE
    FOR v_keyword IN 
      SELECT option_text FROM options 
      WHERE question_id = p_question_id AND is_correct = true
    LOOP
      IF LOWER(p_student_answer) LIKE '%' || LOWER(v_keyword) || '%' THEN
        v_matched_keywords := v_matched_keywords + 1;
      END IF;
    END LOOP;
  END IF;
  
  v_match_percentage := (v_matched_keywords::NUMERIC / v_total_keywords::NUMERIC) * 100;
  
  RETURN v_match_percentage;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- END OF MIGRATION
-- =====================================================


  
-- =====================================================  
-- UPDATED FUNCTION - JSON ARRAY SUPPORT  
-- =====================================================  
  
DROP FUNCTION IF EXISTS calculate_keyword_match; 
