-- =====================================================
-- SIMPLE CREATE_DEMO_USER FUNCTION
-- Use only verified fields that exist in auth.users
-- =====================================================

-- Drop and recreate with minimal required fields
DROP FUNCTION IF EXISTS public.create_demo_user(TEXT, TEXT, TEXT, TEXT);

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
    -- Insert into auth.users with only verified fields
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
        json_build_object(
            'sub', gen_random_uuid(),
            'role', user_role,
            'email', user_email,
            'full_name', full_name,
            'email_verified', true,
            'phone_verified', false,
            'provider', 'email'
        ),
        false,
        NOW(),
        NOW()
    )
    RETURNING id INTO user_id;

    -- Update metadata with correct user_id
    UPDATE auth.users
    SET raw_user_meta_data = json_build_object(
        'sub', user_id,
        'role', user_role,
        'email', user_email,
        'full_name', full_name,
        'email_verified', true,
        'phone_verified', false,
        'provider', 'email'
    )
    WHERE id = user_id;

    -- The trigger will handle creating the user profile in public.users
    RETURN user_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Test the function
SELECT 'Simple create_demo_user function created!' AS status;