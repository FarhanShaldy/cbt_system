-- SQL Script to Debug Session Status Issue
-- Run this in Supabase SQL Editor to investigate

-- 1. Check all sessions for the specific student and exam
SELECT
    id,
    student_id,
    exam_id,
    status,
    start_time,
    end_time,
    updated_at,
    remaining_time,
    is_flagged,
    flag_reason
FROM student_exam_sessions
WHERE student_id = 'a9bd2800-dce0-4fe3-8c74-d544969b0da9'
  AND exam_id = 'd773e512-e257-4167-9ee5-c8ece84abb41'
ORDER BY created_at DESC;

-- 2. Check if there are multiple sessions for this exam
SELECT
    COUNT(*) as session_count,
    exam_id,
    status
FROM student_exam_sessions
WHERE student_id = 'a9bd2800-dce0-4fe3-8c74-d544969b0da9'
  AND exam_id = 'd773e512-e257-4167-9ee5-c8ece84abb41'
GROUP BY exam_id, status;

-- 3. Check user authentication and role
SELECT
    id,
    email,
    full_name,
    role,
    created_at
FROM users
WHERE id = 'a9bd2800-dce0-4fe3-8c74-d544969b0da9';

-- 4. Check RLS policies that might be affecting the update
SELECT
    schemaname,
    tablename,
    policyname,
    permissive,
    roles,
    cmd,
    qual,
    with_check
FROM pg_policies
WHERE tablename = 'student_exam_sessions';

-- 5. Manual update test (run this to test if update works directly)
UPDATE student_exam_sessions
SET
    status = 'Completed',
    end_time = NOW(),
    updated_at = NOW()
WHERE student_id = 'a9bd2800-dce0-4fe3-8c74-d544969b0da9'
  AND exam_id = 'd773e512-e257-4167-9ee5-c8ece84abb41'
RETURNING *;