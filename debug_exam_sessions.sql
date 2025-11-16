-- =====================================================
-- Debug Script for Exam Monitor Screen
-- Use this script to check exam sessions data
-- =====================================================

-- 1. Check if the exam exists
SELECT
    'Exam Info' as info_type,
    e.id,
    e.title,
    e.start_time,
    e.end_time,
    e.status,
    s.name as subject_name,
    c.name as class_name
FROM exams e
LEFT JOIN subjects s ON e.subject_id = s.id
LEFT JOIN classes c ON e.class_id = c.id
WHERE e.id = 'YOUR_EXAM_ID_HERE' -- Replace with actual exam ID
ORDER BY e.created_at DESC;

-- 2. Check all sessions for this exam
SELECT
    'All Sessions' as info_type,
    ses.id as session_id,
    ses.student_id,
    ses.start_time,
    ses.end_time,
    ses.status,
    ses.session_number,
    u.full_name,
    u.email,
    u.role
FROM student_exam_sessions ses
LEFT JOIN users u ON ses.student_id = u.id
WHERE ses.exam_id = 'YOUR_EXAM_ID_HERE' -- Replace with actual exam ID
ORDER BY ses.start_time DESC;

-- 3. Count sessions by status for this exam
SELECT
    'Session Count by Status' as info_type,
    status,
    COUNT(*) as count,
    COUNT(*) * 100.0 / SUM(COUNT(*)) OVER() as percentage
FROM student_exam_sessions
WHERE exam_id = 'YOUR_EXAM_ID_HERE' -- Replace with actual exam ID
GROUP BY status
ORDER BY count DESC;

-- 4. Check for any orphaned sessions (sessions without valid users)
SELECT
    'Orphaned Sessions' as info_type,
    ses.id as session_id,
    ses.student_id,
    ses.status,
    ses.start_time
FROM student_exam_sessions ses
LEFT JOIN users u ON ses.student_id = u.id
WHERE ses.exam_id = 'YOUR_EXAM_ID_HERE' -- Replace with actual exam ID
AND u.id IS NULL
ORDER BY ses.start_time DESC;

-- 5. Check recent sessions across all exams (to see if there are any sessions at all)
SELECT
    'Recent All Sessions' as info_type,
    ses.exam_id,
    e.title as exam_title,
    ses.id as session_id,
    ses.student_id,
    u.full_name,
    ses.status,
    ses.start_time
FROM student_exam_sessions ses
LEFT JOIN exams e ON ses.exam_id = e.id
LEFT JOIN users u ON ses.student_id = u.id
ORDER BY ses.start_time DESC
LIMIT 10;

-- 6. Check all exams and their session counts
SELECT
    'Exam Session Summary' as info_type,
    e.id as exam_id,
    e.title,
    e.start_time,
    e.end_time,
    COUNT(ses.id) as total_sessions,
    COUNT(CASE WHEN ses.status = 'In Progress' THEN 1 END) as active_sessions,
    COUNT(CASE WHEN ses.status = 'Completed' THEN 1 END) as completed_sessions,
    COUNT(CASE WHEN ses.status = 'Terminated' THEN 1 END) as terminated_sessions
FROM exams e
LEFT JOIN student_exam_sessions ses ON e.id = ses.exam_id
GROUP BY e.id, e.title, e.start_time, e.end_time
ORDER BY e.start_time DESC;

-- 7. Check users table for students
SELECT
    'Student Users' as info_type,
    COUNT(*) as total_students,
    COUNT(CASE WHEN role = 'Student' THEN 1 END) as student_count,
    COUNT(CASE WHEN role = 'Teacher' THEN 1 END) as teacher_count,
    COUNT(CASE WHEN role = 'Admin' THEN 1 END) as admin_count
FROM users;

-- 8. Check if there are any students enrolled in classes
SELECT
    'Student Enrollments' as info_type,
    c.name as class_name,
    COUNT(st.id) as enrolled_students
FROM classes c
LEFT JOIN students st ON c.id = st.class_id
GROUP BY c.id, c.name
ORDER BY enrolled_students DESC;

-- =====================================================
-- Instructions:
-- 1. Replace 'YOUR_EXAM_ID_HERE' with the actual exam ID you're testing
-- 2. Run this script in Supabase SQL Editor
-- 3. Check the console output for each query
-- 4. Look for:
--    - Does the exam exist?
--    - Are there any sessions for this exam?
--    - Are the session values 'In Progress' or 'in_progress'?
--    - Are user names showing up correctly?
-- =====================================================

-- Example usage for a specific exam:
-- Copy the exam ID from your Flutter app logs or from the exams table
-- Then replace 'YOUR_EXAM_ID_HERE' with that ID and run the script