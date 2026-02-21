-- =====================================================
-- FIX: Use EXACT function from essay_feature_migration.sql
-- This version is known to work
-- =====================================================

-- Drop and recreate with exact same code as essay_feature_migration.sql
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
-- Now update calculate_exam_score to use correct parameter order
-- The function should call: calculate_keyword_match(sa.answer_text, q.id)
-- =====================================================
