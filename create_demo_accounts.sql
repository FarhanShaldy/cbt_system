-- =====================================================
-- Create Demo Accounts
-- This script creates demo student and teacher accounts
-- =====================================================

-- First, let's create the demo users in auth.users by signing up through the app
-- OR we can create them directly using SQL

-- Create demo student account
-- Email: siswa1@gmail.com, Password: test123
INSERT INTO auth.users (
    instance_id,
    id,
    aud,
    role,
    email,
    encrypted_password,
    email_confirmed_at,
    invited_at,
    confirmation_token,
    recovery_token,
    email_change_token_new,
    email_change,
    last_sign_in_at,
    raw_app_meta_data,
    raw_user_meta_data,
    is_super_admin,
    created_at,
    updated_at,
    phone,
    phone_confirmed_at,
    phone_change,
    phone_change_token,
    email_change_token_current,
    email_change_confirm_status,
    banned_until,
    reauthentication_token,
    reauthentication_sent_at
) VALUES (
    '00000000-0000-0000-0000-000000000000',
    gen_random_uuid(),
    'authenticated',
    'authenticated',
    'siswa1@gmail.com',
    crypt('test123', gen_salt('bf')),
    NOW(),
    NULL,
    NULL,
    NULL,
    NULL,
    NULL,
    NOW(),
    '{"provider":"email","providers":["email"]}',
    '{"full_name":"Demo Siswa","role":"Student"}',
    false,
    NOW(),
    NOW(),
    NULL,
    NULL,
    NULL,
    NULL,
    NULL,
    0,
    NULL,
    NULL
) ON CONFLICT (email) DO NOTHING;

-- Create demo teacher account
-- Email: guru1@gmail.com, Password: test123
INSERT INTO auth.users (
    instance_id,
    id,
    aud,
    role,
    email,
    encrypted_password,
    email_confirmed_at,
    invited_at,
    confirmation_token,
    recovery_token,
    email_change_token_new,
    email_change,
    last_sign_in_at,
    raw_app_meta_data,
    raw_user_meta_data,
    is_super_admin,
    created_at,
    updated_at,
    phone,
    phone_confirmed_at,
    phone_change,
    phone_change_token,
    email_change_token_current,
    email_change_confirm_status,
    banned_until,
    reauthentication_token,
    reauthentication_sent_at
) VALUES (
    '00000000-0000-0000-0000-000000000000',
    gen_random_uuid(),
    'authenticated',
    'authenticated',
    'guru1@gmail.com',
    crypt('test123', gen_salt('bf')),
    NOW(),
    NULL,
    NULL,
    NULL,
    NULL,
    NULL,
    NOW(),
    '{"provider":"email","providers":["email"]}',
    '{"full_name":"Demo Guru","role":"Teacher"}',
    false,
    NOW(),
    NOW(),
    NULL,
    NULL,
    NULL,
    NULL,
    NULL,
    0,
    NULL,
    NULL
) ON CONFLICT (email) DO NOTHING;

-- Alternative approach: Create a function to insert demo users
CREATE OR REPLACE FUNCTION public.create_demo_user(
    user_email TEXT,
    user_password TEXT,
    full_name TEXT,
    user_role TEXT
)
RETURNS UUID AS $$
DECLARE
    user_id UUID;
BEGIN
    -- Insert into auth.users (this requires service role key)
    INSERT INTO auth.users (
        instance_id,
        id,
        aud,
        role,
        email,
        encrypted_password,
        email_confirmed_at,
        raw_app_meta_data,
        raw_user_meta_data,
        is_super_admin,
        created_at,
        updated_at
    ) VALUES (
        '00000000-0000-0000-0000-000000000000',
        gen_random_uuid(),
        'authenticated',
        'authenticated',
        user_email,
        crypt(user_password, gen_salt('bf')),
        NOW(),
        '{"provider":"email","providers":["email"]}',
        json_build_object('full_name', full_name, 'role', user_role),
        false,
        NOW(),
        NOW()
    )
    RETURNING id INTO user_id;

    -- The trigger will handle creating the user profile in public.users
    RETURN user_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- For testing purposes, let's create demo accounts the easy way:
-- Use the sync_existing_user function we created earlier

-- Create demo student (if auth user exists)
SELECT public.sync_existing_user(
    (SELECT id FROM auth.users WHERE email = 'siswa1@gmail.com' LIMIT 1),
    'siswa1@gmail.com',
    'Demo Siswa',
    'Student'
);

-- Create demo teacher (if auth user exists)
SELECT public.sync_existing_user(
    (SELECT id FROM auth.users WHERE email = 'guru1@gmail.com' LIMIT 1),
    'guru1@gmail.com',
    'Demo Guru',
    'Teacher'
);

-- Verify demo accounts exist
SELECT
    u.email,
    u.full_name,
    u.role,
    u.created_at
FROM public.users u
WHERE u.email IN ('siswa1@gmail.com', 'guru1@gmail.com');

-- Show instruction for manual creation
SELECT 'Demo accounts created successfully!' as status,
       'Siswa: siswa1@gmail.com / test123' as student_account,
       'Guru: guru1@gmail.com / test123' as teacher_account;