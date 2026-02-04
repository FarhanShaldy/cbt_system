-- Migration: Create Subject Progress Summary RPC Function
-- Date: 2026-02-04
-- Feature: Average Score Badge on Student Course Screen
-- Description: Returns progress summary for all subjects including average scores

CREATE OR REPLACE FUNCTION get_subject_progress_summary(p_student_id UUID)
RETURNS TABLE (
  subject_id UUID,
  subject_name TEXT,
  subject_icon TEXT,
  exams_available BIGINT,
  exams_taken BIGINT,
  average_score NUMERIC,
  missed_exams BIGINT,
  status TEXT
) AS $$
BEGIN
  RETURN QUERY
  SELECT
    sub.id AS subject_id,
    sub.name AS subject_name,
    sub.icon AS subject_icon,
    COUNT(DISTINCT e.id) AS exams_available,
    COUNT(DISTINCT sr.exam_id) AS exams_taken,
    ROUND(AVG(COALESCE(sr.percentage, 0))::numeric, 2) AS average_score,
    COUNT(DISTINCT CASE
      WHEN e.end_time < NOW()
        AND e.status IN ('Active', 'Inactive')
        AND sr.exam_id IS NULL
      THEN e.id
    END) AS missed_exams,
    CASE
      WHEN COUNT(DISTINCT sr.exam_id) > 0 THEN 'has_score'
      WHEN COUNT(DISTINCT CASE
        WHEN e.end_time < NOW() AND sr.exam_id IS NULL
        THEN e.id
      END) > 0 THEN 'all_missed'
      ELSE 'not_started'
    END AS status
  FROM subjects sub
  LEFT JOIN exams e ON e.subject_id = sub.id
  LEFT JOIN student_results sr ON sr.exam_id = e.id AND sr.student_id = p_student_id
  WHERE EXISTS (
    SELECT 1 FROM exams e2 WHERE e2.subject_id = sub.id
  )
  GROUP BY sub.id, sub.name, sub.icon;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Grant execute permission to authenticated users
GRANT EXECUTE ON FUNCTION get_subject_progress_summary(UUID) TO authenticated;
