-- =====================================================
-- Debug Script for User Access in Exam Monitor
-- Run this script to check RLS policies and user access
-- =====================================================

-- 1. Check if student exists in users table
-- Replace 'YOUR_STUDENT_ID_HERE' with the actual student_id from debug logs
SELECT
    'User Existence Check' as info_type,
    u.id,
    u.full_name,
    u.email,
    u.role,
    u.created_at
FROM users u
WHERE u.id = 'YOUR_STUDENT_ID_HERE' -- Replace with actual student_id
ORDER BY u.created_at DESC;

-- 2. Check RLS policies on users table
SELECT
    'Users Table RLS Policies' as info_type,
    schemaname,
    tablename,
    policyname,
    permissive,
    roles,
    cmd,
    qual,
    with_check
FROM pg_policies
WHERE tablename = 'users';

-- 3. Check all users with Student role
SELECT
    'All Student Users' as info_type,
    COUNT(*) as total_students,
    STRING_AGG(u.full_name, ', ' ORDER BY u.full_name) as student_names
FROM users u
WHERE u.role = 'Student';

-- 4. Check recent student exam sessions with user info
SELECT
    'Recent Sessions with Users' as info_type,
    ses.id as session_id,
    ses.student_id,
    u.full_name,
    u.email,
    u.role,
    ses.status,
    ses.start_time,
    e.title as exam_title
FROM student_exam_sessions ses
LEFT JOIN users u ON ses.student_id = u.id
LEFT JOIN exams e ON ses.exam_id = e.id
WHERE ses.start_time >= NOW() - INTERVAL '7 days'
ORDER BY ses.start_time DESC
LIMIT 10;

-- 5. Test direct access to users table as teacher
-- This should be run with teacher's auth context in Supabase
SELECT
    'Teacher Access Test' as info_type,
    'Running this with teacher auth context' as test_description;

-- Try to fetch a specific student as teacher would
SELECT
    'Teacher User Access Test' as info_type,
    id,
    full_name,
    email,
    role
FROM users
WHERE role = 'Student'
LIMIT 5;

-- 6. Check if there are any student_exam_sessions without matching users
SELECT
    'Orphaned Sessions' as info_type,
    COUNT(ses.id) as orphaned_count,
    ses.exam_id,
    e.title as exam_title
FROM student_exam_sessions ses
LEFT JOIN users u ON ses.student_id = u.id
LEFT JOIN exams e ON ses.exam_id = e.id
WHERE u.id IS NULL
GROUP BY ses.exam_id, e.title
ORDER BY orphaned_count DESC;

-- =====================================================
-- Instructions:
-- 1. Replace 'YOUR_STUDENT_ID_HERE' with the actual student_id from Flutter debug logs
-- 2. Run this script in Supabase SQL Editor
-- 3. Look for:
--    - Does the student exist in users table?
--    - Are RLS policies blocking access?
--    - Are there orphaned sessions?
-- =====================================================