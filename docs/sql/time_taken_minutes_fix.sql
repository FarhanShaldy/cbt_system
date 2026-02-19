-- =====================================================
-- FIX: time_taken_minutes Calculation
-- =====================================================
-- Masalah: time_taken_minutes menghasilkan nilai negatif atau salah
-- Solusi: Hitung menggunakan remaining_time dengan ceil()
--
-- Cara pakai:
-- 1. Copy semua SQL di bawah ini
-- 2. Paste di Supabase SQL Editor
-- 3. Run
-- =====================================================

-- =====================================================
-- 1. CREATE OR REPLACE: auto_store_exam_results
-- =====================================================
-- Function ini akan:
-- - Simpan jawaban siswa ke student_results
-- - Hitung time_taken_minutes dengan benar
-- =====================================================

CREATE OR REPLACE FUNCTION auto_store_exam_results(
  p_student_id UUID,
  p_exam_id UUID
)
RETURNS VOID AS $$
DECLARE
  v_session_id UUID;
  v_time_taken_minutes INTEGER;
  v_duration_minutes INTEGER;
  v_remaining_time INTEGER;
  v_total_questions INTEGER;
  v_correct_answers INTEGER;
  v_wrong_answers INTEGER;
  v_unanswered_questions INTEGER;
  v_percentage NUMERIC;
  v_passed BOOLEAN;
  v_grade TEXT;
  v_score INTEGER;
BEGIN
  -- Get session ID
  SELECT id INTO v_session_id
  FROM student_exam_sessions
  WHERE student_id = p_student_id AND exam_id = p_exam_id;

  -- Get exam duration
  SELECT et.duration_minutes INTO v_duration_minutes
  FROM exams e
  JOIN exam_types et ON e.exam_type_id = et.id
  WHERE e.id = p_exam_id;

  -- Get remaining time from session
  SELECT COALESCE(remaining_time, v_duration_minutes * 60) INTO v_remaining_time
  FROM student_exam_sessions
  WHERE student_id = p_student_id AND exam_id = p_exam_id;

  -- Calculate time_taken_minutes: (duration - remaining) / 60, then CEIL
  -- Jika kurang dari 1 menit, jadi 1 menit (CEIL)
  v_time_taken_minutes := CEIL((v_duration_minutes * 60 - v_remaining_time) / 60.0);
  
  -- Jika negatif (error), set ke 0
  IF v_time_taken_minutes < 0 THEN
    v_time_taken_minutes := 0;
  END IF;

  RAISE NOTICE '🕐 [TIME] Duration: % min, Remaining: % sec, Time taken: % min', 
    v_duration_minutes, v_remaining_time, v_time_taken_minutes;

  -- Get score from calculate_exam_score
  SELECT * INTO v_score, v_total_questions, v_correct_answers, v_wrong_answers, 
    v_unanswered_questions, v_percentage, v_passed, v_grade
  FROM calculate_exam_score(p_student_id, p_exam_id);

  -- Insert or Update student_results
  INSERT INTO student_results (
    student_id,
    exam_id,
    score,
    total_questions,
    correct_answers,
    wrong_answers,
    unanswered_questions,
    percentage,
    passed,
    grade,
    time_taken_minutes,
    completion_time,
    session_id,
    created_at,
    updated_at
  )
  VALUES (
    p_student_id,
    p_exam_id,
    v_score,
    v_total_questions,
    v_correct_answers,
    v_wrong_answers,
    v_unanswered_questions,
    v_percentage,
    v_passed,
    v_grade,
    v_time_taken_minutes,
    NOW(),
    v_session_id,
    NOW(),
    NOW()
  )
  ON CONFLICT (student_id, exam_id) DO UPDATE SET
    score = EXCLUDED.score,
    total_questions = EXCLUDED.total_questions,
    correct_answers = EXCLUDED.correct_answers,
    wrong_answers = EXCLUDED.wrong_answers,
    unanswered_questions = EXCLUDED.unanswered_questions,
    percentage = EXCLUDED.percentage,
    passed = EXCLUDED.passed,
    grade = EXCLUDED.grade,
    time_taken_minutes = EXCLUDED.time_taken_minutes,
    completion_time = EXCLUDED.completion_time,
    session_id = EXCLUDED.session_id,
    updated_at = NOW();

  RAISE NOTICE '✅ [RESULT] Saved with time_taken_minutes: % minutes', v_time_taken_minutes;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- 2. TEST FUNCTION
-- =====================================================
-- COPY & RUN di SQL Editor untuk test:

/*
-- Test dengan data yang ada
SELECT auto_store_exam_results(
  'YOUR_STUDENT_UUID'::UUID,
  'YOUR_EXAM_UUID'::UUID
);

-- Cek hasil
SELECT * FROM student_results 
WHERE exam_id = 'YOUR_EXAM_UUID'::UUID;
*/

-- =====================================================
-- 3. CATATAN
-- =====================================================
/*
- Function ini mengoverride time_taken_minutes dari calculate_exam_score
- Menggunakan CEIL() - jika lebih dari 0 detik, jadi 1 menit
- Contoh: 45 menit - 44 menit 55 detik = 0.08 menit → CEIL = 1 menit
*/
