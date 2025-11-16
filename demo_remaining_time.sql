-- =====================================================
-- Demo Script for testing remaining_time functionality
-- Run this to populate test data with remaining_time
-- =====================================================

-- 1. Update existing sessions with sample remaining_time values
UPDATE student_exam_sessions
SET remaining_time = 1800 -- 30 minutes remaining
WHERE status = 'In Progress'
AND remaining_time = 0;

-- 2. Test query to see sessions with remaining_time
SELECT
    ses.id,
    ses.student_id,
    ses.status,
    ses.remaining_time,
    ses.start_time,
    u.full_name as student_name,
    e.title as exam_title,
    -- Calculate formatted duration like Flutter does
    CASE
        WHEN ses.remaining_time > 3600 THEN
            CONCAT(ses.remaining_time / 3600, 'j ', (ses.remaining_time % 3600) / 60, 'm ', ses.remaining_time % 60, 'd')
        WHEN ses.remaining_time > 60 THEN
            CONCAT((ses.remaining_time % 3600) / 60, 'm ', ses.remaining_time % 60, 'd')
        ELSE
            CONCAT(ses.remaining_time % 60, 'd')
    END as formatted_duration
FROM student_exam_sessions ses
JOIN users u ON ses.student_id = u.id
JOIN exams e ON ses.exam_id = e.id
WHERE ses.status = 'In Progress'
ORDER BY ses.start_time DESC;

-- 3. Create a test session with specific remaining_time if none exists
INSERT INTO student_exam_sessions (
    student_id,
    exam_id,
    status,
    remaining_time,
    start_time
) SELECT
    u.id,
    e.id,
    'In Progress',
    1500, -- 25 minutes remaining
    NOW() - INTERVAL '5 minutes'
FROM users u
CROSS JOIN exams e
WHERE u.role = 'Student'
AND e.id = 'be972a94-e838-424d-b29a-2b22aee053db' -- Your exam ID
AND NOT EXISTS (
    SELECT 1 FROM student_exam_sessions ses2
    WHERE ses2.student_id = u.id
    AND ses2.exam_id = e.id
    AND ses2.status = 'In Progress'
)
LIMIT 1;

-- 4. Show results after insert
SELECT
    'After insert' as info_type,
    ses.id,
    ses.student_id,
    ses.status,
    ses.remaining_time,
    u.full_name as student_name,
    e.title as exam_title
FROM student_exam_sessions ses
JOIN users u ON ses.student_id = u.id
JOIN exams e ON ses.exam_id = e.id
WHERE ses.exam_id = 'be972a94-e838-424d-b29a-2b22aee053db'
ORDER BY ses.start_time DESC;

-- =====================================================
-- Instructions:
-- 1. Run add_remaining_time_column.sql first
-- 2. Then run this script to add sample data
-- 3. Test the Flutter app to see remaining_time values
-- =====================================================