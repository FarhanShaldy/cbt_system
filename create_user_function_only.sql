-- =====================================================
-- CREATE USER FUNCTION ONLY
-- Copy from create_demo_accounts.sql line 128-171
-- =====================================================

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

-- Test the function
SELECT 'create_demo_user function created successfully!' AS status;