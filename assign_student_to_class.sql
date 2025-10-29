-- SQL Script to Assign Students to Classes
-- Run this in your Supabase SQL Editor to fix the "Student not assigned to any class" issue
-- This script is designed to work with the existing supabase_setup.sql schema

-- =====================================================
-- 1. DIAGNOSTIC QUERIES - Check Current State
-- =====================================================

-- First, let's see what students exist without class assignments
SELECT
    u.id as user_id,
    u.email,
    u.full_name,
    u.role,
    s.id as student_id,
    s.class_id,
    c.name as class_name
FROM users u
LEFT JOIN students s ON u.id = s.user_id
LEFT JOIN classes c ON s.class_id = c.id
WHERE u.role = 'Student'
ORDER BY u.created_at;

-- Check your specific user and class
SELECT
    u.id as user_id,
    u.email,
    u.full_name,
    u.role,
    s.id as student_id,
    s.class_id,
    c.name as class_name,
    c.description as class_description
FROM users u
LEFT JOIN students s ON u.id = s.user_id
LEFT JOIN classes c ON s.class_id = c.id
WHERE u.id = 'a9bd2800-dce0-4fe3-8c74-d544969b0da9' OR c.id = '0947b7b9-033a-456f-834a-7df388192c14';

-- Verify the class exists
SELECT * FROM classes WHERE id = '0947b7b9-033a-456f-834a-7df388192c14';

-- =====================================================
-- 2. ASSIGNMENT OPERATIONS - Fix the Assignment
-- =====================================================

-- First, delete any existing student records for this user to avoid conflicts
DELETE FROM students WHERE user_id = 'a9bd2800-dce0-4fe3-8c74-d544969b0da9';

-- Now create the student record with the correct class assignment
INSERT INTO students (user_id, class_id, student_number, enrolled_at)
VALUES (
    'a9bd2800-dce0-4fe3-8c74-d544969b0da9',
    '0947b7b9-033a-456f-834a-7df388192c14',
    'STD' || EXTRACT(YEAR FROM NOW()) || LPAD(EXTRACT(DOY FROM NOW())::text, 3, '0'),
    NOW()
);

-- =====================================================
-- 3. VERIFICATION - Confirm the Assignment
-- =====================================================

-- Verify the specific assignment worked
SELECT
    u.id as user_id,
    u.email,
    u.full_name,
    u.role,
    s.id as student_id,
    s.student_number,
    s.class_id,
    c.name as class_name,
    c.description as class_description,
    c.grade_level,
    s.enrolled_at
FROM users u
JOIN students s ON u.id = s.user_id
JOIN classes c ON s.class_id = c.id
WHERE u.id = 'a9bd2800-dce0-4fe3-8c74-d544969b0da9';

-- Check all students and their class assignments
SELECT
    u.email,
    u.full_name,
    c.name as class_name,
    s.student_number,
    s.enrolled_at
FROM users u
JOIN students s ON u.id = s.user_id
JOIN classes c ON s.class_id = c.id
WHERE u.role = 'Student'
ORDER BY c.name, u.full_name;

-- =====================================================
-- 4. SAMPLE DATA CREATION (if needed for testing)
-- =====================================================

-- Create sample exams for the class (optional)
-- First, let's see if we have subjects
SELECT * FROM subjects LIMIT 5;

-- If no subjects exist, create some sample ones
INSERT INTO subjects (name, description, created_at, updated_at) VALUES
('Matematika', 'Matematika SMA', NOW(), NOW()),
('Fisika', 'Fisika SMA', NOW(), NOW()),
('Kimia', 'Kimia SMA', NOW(), NOW()),
('Bahasa Indonesia', 'Bahasa Indonesia SMA', NOW(), NOW()),
('Bahasa Inggris', 'Bahasa Inggris SMA', NOW(), NOW())
ON CONFLICT (name) DO NOTHING;

-- Create a sample exam for the assigned class
INSERT INTO exams (
    title,
    description,
    subject_id,
    class_id,
    exam_type_id,
    start_time,
    end_time,
    created_by,
    status,
    created_at,
    updated_at
) VALUES (
    'Ujian Matematika Kelas 10A',
    'Ujian tengah semester Matematika',
    (SELECT id FROM subjects WHERE name = 'Matematika' LIMIT 1),
    '0947b7b9-033a-456f-834a-7df388192c14',
    (SELECT id FROM exam_types WHERE name = 'Mid Term' LIMIT 1),
    NOW() + INTERVAL '1 hour',
    NOW() + INTERVAL '3 hours',
    'a9bd2800-dce0-4fe3-8c74-d544969b0da9',
    'Active',
    NOW(),
    NOW()
) ON CONFLICT DO NOTHING;

-- =====================================================
-- 5. TROUBLESHOOTING - Common Issues
-- =====================================================

-- If you still get errors, run these diagnostic queries:

-- Check if the user exists and is a student
SELECT id, email, full_name, role, created_at
FROM users
WHERE id = 'a9bd2800-dce0-4fe3-8c74-d544969b0da9';

-- Check if the class exists
SELECT id, name, description, grade_level, created_at
FROM classes
WHERE id = '0947b7b9-033a-456f-834a-7df388192c14';

-- Check for any existing student record
SELECT * FROM students WHERE user_id = 'a9bd2800-dce0-4fe3-8c74-d544969b0da9';

-- Check RLS policies that might affect the query
SELECT schemaname, tablename, policyname, permissive, roles, cmd, qual
FROM pg_policies
WHERE tablename IN ('users', 'students', 'classes')
ORDER BY tablename, policyname;

-- =====================================================
-- 6. FINAL VERIFICATION
-- =====================================================

-- Test the query that the Flutter app uses
SELECT
    s.id as student_record_id,
    s.user_id,
    s.class_id,
    u.email,
    u.full_name,
    c.name as class_name
FROM students s
JOIN users u ON s.user_id = u.id
JOIN classes c ON s.class_id = c.id
WHERE u.id = 'a9bd2800-dce0-4fe3-8c74-d544969b0da9';

SELECT 'Assignment script completed! The student should now be able to access exams.' as status;

-- Sample data for testing (uncomment and modify as needed)
/*
-- Create sample classes
INSERT INTO classes (name, description, created_at, updated_at) VALUES
('Kelas 10A', 'Kelas 10 IPA', NOW(), NOW()),
('Kelas 10B', 'Kelas 10 IPS', NOW(), NOW()),
('Kelas 11A', 'Kelas 11 IPA', NOW(), NOW()),
('Kelas 11B', 'Kelas 11 IPS', NOW(), NOW())
ON CONFLICT (name) DO NOTHING;

-- Create sample subjects
INSERT INTO subjects (name, description, created_at, updated_at) VALUES
('Matematika', 'Matematika SMA', NOW(), NOW()),
('Fisika', 'Fisika SMA', NOW(), NOW()),
('Kimia', 'Kimia SMA', NOW(), NOW()),
('Biologi', 'Biologi SMA', NOW(), NOW()),
('Bahasa Indonesia', 'Bahasa Indonesia SMA', NOW(), NOW()),
('Bahasa Inggris', 'Bahasa Inggris SMA', NOW(), NOW())
ON CONFLICT (name) DO NOTHING;

-- Create sample exam types
INSERT INTO exam_types (name, duration_minutes, description, created_at, updated_at) VALUES
('Ulangan Harian', 60, 'Ulangan Harian', NOW(), NOW()),
('Ujian Tengah Semester', 90, 'Ujian Tengah Semester', NOW(), NOW()),
('Ujian Akhir Semester', 120, 'Ujian Akhir Semester', NOW(), NOW()),
('Ujian Nasional', 150, 'Ujian Nasional', NOW(), NOW())
ON CONFLICT (name) DO NOTHING;
*/