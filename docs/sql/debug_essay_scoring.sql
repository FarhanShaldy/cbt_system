-- =====================================================
-- DEBUG: Essay Scoring Issues
-- Run these queries in Supabase SQL Editor
-- =====================================================

-- Query 1: Cek jawaban essay di student_answers
-- Pastikan answer_text tidak NULL dan ada isinya
SELECT 
  sa.question_id,
  q.question_type,
  q.question_text,
  sa.answer_text,
  sa.student_id
FROM student_answers sa
JOIN questions q ON sa.question_id = q.id
WHERE q.question_type = 'Essay'
  AND sa.answer_text IS NOT NULL
  AND sa.answer_text != '';

-- Query 2: Cek question_type di questions untuk exam tertentu
-- Ganti 'YOUR_EXAM_ID' dengan exam ID yang mau dicek
SELECT id, question_type, question_text 
FROM questions 
WHERE exam_id = 'YOUR_EXAM_ID'::UUID;

-- Query 3: Test calculate_keyword_match function
-- Ganti dengan data yang sesuai:
-- - 'QUESTION_ID' = ID soal essay
-- - 'STUDENT_ID' = ID siswa
-- - 'JAWABAN_SISWA' = jawaban yang diketik siswa
SELECT calculate_keyword_match(
  'QUESTION_ID'::UUID,
  'STUDENT_ID'::UUID,
  'JAWABAN_SISWA'
);

-- Query 4: Test calculate_exam_score langsung
-- Ganti dengan ID yang sesuai
SELECT * FROM calculate_exam_score('STUDENT_ID'::UUID, 'EXAM_ID'::UUID);
