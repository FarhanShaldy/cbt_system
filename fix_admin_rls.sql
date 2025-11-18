-- =====================================================
-- Fix RLS Issues for Admin Dashboard Statistics
-- =====================================================
-- Execute this script in your Supabase SQL Editor
-- =====================================================

-- Function to get admin statistics bypassing RLS
CREATE OR REPLACE FUNCTION get_admin_statistics()
RETURNS TABLE (
    total_students BIGINT,
    total_teachers BIGINT,
    total_classes BIGINT,
    total_exams BIGINT
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        (SELECT COUNT(*)::BIGINT FROM students) AS total_students,
        (SELECT COUNT(*)::BIGINT FROM users WHERE role = 'Teacher') AS total_teachers,
        (SELECT COUNT(*)::BIGINT FROM classes) AS total_classes,
        (SELECT COUNT(*)::BIGINT FROM exams) AS total_exams;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to count users by role bypassing RLS
CREATE OR REPLACE FUNCTION count_users_by_role(role_param TEXT)
RETURNS BIGINT AS $$
BEGIN
    RETURN (
        SELECT COUNT(*)::BIGINT
        FROM users
        WHERE role = role_param
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Grant execute permissions to authenticated users
GRANT EXECUTE ON FUNCTION get_admin_statistics TO authenticated;
GRANT EXECUTE ON FUNCTION count_users_by_role TO authenticated;

-- Grant execute permissions to service role
GRANT EXECUTE ON FUNCTION get_admin_statistics TO service_role;
GRANT EXECUTE ON FUNCTION count_users_by_role TO service_role;

-- =====================================================
-- Update RLS Policies for Better Admin Access
-- =====================================================

-- Drop existing admin policies if they exist
DROP POLICY IF EXISTS "Admins can manage all users" ON users;

-- Create new, better admin policy for users table
CREATE POLICY "Admins can view all users" ON users
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM users
      WHERE auth.uid() = id
      AND role = 'Admin'
    )
  );

CREATE POLICY "Admins can update all users" ON users
  FOR UPDATE USING (
    EXISTS (
      SELECT 1 FROM users
      WHERE auth.uid() = id
      AND role = 'Admin'
    )
  );

CREATE POLICY "Admins can delete all users" ON users
  FOR DELETE USING (
    EXISTS (
      SELECT 1 FROM users
      WHERE auth.uid() = id
      AND role = 'Admin'
    )
  );

-- =====================================================
-- Create Function to Check if Current User is Admin
-- =====================================================

CREATE OR REPLACE FUNCTION is_current_user_admin()
RETURNS BOOLEAN AS $$
BEGIN
    RETURN (
        SELECT role = 'Admin'
        FROM users
        WHERE id = auth.uid()
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Grant execute permission
GRANT EXECUTE ON FUNCTION is_current_user_admin TO authenticated;
GRANT EXECUTE ON FUNCTION is_current_user_admin TO service_role;

-- =====================================================
-- Test the functions
-- =====================================================

-- Test function (commented out, uncomment for testing)
-- SELECT get_admin_statistics();
-- SELECT count_users_by_role('Teacher');
-- SELECT is_current_user_admin();

-- Log the fix
INSERT INTO audit_log (action, table_name, new_values) VALUES
('RLS Fix', 'users', '{"action": "Fixed RLS policies for admin statistics access"}');

SELECT 'Admin RLS Fix Completed Successfully!' AS status;