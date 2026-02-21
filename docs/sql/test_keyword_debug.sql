-- =====================================================
-- DEBUG: Test apa yang ada di options table untuk Essay
-- =====================================================

-- 1. Cek apa yang ada di options untuk soal Essay
SELECT 
  q.id as question_id,
  q.question_type,
  q.question_text,
  o.id as option_id,
  o.option_text,
  o.is_correct
FROM questions q
LEFT JOIN options o ON q.id = o.question_id
WHERE q.question_type = 'Essay';

-- 2. Cek apakah option_text bisa di-cast ke JSON
SELECT 
  option_text,
  option_text::jsonb as cast_to_jsonb,
  jsonb_valid(option_text) as is_valid_json
FROM options
WHERE question_id = 'YOUR_QUESTION_ID'::UUID
  AND is_correct = true;

-- 3. Test keyword matching langsung
-- Ganti 'YOUR_KEYWORD' dengan keyword dari option_text dan 'YOUR_ANSWER' dengan jawaban siswa
SELECT 
  'YOUR_KEYWORD' as keyword,
  'YOUR_ANSWER' as student_answer,
  LOWER('YOUR_ANSWER') LIKE '%' || LOWER('YOUR_KEYWORD') || '%' as is_match;

-- 4. Test fungsi lengkap
SELECT calculate_keyword_match(
  'YOUR_QUESTION_ID'::UUID,
  'YOUR_STUDENT_ID'::UUID,
  'YOUR_STUDENT_ANSWER'
);
