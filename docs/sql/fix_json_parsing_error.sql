-- =====================================================
-- FIX: calculate_keyword_match function
-- Fix invalid JSON parsing error when option_text is plain text
-- =====================================================

-- Drop existing function first
DROP FUNCTION IF EXISTS calculate_keyword_match(UUID, UUID, TEXT);

-- Recreate function with proper JSON validation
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
BEGIN
  IF p_student_answer IS NULL OR p_student_answer = '' THEN
    RETURN 0;
  END IF;

  -- Safe JSONB parsing - use jsonb_valid() to check if valid JSON first
  -- This won't throw an error if the text is not valid JSON
  BEGIN
    SELECT 
      jsonb_valid(option_text),
      option_text::jsonb
    INTO v_is_json_format, v_keywords_json
    FROM options
    WHERE question_id = p_question_id AND is_correct = true
    ORDER BY id ASC
    LIMIT 1;
  EXCEPTION
    WHEN OTHERS THEN
      -- If any error occurs, treat as plain text format
      v_is_json_format := false;
  END;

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
  
  -- Calculate match percentage
  v_match_percentage := (v_matched_keywords::NUMERIC / v_total_keywords::NUMERIC) * 100;
  
  -- Return match percentage (0-100)
  RETURN COALESCE(v_match_percentage, 0)::INTEGER;
END;
$$ LANGUAGE plpgsql;

-- Also fix the same issue in calculate_exam_score
-- Since it also references options.option_text

-- =====================================================
-- TEST: Run this to verify the fix works
-- =====================================================
-- SELECT calculate_keyword_match(
--   'your_question_uuid'::UUID,
--   'your_student_uuid'::UUID, 
--   'your answer text here'
-- );
