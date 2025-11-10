-- Function to calculate exam score (Updated Version with time_taken_minutes)
CREATE OR REPLACE FUNCTION calculate_exam_score(
  p_student_id UUID,
  p_exam_id UUID
) RETURNS TABLE (
  score INTEGER,
  total_questions INTEGER,
  correct_answers INTEGER,
  wrong_answers INTEGER,
  unanswered_questions INTEGER,
  percentage DECIMAL(5,2),
  passed BOOLEAN,
  grade TEXT,
  time_taken_minutes DECIMAL(10,2)
) AS $$
DECLARE
  v_total_questions INTEGER;
  v_correct_answers INTEGER;
  v_wrong_answers INTEGER;
  v_unanswered_questions INTEGER;
  v_percentage DECIMAL(5,2);
  v_passed BOOLEAN;
  v_exam_type_passing_score INTEGER;
  v_time_taken_minutes DECIMAL(10,2);
BEGIN
  -- Get exam details and passing score
  SELECT
    COUNT(q.id),
    et.passing_score,
    et.duration_minutes
  INTO v_total_questions, v_exam_type_passing_score, v_time_taken_minutes
  FROM exams e
  JOIN exam_types et ON e.exam_type_id = et.id
  LEFT JOIN questions q ON e.id = q.exam_id
  WHERE e.id = p_exam_id
  GROUP BY et.passing_score, et.duration_minutes;

  -- Get correct answers
  SELECT COUNT(*)
  INTO v_correct_answers
  FROM student_answers sa
  JOIN options o ON sa.selected_option_id = o.id
  WHERE sa.student_id = p_student_id
    AND sa.exam_id = p_exam_id
    AND o.is_correct = true;

  -- Calculate wrong answers
  SELECT COUNT(*)
  INTO v_wrong_answers
  FROM student_answers sa
  JOIN options o ON sa.selected_option_id = o.id
  WHERE sa.student_id = p_student_id
    AND sa.exam_id = p_exam_id
    AND o.is_correct = false;

  -- Calculate unanswered questions
  v_unanswered_questions := v_total_questions - (v_correct_answers + v_wrong_answers);

  -- Calculate percentage
  IF v_total_questions > 0 THEN
    v_percentage := (v_correct_answers::DECIMAL / v_total_questions::DECIMAL) * 100;
  ELSE
    v_percentage := 0;
  END IF;

  -- Calculate time taken from remaining_time
  SELECT (et.duration_minutes * 60.0 - COALESCE(ses.remaining_time, et.duration_minutes * 60.0)) / 60.0
  INTO v_time_taken_minutes
  FROM exam_types et
  JOIN exams e ON e.exam_type_id = et.id
  LEFT JOIN student_exam_sessions ses ON ses.exam_id = e.id AND ses.student_id = p_student_id
  WHERE e.id = p_exam_id;

  -- Determine if passed
  v_passed := v_percentage >= v_exam_type_passing_score;

  -- Return results
  RETURN QUERY SELECT
    v_correct_answers AS score,
    v_total_questions,
    v_correct_answers,
    v_wrong_answers,
    v_unanswered_questions,
    v_percentage,
    v_passed,
    CASE
      WHEN v_percentage >= 90 THEN 'A'
      WHEN v_percentage >= 80 THEN 'B'
      WHEN v_percentage >= 70 THEN 'C'
      WHEN v_percentage >= 60 THEN 'D'
      ELSE 'F'
    END AS grade,
    v_time_taken_minutes AS time_taken_minutes;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to automatically store exam results with time_taken_minutes
CREATE OR REPLACE FUNCTION auto_store_exam_results(
  p_student_id UUID,
  p_exam_id UUID
) RETURNS VOID AS $$
DECLARE
  v_session_id UUID;
  result RECORD;
BEGIN
  -- Get session ID
  SELECT id INTO v_session_id
  FROM student_exam_sessions
  WHERE student_id = p_student_id AND exam_id = p_exam_id
  ORDER BY created_at DESC
  LIMIT 1;

  -- Calculate exam results
  SELECT * INTO result
  FROM calculate_exam_score(p_student_id, p_exam_id)
  LIMIT 1;

  -- Insert or update student results
  INSERT INTO student_results (
    student_id,
    exam_id,
    score,
    total_questions,
    correct_answers,
    wrong_answers,
    unanswered_questions,
    percentage,
    time_taken_minutes,
    completion_time,
    grade,
    passed,
    session_id
  ) VALUES (
    p_student_id,
    p_exam_id,
    result.score,
    result.total_questions,
    result.correct_answers,
    result.wrong_answers,
    result.unanswered_questions,
    result.percentage,
    result.time_taken_minutes,
    NOW(),
    result.grade,
    result.passed,
    v_session_id
  )
  ON CONFLICT (student_id, exam_id)
  DO UPDATE SET
    score = EXCLUDED.score,
    total_questions = EXCLUDED.total_questions,
    correct_answers = EXCLUDED.correct_answers,
    wrong_answers = EXCLUDED.wrong_answers,
    unanswered_questions = EXCLUDED.unanswered_questions,
    percentage = EXCLUDED.percentage,
    time_taken_minutes = EXCLUDED.time_taken_minutes,
    completion_time = EXCLUDED.completion_time,
    grade = EXCLUDED.grade,
    passed = EXCLUDED.passed,
    session_id = EXCLUDED.session_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;