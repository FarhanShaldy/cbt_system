-- =====================================================
-- Create Demo Accounts - Simple Approach
-- This script helps create demo accounts manually
-- =====================================================

-- First, check if demo accounts already exist in auth.users
SELECT 'Checking existing demo accounts...' as status;
SELECT
    id,
    email,
    created_at,
    raw_user_meta_data->>'full_name' as full_name,
    raw_user_meta_data->>'role' as role
FROM auth.users
WHERE email IN ('siswa1@gmail.com', 'guru1@gmail.com');

-- If demo accounts don't exist in auth.users, you need to:
-- 1. Use the Flutter app to register these accounts with email/password:
--    - siswa1@gmail.com / test123 (role: Student)
--    - guru1@gmail.com / test123 (role: Teacher)
-- 2. OR use Supabase Auth dashboard to create them

-- After creating the auth accounts, run this script to sync them to public.users:

-- Sync demo student account
SELECT public.sync_existing_user(
    COALESCE(
        (SELECT id FROM auth.users WHERE email = 'siswa1@gmail.com' LIMIT 1),
        gen_random_uuid() -- placeholder if not found
    ),
    'siswa1@gmail.com',
    'Demo Siswa',
    'Student'
);

-- Sync demo teacher account
SELECT public.sync_existing_user(
    COALESCE(
        (SELECT id FROM auth.users WHERE email = 'guru1@gmail.com' LIMIT 1),
        gen_random_uuid() -- placeholder if not found
    ),
    'guru1@gmail.com',
    'Demo Guru',
    'Teacher'
);

-- Verify demo accounts in public.users
SELECT
    'Demo accounts in public.users:' as info;
SELECT
    id,
    email,
    full_name,
    role,
    created_at
FROM public.users
WHERE email IN ('siswa1@gmail.com', 'guru1@gmail.com');

-- Also create some sample data for testing if needed
-- Let's add a class and subject for the demo teacher to use

-- Create sample class if not exists
INSERT INTO public.classes (id, name, description, grade_level, created_at, updated_at)
VALUES (
    gen_random_uuid(),
    'Demo Kelas 10A',
    'Kelas demo untuk testing',
    10,
    NOW(),
    NOW()
) ON CONFLICT (name) DO NOTHING;

-- Create sample subject if not exists
INSERT INTO public.subjects (id, name, description, created_at, updated_at)
VALUES (
    gen_random_uuid(),
    'Matematika',
    'Mata pelajaran Matematika demo',
    NOW(),
    NOW()
) ON CONFLICT (name) DO NOTHING;

-- Link demo teacher to the class and subject
INSERT INTO public.teacher_courses (teacher_id, class_id, subject_id, created_at, updated_at)
SELECT
    u.id,
    c.id,
    s.id,
    NOW(),
    NOW()
FROM public.users u
CROSS JOIN public.classes c
CROSS JOIN public.subjects s
WHERE u.email = 'guru1@gmail.com'
AND c.name = 'Demo Kelas 10A'
AND s.name = 'Matematika'
ON CONFLICT (teacher_id, class_id, subject_id) DO NOTHING;

-- Link demo student to the class
INSERT INTO public.students (user_id, class_id, student_number, created_at, updated_at)
SELECT
    u.id,
    c.id,
    'DEMO001',
    NOW(),
    NOW()
FROM public.users u
CROSS JOIN public.classes c
WHERE u.email = 'siswa1@gmail.com'
AND c.name = 'Demo Kelas 10A'
ON CONFLICT (user_id) DO NOTHING;

-- Final verification
SELECT
    'Demo setup completed!' as status,
    'Student can login and access class Demo Kelas 10A' as student_info,
    'Teacher can manage class Demo Kelas 10A for Matematika' as teacher_info;

-- Show final data
SELECT
    'Final demo account verification:' as info;
SELECT
    u.email,
    u.full_name,
    u.role,
    CASE
        WHEN s.class_id IS NOT NULL THEN c.name || ' (Student)'
        WHEN tc.teacher_id IS NOT NULL THEN 'Teacher of: ' || c.name || ' - ' || s.name
        ELSE 'No class assigned'
    END as assignment
FROM public.users u
LEFT JOIN public.students s ON u.id = s.user_id
LEFT JOIN public.teacher_courses tc ON u.id = tc.teacher_id
LEFT JOIN public classes c ON (c.id = s.class_id OR c.id = tc.class_id)
LEFT JOIN public subjects sub ON sub.id = tc.subject_id
WHERE u.email IN ('siswa1@gmail.com', 'guru1@gmail.com');