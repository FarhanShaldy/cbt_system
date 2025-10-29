-- =====================================================
-- Sync Existing Users Script
-- Run this script to sync users who are already in auth.users
-- but not in the public.users table
-- =====================================================

-- First, let's see which users are missing from public.users
SELECT
    au.id,
    au.email,
    au.raw_user_meta_data->>'full_name' as full_name,
    au.raw_user_meta_data->>'role' as role,
    au.created_at,
    au.email_confirmed_at
FROM auth.users au
LEFT JOIN public.users pu ON au.id = pu.id
WHERE pu.id IS NULL
AND au.email_confirmed_at IS NOT NULL;

-- Now sync the missing users
INSERT INTO public.users (id, email, full_name, role, created_at, updated_at)
SELECT
    au.id,
    au.email,
    COALESCE(au.raw_user_meta_data->>'full_name', 'Unknown User'),
    COALESCE(au.raw_user_meta_data->>'role', 'Student'),
    au.created_at,
    NOW()
FROM auth.users au
LEFT JOIN public.users pu ON au.id = pu.id
WHERE pu.id IS NULL
AND au.email_confirmed_at IS NOT NULL;

-- Verify the sync was successful
SELECT
    pu.id,
    pu.email,
    pu.full_name,
    pu.role,
    pu.created_at
FROM public.users pu
WHERE pu.id IN (
    SELECT au.id
    FROM auth.users au
    LEFT JOIN public.users pu ON au.id = pu.id
    WHERE pu.id IS NULL
    AND au.email_confirmed_at IS NOT NULL
);

-- Show final count
SELECT
    (SELECT COUNT(*) FROM auth.users WHERE email_confirmed_at IS NOT NULL) as total_auth_users,
    (SELECT COUNT(*) FROM public.users) as total_public_users,
    (SELECT COUNT(*) FROM public.users WHERE role = 'Student') as student_count,
    (SELECT COUNT(*) FROM public.users WHERE role = 'Teacher') as teacher_count,
    (SELECT COUNT(*) FROM public.users WHERE role = 'Admin') as admin_count;