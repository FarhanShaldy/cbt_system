-- =====================================================
-- FIX: Essay Scoring in calculate_exam_score
-- Fix "control reached end of function without RETURN" error
-- Also fix essay keyword matching
-- =====================================================

-- Drop existing function - use correct signature
DROP FUNCTION IF EXISTS calculate_keyword_match(TEXT, UUID);
DROP FUNCTION IF EXISTS calculate_keyword_match(UUID, UUID, TEXT);

-- Create function with correct 2-param signature (like original)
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
$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- FIX: calculate_exam_score function with better error handling
-- =====================================================

DROP FUNCTION IF EXISTS calculate_exam_score(UUID, UUID);

CREATE OR REPLACE FUNCTION calculate_exam_score(
  p_student_id UUID,
  p_exam_id UUID
)
RETURNS TABLE (
  score NUMERIC,
  total_questions INTEGER,
  correct_answers INTEGER,
  wrong_answers INTEGER,
  unanswered_questions INTEGER,
  percentage NUMERIC,
  passed BOOLEAN,
  grade TEXT
) AS $$
DECLARE
  v_total_questions INTEGER := 0;
  v_correct_answers INTEGER := 0;
  v_wrong_answers INTEGER := 0;
  v_unanswered_questions INTEGER := 0;
  v_percentage NUMERIC := 0;
  v_passed BOOLEAN := false;
  v_exam_type_passing_score INTEGER := 50;
  v_mc_weight INTEGER := 50;
  v_essay_weight INTEGER := 50;
  
  -- For weighted scoring
  v_total_mc INTEGER := 0;
  v_total_essay INTEGER := 0;
  v_correct_mc INTEGER := 0;
  v_correct_essay INTEGER := 0;
  v_mc_percentage NUMERIC := 0;
  v_essay_percentage NUMERIC := 0;
BEGIN
  BEGIN
    -- Get exam details with error handling
    SELECT 
      COALESCE(e.mc_weight, 50), 
      COALESCE(et.passing_score, 50)
    INTO v_mc_weight, v_exam_type_passing_score
    FROM exams e
    LEFT JOIN exam_types et ON e.exam_type_id = et.id
    WHERE e.id = p_exam_id;

    -- If exam not found, return 0
    IF NOT FOUND THEN
      RETURN QUERY SELECT
        0::NUMERIC, 0, 0, 0, 0, 0::NUMERIC, false, 'E';
      RETURN;
    END IF;
  EXCEPTION WHEN OTHERS THEN
    -- If error, return 0
    RETURN QUERY SELECT
      0::NUMERIC, 0, 0, 0, 0, 0::NUMERIC, false, 'E';
    RETURN;
  END;
   
  v_essay_weight := 100 - v_mc_weight;
  
  BEGIN
    -- Get total questions by type
    SELECT 
      COUNT(CASE WHEN q.question_type = 'MultipleChoice' THEN 1 END),
      COUNT(CASE WHEN q.question_type = 'Essay' THEN 1 END)
    INTO v_total_mc, v_total_essay
    FROM questions q
    WHERE q.exam_id = p_exam_id;
  EXCEPTION WHEN OTHERS THEN
    v_total_mc := 0;
    v_total_essay := 0;
  END;
   
  v_total_questions := v_total_mc + v_total_essay;
  
  -- If no questions, return 0
  IF v_total_questions = 0 THEN
    RETURN QUERY SELECT
      0::NUMERIC, 0, 0, 0, 0, 0::NUMERIC, false, 'E';
    RETURN;
  END IF;
  
  BEGIN
    -- Get correct MC answers
    SELECT COALESCE(COUNT(*), 0)
    INTO v_correct_mc
    FROM student_answers sa
    JOIN questions q ON sa.question_id = q.id
    JOIN options o ON sa.selected_option_id = o.id
    WHERE sa.student_id = p_student_id
      AND sa.exam_id = p_exam_id
      AND q.question_type = 'MultipleChoice'
      AND o.is_correct = true;
  EXCEPTION WHEN OTHERS THEN
    v_correct_mc := 0;
  END;
     
  BEGIN
    -- Get wrong MC answers  
    SELECT COALESCE(COUNT(*), 0)
    INTO v_wrong_answers
    FROM student_answers sa
    JOIN questions q ON sa.question_id = q.id
    JOIN options o ON sa.selected_option_id = o.id
    WHERE sa.student_id = p_student_id
      AND sa.exam_id = p_exam_id
      AND q.question_type = 'MultipleChoice'
      AND o.is_correct = false;
  EXCEPTION WHEN OTHERS THEN
    v_wrong_answers := 0;
  END;

  BEGIN
    -- Get correct Essay answers (using keyword match >= 50%)
    -- Only if there are essay questions
    IF v_total_essay > 0 THEN
      SELECT COALESCE(COUNT(*), 0)
      INTO v_correct_essay
      FROM student_answers sa
      JOIN questions q ON sa.question_id = q.id
      WHERE sa.student_id = p_student_id
        AND sa.exam_id = p_exam_id
        AND q.question_type = 'Essay'
        AND sa.answer_text IS NOT NULL 
        AND sa.answer_text != ''
        AND calculate_keyword_match(sa.answer_text, q.id) >= 50;
    ELSE
      v_correct_essay := 0;
    END IF;
  EXCEPTION WHEN OTHERS THEN
    v_correct_essay := 0;
    RAISE NOTICE 'Essay scoring error: %', SQLERRM;
  END;

  -- Calculate weighted percentage
  -- MC weighted score
  IF v_total_mc > 0 THEN
    v_mc_percentage := (v_correct_mc::NUMERIC / v_total_mc) * v_mc_weight;
  ELSE
    v_mc_percentage := 0;
  END IF;
  
  -- Essay weighted score  
  IF v_total_essay > 0 THEN
    v_essay_percentage := (v_correct_essay::NUMERIC / v_total_essay) * v_essay_weight;
  ELSE
    v_essay_percentage := 0;
  END IF;
  
  -- Total percentage = sum of weighted scores
  v_percentage := v_mc_percentage + v_essay_percentage;
  
  -- Total correct and wrong for reporting
  v_correct_answers := v_correct_mc + v_correct_essay;
  
  -- Calculate unanswered (total - answered)
  v_unanswered_questions := v_total_questions - (v_correct_answers + v_wrong_answers);
  
  -- If negative (all answered), set to 0
  IF v_unanswered_questions < 0 THEN
    v_unanswered_questions := 0;
  END IF;
  
  -- Determine if passed
  v_passed := v_percentage >= v_exam_type_passing_score;
  
  -- Return results
  RETURN QUERY SELECT
    v_correct_answers::NUMERIC AS score,
    v_total_questions,
    v_correct_answers,
    v_wrong_answers,
    v_unanswered_questions,
    v_percentage,
    v_passed,
    CASE
      WHEN v_percentage >= 81 THEN 'A'
      WHEN v_percentage >= 75 THEN 'B'
      WHEN v_percentage >= 50 THEN 'C'
      WHEN v_percentage >= 10 THEN 'D'
      ELSE 'E'
    END AS grade;
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- TEST: Run these to verify
-- =====================================================
-- SELECT * FROM calculate_exam_score('student_uuid', 'exam_uuid');
