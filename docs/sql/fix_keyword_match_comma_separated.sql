-- =====================================================
-- FIX: calculate_keyword_match function
-- Support comma-separated plain text with numeric exact match
-- 
-- Format yang didukung:
-- 1. JSON array: ["keyword1", "keyword2", "keyword3"]
-- 2. Plain text dengan koma: "keyword1, keyword2, keyword3"  
-- 3. Single keyword: "keyword"
-- 4. Numeric exact match: "9" atau "3.14" (untuk soal matematika)
--
-- Logika:
-- - Kalau jawaban & keyword sama-sama angka → exact match (100 atau 0)
-- - Kalau jawaban non-angka → cocokkan keyword dengan LIKE (contains)
-- =====================================================

DROP FUNCTION IF EXISTS calculate_keyword_match(TEXT, UUID);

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
  v_is_keyword_numeric BOOLEAN := false;
  v_is_answer_numeric BOOLEAN := false;
  v_keyword_text TEXT;
BEGIN
  -- Handle NULL or empty answer
  IF p_student_answer IS NULL OR p_student_answer = '' THEN
    RETURN 0;
  END IF;

  -- Check if student answer is numeric (only digits, possibly with decimal)
  -- support format: 9, 3.14, -5, 0.5
  IF p_student_answer ~ '^[0-9]+(\.[0-9]+)?$' THEN
    v_is_answer_numeric := true;
  END IF;

  -- Ambil option_text dari tabel options
  SELECT 
    CASE WHEN option_text::jsonb IS NOT NULL THEN true ELSE false END,
    option_text::jsonb,
    o.option_text
  INTO v_is_json_format, v_keywords_json, v_keyword_text
  FROM options o
  WHERE o.question_id = p_question_id AND o.is_correct = true
  ORDER BY o.id ASC
  LIMIT 1;

  IF v_keyword_text IS NULL OR v_keyword_text = '' THEN
    RETURN 0;
  END IF;

  -- Check if keyword is numeric (plain text format)
  -- Jika bukan format JSON dan hanya satu kata yang merupakan angka
  IF NOT v_is_json_format AND v_keyword_text ~ '^[0-9]+(\.[0-9]+)?$' THEN
    v_is_keyword_numeric := true;
  END IF;

  -- If both keyword and answer are numeric, use exact match
  IF v_is_keyword_numeric AND v_is_answer_numeric THEN
    -- Exact numeric match
    IF TRIM(p_student_answer) = TRIM(v_keyword_text) THEN
      RETURN 100; -- 100% match
    ELSE
      RETURN 0;   -- 0% match
    END IF;
  END IF;

  -- Parse keywords berdasarkan format
  IF v_is_json_format AND v_keywords_json IS NOT NULL THEN
    -- Format JSON: ["keyword1", "keyword2", "keyword3"]
    v_keyword_array := ARRAY(SELECT jsonb_array_elements_text(v_keywords_json));
    v_total_keywords := array_length(v_keyword_array, 1);
  ELSIF position(',' IN v_keyword_text) > 0 THEN
    -- Format comma-separated: "keyword1, keyword2, keyword3"
    -- Split berdasarkan koma dan trim whitespace
    v_keyword_array := ARRAY(
      SELECT trim(unnest(string_to_array(v_keyword_text, ',')))
    );
    v_total_keywords := array_length(v_keyword_array, 1);
  ELSE
    -- Single keyword: "keyword"
    v_total_keywords := 1;
    v_keyword_array := ARRAY[v_keyword_text];
  END IF;
  
  IF COALESCE(v_total_keywords, 0) = 0 THEN
    RETURN 0;
  END IF;
  
  v_matched_keywords := 0;
  
  -- Cek setiap keyword terhadap jawaban siswa
  FOREACH v_keyword IN ARRAY v_keyword_array
  LOOP
    -- Trim whitespace dari keyword
    v_keyword := trim(v_keyword);
    
    IF v_keyword != '' AND LOWER(p_student_answer) LIKE '%' || LOWER(v_keyword) || '%' THEN
      v_matched_keywords := v_matched_keywords + 1;
    END IF;
  END LOOP;
  
  v_match_percentage := (v_matched_keywords::NUMERIC / v_total_keywords::NUMERIC) * 100;
  
  RETURN v_match_percentage;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- TEST CASES:
-- =====================================================

-- Test 1: Numeric exact match (plain text)
-- INSERT INTO options (question_id, option_text, is_correct) 
-- VALUES ('question-uuid'::UUID, '9'::TEXT, true);
-- SELECT calculate_keyword_match('9', 'question-uuid'::UUID);  -- Returns: 100
-- SELECT calculate_keyword_match('90', 'question-uuid'::UUID); -- Returns: 0

-- Test 2: Comma-separated format (plain text)
-- INSERT INTO options (question_id, option_text, is_correct) 
-- VALUES ('question-uuid'::UUID, 'Fotosintesis, tanaman, cahaya'::TEXT, true);
-- SELECT calculate_keyword_match('Proses fotosintesis pada tanaman', 'question-uuid'::UUID);
-- Returns: 66.67 (2 dari 3 keyword cocok)

-- Test 3: JSON array format (still supported)
-- INSERT INTO options (question_id, option_text, is_correct) 
-- VALUES ('question-uuid'::UUID, '["Fotosintesis", "tanaman"]'::TEXT, true);

-- Contoh query test:
-- SELECT calculate_keyword_match('Proses fotosintesis pada tanaman menggunakan cahaya', 'question-uuid'::UUID);
