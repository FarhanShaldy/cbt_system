-- =====================================================
-- SQL Functions for Admin User Management Screen
-- =====================================================
-- Execute this script in your Supabase SQL Editor
-- =====================================================

-- Function to get all users for admin (bypassing RLS)
CREATE OR REPLACE FUNCTION get_all_users_for_admin()
RETURNS TABLE (
    id UUID,
    email TEXT,
    full_name TEXT,
    role TEXT,
    phone TEXT,
    created_at TIMESTAMP WITH TIME ZONE,
    updated_at TIMESTAMP WITH TIME ZONE
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        u.id,
        u.email,
        u.full_name,
        u.role,
        u.phone,
        u.created_at,
        u.updated_at
    FROM users u
    ORDER BY u.created_at DESC;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to create new user (for admin)
CREATE OR REPLACE FUNCTION create_user_for_admin(
    p_email TEXT,
    p_full_name TEXT,
    p_role TEXT,
    p_phone TEXT DEFAULT NULL
)
RETURNS UUID AS $$
DECLARE
    v_user_id UUID;
    v_admin_user_id UUID;
BEGIN
    -- Check if caller is admin
    SELECT id INTO v_admin_user_id
    FROM users
    WHERE id = auth.uid() AND role = 'Admin';

    IF v_admin_user_id IS NULL THEN
        RAISE EXCEPTION 'Only admin users can create users';
    END IF;

    -- Check if email already exists
    IF EXISTS (SELECT 1 FROM users WHERE email = p_email) THEN
        RAISE EXCEPTION 'Email already exists';
    END IF;

    -- Create user
    INSERT INTO users (email, full_name, role, phone)
    VALUES (p_email, p_full_name, p_role, p_phone)
    RETURNING id INTO v_user_id;

    -- Log the action
    INSERT INTO audit_log (
        user_id,
        action,
        table_name,
        record_id,
        new_values
    ) VALUES (
        v_admin_user_id,
        'User Created',
        'users',
        v_user_id,
        json_build_object(
            'email', p_email,
            'full_name', p_full_name,
            'role', p_role,
            'phone', p_phone
        )
    );

    RETURN v_user_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to update user (for admin)
CREATE OR REPLACE FUNCTION update_user_for_admin(
    p_user_id UUID,
    p_full_name TEXT,
    p_role TEXT,
    p_phone TEXT DEFAULT NULL
)
RETURNS BOOLEAN AS $$
DECLARE
    v_admin_user_id UUID;
    v_old_values JSONB;
BEGIN
    -- Check if caller is admin
    SELECT id INTO v_admin_user_id
    FROM users
    WHERE id = auth.uid() AND role = 'Admin';

    IF v_admin_user_id IS NULL THEN
        RAISE EXCEPTION 'Only admin users can update users';
    END IF;

    -- Get old values for audit
    SELECT json_build_object(
        'full_name', full_name,
        'role', role,
        'phone', phone
    ) INTO v_old_values
    FROM users
    WHERE id = p_user_id;

    -- Update user
    UPDATE users
    SET
        full_name = p_full_name,
        role = p_role,
        phone = p_phone,
        updated_at = NOW()
    WHERE id = p_user_id;

    -- Check if update was successful
    IF NOT FOUND THEN
        RAISE EXCEPTION 'User not found';
    END IF;

    -- Log the action
    INSERT INTO audit_log (
        user_id,
        action,
        table_name,
        record_id,
        old_values,
        new_values
    ) VALUES (
        v_admin_user_id,
        'User Updated',
        'users',
        p_user_id,
        v_old_values,
        json_build_object(
            'full_name', p_full_name,
            'role', p_role,
            'phone', p_phone
        )
    );

    RETURN TRUE;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to delete user (for admin)
CREATE OR REPLACE FUNCTION delete_user_for_admin(p_user_id UUID)
RETURNS BOOLEAN AS $$
DECLARE
    v_admin_user_id UUID;
    v_user_data JSONB;
BEGIN
    -- Check if caller is admin
    SELECT id INTO v_admin_user_id
    FROM users
    WHERE id = auth.uid() AND role = 'Admin';

    IF v_admin_user_id IS NULL THEN
        RAISE EXCEPTION 'Only admin users can delete users';
    END IF;

    -- Prevent self-deletion
    IF p_user_id = v_admin_user_id THEN
        RAISE EXCEPTION 'Cannot delete your own account';
    END IF;

    -- Get user data for audit
    SELECT json_build_object(
        'email', email,
        'full_name', full_name,
        'role', role,
        'phone', phone
    ) INTO v_user_data
    FROM users
    WHERE id = p_user_id;

    IF v_user_data IS NULL THEN
        RAISE EXCEPTION 'User not found';
    END IF;

    -- Delete user (this will cascade to related tables)
    DELETE FROM users WHERE id = p_user_id;

    -- Log the action
    INSERT INTO audit_log (
        user_id,
        action,
        table_name,
        record_id,
        old_values
    ) VALUES (
        v_admin_user_id,
        'User Deleted',
        'users',
        p_user_id,
        v_user_data
    );

    RETURN TRUE;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to get user by ID for admin (bypassing RLS)
CREATE OR REPLACE FUNCTION get_user_detail_for_admin(
    p_user_id UUID
)
RETURNS TABLE (
    id UUID,
    email TEXT,
    full_name TEXT,
    role TEXT,
    phone TEXT,
    created_at TIMESTAMP WITH TIME ZONE,
    updated_at TIMESTAMP WITH TIME ZONE
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        u.id,
        u.email,
        u.full_name,
        u.role,
        u.phone,
        u.created_at,
        u.updated_at
    FROM users u
    WHERE u.id = p_user_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Drop existing function first to change return type
DROP FUNCTION IF EXISTS get_teacher_courses_for_admin(UUID);

-- Function to get teacher courses for admin (bypassing RLS)
CREATE OR REPLACE FUNCTION get_teacher_courses_for_admin(
    p_teacher_id UUID
)
RETURNS TABLE (
    id UUID,
    teacher_id UUID,
    class_id UUID,
    subject_id UUID,
    assigned_at TIMESTAMP WITH TIME ZONE,
    class_name TEXT,
    class_description TEXT,
    grade_level TEXT
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        tc.id,
        tc.teacher_id,
        tc.class_id,
        tc.subject_id,
        tc.assigned_at,
        c.name as class_name,
        c.description as class_description,
        c.grade_level
    FROM teacher_courses tc
    LEFT JOIN classes c ON tc.class_id = c.id
    WHERE tc.teacher_id = p_teacher_id
    ORDER BY c.name;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to delete all teacher courses for admin (bypassing RLS)
CREATE OR REPLACE FUNCTION delete_teacher_courses_for_admin(
    p_teacher_id UUID
)
RETURNS BOOLEAN AS $$
BEGIN
    -- Delete all courses for this teacher
    DELETE FROM teacher_courses
    WHERE teacher_id = p_teacher_id;

    RETURN TRUE;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to get user statistics
CREATE OR REPLACE FUNCTION get_user_statistics()
RETURNS TABLE (
    total_users BIGINT,
    admin_count BIGINT,
    teacher_count BIGINT,
    student_count BIGINT,
    active_today BIGINT
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        (SELECT COUNT(*)::BIGINT FROM users) AS total_users,
        (SELECT COUNT(*)::BIGINT FROM users WHERE role = 'Admin') AS admin_count,
        (SELECT COUNT(*)::BIGINT FROM users WHERE role = 'Teacher') AS teacher_count,
        (SELECT COUNT(*)::BIGINT FROM users WHERE role = 'Student') AS student_count,
        (SELECT COUNT(*)::BIGINT FROM users
         WHERE DATE(created_at) = CURRENT_DATE) AS active_today;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Grant execute permissions
GRANT EXECUTE ON FUNCTION get_all_users_for_admin TO authenticated;
GRANT EXECUTE ON FUNCTION get_all_users_for_admin TO service_role;

GRANT EXECUTE ON FUNCTION get_user_detail_for_admin TO authenticated;
GRANT EXECUTE ON FUNCTION get_user_detail_for_admin TO service_role;

GRANT EXECUTE ON FUNCTION get_teacher_courses_for_admin TO authenticated;
GRANT EXECUTE ON FUNCTION get_teacher_courses_for_admin TO service_role;

GRANT EXECUTE ON FUNCTION delete_teacher_courses_for_admin TO authenticated;
GRANT EXECUTE ON FUNCTION delete_teacher_courses_for_admin TO service_role;

GRANT EXECUTE ON FUNCTION create_user_for_admin TO authenticated;
GRANT EXECUTE ON FUNCTION create_user_for_admin TO service_role;

GRANT EXECUTE ON FUNCTION update_user_for_admin TO authenticated;
GRANT EXECUTE ON FUNCTION update_user_for_admin TO service_role;

GRANT EXECUTE ON FUNCTION delete_user_for_admin TO authenticated;
GRANT EXECUTE ON FUNCTION delete_user_for_admin TO service_role;

GRANT EXECUTE ON FUNCTION get_user_statistics TO authenticated;
GRANT EXECUTE ON FUNCTION get_user_statistics TO service_role;

-- Create sample users if they don't exist (for testing)
DO $$
BEGIN
    -- Create admin user if not exists
    INSERT INTO users (id, email, full_name, role, phone)
    SELECT
        gen_random_uuid(),
        'admin@cbt.test',
        'Admin User',
        'Admin',
        '+6281234567890'
    WHERE NOT EXISTS (
        SELECT 1 FROM users WHERE email = 'admin@cbt.test'
    );

    -- Create teacher users if not exist
    INSERT INTO users (id, email, full_name, role, phone)
    SELECT
        gen_random_uuid(),
        'teacher1@cbt.test',
        'Teacher One',
        'Teacher',
        '+6281234567891'
    WHERE NOT EXISTS (
        SELECT 1 FROM users WHERE email = 'teacher1@cbt.test'
    );

    INSERT INTO users (id, email, full_name, role, phone)
    SELECT
        gen_random_uuid(),
        'teacher2@cbt.test',
        'Teacher Two',
        'Teacher',
        '+6281234567892'
    WHERE NOT EXISTS (
        SELECT 1 FROM users WHERE email = 'teacher2@cbt.test'
    );

    -- Create student users if not exist
    INSERT INTO users (id, email, full_name, role, phone)
    SELECT
        gen_random_uuid(),
        'student1@cbt.test',
        'Student One',
        'Student',
        '+6281234567893'
    WHERE NOT EXISTS (
        SELECT 1 FROM users WHERE email = 'student1@cbt.test'
    );

    INSERT INTO users (id, email, full_name, role, phone)
    SELECT
        gen_random_uuid(),
        'student2@cbt.test',
        'Student Two',
        'Student',
        '+6281234567894'
    WHERE NOT EXISTS (
        SELECT 1 FROM users WHERE email = 'student2@cbt.test'
    );

    RAISE NOTICE 'Sample users created successfully';
END $$;

-- Test the functions (uncomment to test)
-- SELECT * FROM get_all_users_for_admin();
-- SELECT * FROM get_user_statistics();

-- Log the setup
INSERT INTO audit_log (action, table_name, new_values) VALUES
('User Management Setup', 'functions', '{"action": "Created user management functions for admin"}');

SELECT 'Admin User Management Functions Created Successfully!' as status;