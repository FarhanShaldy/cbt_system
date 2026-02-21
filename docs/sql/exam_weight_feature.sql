-- =====================================================
-- FEATURE: Exam Weight (Pembobotan Ujian)
-- Description: Add mc_weight to exams table and modify scoring
-- Created: 2026-02-20
-- =====================================================

-- Step 1: Add mc_weight column to exams table
ALTER TABLE exams 
ADD COLUMN IF NOT EXISTS mc_weight INTEGER DEFAULT 50;

-- Step 2: Update existing exams to have default weight
-- If exam has only MC questions -> mc_weight = 100
-- If exam has only Essay questions -> mc_weight = 0
-- If exam has both -> mc_weight = 50 (default)
UPDATE exams e
SET mc_weight = 100
WHERE EXISTS (
  SELECT 1 FROM questions q 
  WHERE q.exam_id = e.id 
  AND q.question_type = 'MultipleChoice'
)
AND NOT EXISTS (
  SELECT 1 FROM questions q 
  WHERE q.exam_id = e.id 
  AND q.question_type = 'Essay'
);

UPDATE exams e
SET mc_weight = 0
WHERE NOT EXISTS (
  SELECT 1 FROM questions q 
  WHERE q.exam_id = e.id 
  AND q.question_type = 'MultipleChoice'
)
AND EXISTS (
  SELECT 1 FROM questions q 
  WHERE q.exam_id = e.id 
  AND q.question_type = 'Essay'
);

-- Step 3: Modify calculate_exam_score function to use weights
-- Drop existing function first
DROP FUNCTION IF EXISTS calculate_exam_score(UUID, UUID);

-- Simple approach using COUNT queries (like original function)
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
  v_exam_type_passing_score INTEGER;
  v_mc_weight INTEGER;
  v_essay_weight INTEGER;
  
  -- For weighted scoring
  v_total_mc INTEGER := 0;
  v_total_essay INTEGER := 0;
  v_correct_mc INTEGER := 0;
  v_correct_essay INTEGER := 0;
  v_mc_percentage NUMERIC := 0;
  v_essay_percentage NUMERIC := 0;
BEGIN
  -- Get exam details
  SELECT COALESCE(e.mc_weight, 50), et.passing_score
  INTO v_mc_weight, v_exam_type_passing_score
  FROM exams e
  JOIN exam_types et ON e.exam_type_id = et.id
  WHERE e.id = p_exam_id;
  
  v_essay_weight := 100 - v_mc_weight;
  
  -- Get total questions by type
  SELECT 
    COUNT(CASE WHEN q.question_type = 'MultipleChoice' THEN 1 END),
    COUNT(CASE WHEN q.question_type = 'Essay' THEN 1 END)
  INTO v_total_mc, v_total_essay
  FROM questions q
  WHERE q.exam_id = p_exam_id;
  
  v_total_questions := v_total_mc + v_total_essay;
  
  -- Get correct MC answers
  SELECT COUNT(*)
  INTO v_correct_mc
  FROM student_answers sa
  JOIN questions q ON sa.question_id = q.id
  JOIN options o ON sa.selected_option_id = o.id
  WHERE sa.student_id = p_student_id
    AND sa.exam_id = p_exam_id
    AND q.question_type = 'MultipleChoice'
    AND o.is_correct = true;
    
  -- Get wrong MC answers  
  SELECT COUNT(*)
  INTO v_wrong_answers
  FROM student_answers sa
  JOIN questions q ON sa.question_id = q.id
  JOIN options o ON sa.selected_option_id = o.id
  WHERE sa.student_id = p_student_id
    AND sa.exam_id = p_exam_id
    AND q.question_type = 'MultipleChoice'
    AND o.is_correct = false;

  -- Get correct Essay answers (using keyword match >= 50%)
  SELECT COUNT(*)
  INTO v_correct_essay
  FROM student_answers sa
  JOIN questions q ON sa.question_id = q.id
  WHERE sa.student_id = p_student_id
    AND sa.exam_id = p_exam_id
    AND q.question_type = 'Essay'
    AND calculate_keyword_match(q.id, p_student_id, sa.answer_text) >= 50;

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
      WHEN v_percentage >= 90 THEN 'A'
      WHEN v_percentage >= 80 THEN 'B'
      WHEN v_percentage >= 75 THEN 'C'
      WHEN v_percentage >= 10 THEN 'D'
      ELSE 'E'
    END AS grade;
END;
$$ LANGUAGE plpgsql;

-- Step 4: Create index for faster queries
CREATE INDEX IF NOT EXISTS idx_exams_mc_weight ON exams(mc_weight);

-- =====================================================
-- TEST: Run this to verify the function works
-- =====================================================
-- SELECT calculate_exam_score('student_uuid', 'exam_uuid');
