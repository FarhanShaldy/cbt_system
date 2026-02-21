-- =====================================================
-- FIX: Numeric Answer Exact Match (v2)
-- Fix: If keyword is JSON array with single number like ["9"], use exact match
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
  v_is_single_numeric BOOLEAN := false;
  v_single_keyword TEXT;
BEGIN
  -- Handle NULL or empty answer
  IF p_student_answer IS NULL OR p_student_answer = '' THEN
    RETURN 0;
  END IF;

  -- Get keyword from options
  SELECT 
    CASE WHEN option_text::jsonb IS NOT NULL THEN true ELSE false END,
    option_text::jsonb
  INTO v_is_json_format, v_keywords_json
  FROM options
  WHERE question_id = p_question_id AND is_correct = true
  ORDER BY id ASC
  LIMIT 1;

  -- Check if it's JSON array with single numeric value like ["9"]
  IF v_is_json_format AND v_keywords_json IS NOT NULL THEN
    -- Get array length
    SELECT array_length(ARRAY(SELECT jsonb_array_elements_text(v_keywords_json)), 1)
    INTO v_total_keywords;
    
    -- If only 1 keyword and it's numeric
    IF v_total_keywords = 1 THEN
      v_single_keyword := (SELECT jsonb_array_elements_text(v_keywords_json));
      -- Check if single keyword is numeric (only digits)
      IF v_single_keyword ~ '^[0-9]+(\.[0-9]+)?$' THEN
        v_is_single_numeric := true;
        
        -- Exact match for numeric
        IF TRIM(p_student_answer) = TRIM(v_single_keyword) THEN
          RETURN 100;
        ELSE
          RETURN 0;
        END IF;
      END IF;
    END IF;
  END IF;

  -- If not single numeric, use original LIKE logic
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
  
  -- Check keywords with LIKE (contains)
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
-- TEST:
-- SELECT calculate_keyword_match('9', 'question_id');   -- Should: 100 (exact)
-- SELECT calculate_keyword_match('90', 'question_id');  -- Should: 0 (not exact)
