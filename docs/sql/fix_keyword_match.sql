-- =====================================================
-- FIX: calculate_keyword_match function
-- Fix the bug where keyword matching always returns 0
-- =====================================================

-- Drop existing function first
DROP FUNCTION IF EXISTS calculate_keyword_match(UUID, UUID, TEXT);
DROP FUNCTION IF EXISTS calculate_keyword_match(TEXT, UUID);

-- Create new function with correct logic
-- Parameters: (p_question_id UUID, p_student_id UUID, p_student_answer TEXT)
CREATE OR REPLACE FUNCTION calculate_keyword_match(
  p_question_id UUID,
  p_student_id UUID,
  p_student_answer TEXT
)
RETURNS INTEGER AS $$
DECLARE
  v_total_keywords INTEGER;
  v_matched_keywords INTEGER;
  v_match_percentage NUMERIC;
  v_keyword TEXT;
  v_keywords_json JSONB;
  v_keyword_array TEXT[];
  v_is_json_format BOOLEAN := false;
  v_option_text TEXT;
BEGIN
  -- Handle NULL or empty answer
  IF p_student_answer IS NULL OR p_student_answer = '' THEN
    RETURN 0;
  END IF;

  -- Get option_text from correct answer
  SELECT o.option_text INTO v_option_text
  FROM options o
  WHERE o.question_id = p_question_id AND o.is_correct = true
  ORDER BY o.id ASC
  LIMIT 1;

  -- Check if record found
  IF NOT FOUND OR v_option_text IS NULL THEN
    RETURN 0;
  END IF;

  -- Check if it's JSON format
  BEGIN
    SELECT jsonb_valid(v_option_text) INTO v_is_json_format;
  EXCEPTION WHEN OTHERS THEN
    v_is_json_format := false;
  END;

  -- Process based on format
  IF v_is_json_format THEN
    -- JSON array format: ["keyword1", "keyword2", ...]
    v_keywords_json := v_option_text::jsonb;
    v_keyword_array := ARRAY(SELECT jsonb_array_elements_text(v_keywords_json));
    v_total_keywords := array_length(v_keyword_array, 1);
    
    -- Count matched keywords
    v_matched_keywords := 0;
    FOR v_keyword IN SELECT jsonb_array_elements_text(v_keywords_json)
    LOOP
      IF LOWER(p_student_answer) LIKE '%' || LOWER(v_keyword) || '%' THEN
        v_matched_keywords := v_matched_keywords + 1;
      END IF;
    END LOOP;
  ELSE
    -- Plain text format - treat as one keyword
    v_total_keywords := 1;
    
    IF LOWER(p_student_answer) LIKE '%' || LOWER(v_option_text) || '%' THEN
      v_matched_keywords := 1;
    ELSE
      v_matched_keywords := 0;
    END IF;
  END IF;

  -- If no keywords found, return 0
  IF COALESCE(v_total_keywords, 0) = 0 THEN
    RETURN 0;
  END IF;

  -- Calculate match percentage
  v_match_percentage := (v_matched_keywords::NUMERIC / v_total_keywords::NUMERIC) * 100;

  RETURN COALESCE(v_match_percentage, 0)::INTEGER;
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- TEST: Run these to verify the fix
-- =====================================================
-- Example with JSON format keywords:
-- SELECT calculate_keyword_match(
--   'question_uuid'::UUID,
--   'student_uuid'::UUID,
--   'Jawaban siswa contains keyword1'
-- );

-- Example with plain text:
-- SELECT calculate_keyword_match(
--   'question_uuid'::UUID,
--   'student_uuid'::UUID, 
--   'Jawaban siswa exact match'
-- );
