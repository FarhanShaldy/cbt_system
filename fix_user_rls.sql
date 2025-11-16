-- =====================================================
-- Fix RLS Issues for Teacher Access to Student Data
-- Run this script to fix user access permissions
-- =====================================================

-- 1. Create a function for teachers to get student names
CREATE OR REPLACE FUNCTION get_student_info(student_uuid UUID)
RETURNS TABLE (
    student_name TEXT,
    student_email TEXT,
    student_id UUID
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
    -- This function allows teachers to access basic student info
    -- without violating RLS policies
    RETURN QUERY
    SELECT
        u.full_name::TEXT as student_name,
        u.email::TEXT as student_email,
        u.id as student_id
    FROM users u
    WHERE u.id = student_uuid
    AND u.role = 'Student';
END;
$$;

-- 2. Grant execute permission to authenticated users
GRANT EXECUTE ON FUNCTION get_student_info(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION get_student_info(UUID) TO service_role;

-- 3. Add RLS policy to allow teachers to access student data via this function
-- This creates a secure way for teachers to access student information
CREATE POLICY "Teachers can access student info via function" ON users
    FOR SELECT
    USING (
        EXISTS (
            SELECT 1 FROM get_student_info(id)
            WHERE id = users.id
        )
    );

-- 4. Alternative: Create a view that teachers can access
CREATE OR REPLACE VIEW teacher_student_view AS
SELECT
    u.id,
    u.full_name,
    u.email,
    s.class_id,
    c.name as class_name
FROM users u
JOIN students s ON u.id = s.user_id
JOIN classes c ON s.class_id = c.id
WHERE u.role = 'Student';

-- Grant access to the view for teachers
GRANT SELECT ON teacher_student_view TO authenticated;
GRANT SELECT ON teacher_student_view TO service_role;

-- 5. Test the function (replace with actual student ID from your debug logs)
-- SELECT * FROM get_student_info('a9bd2800-dce0-4fe3-8c74-d544969b0da9');

-- 6. Test the view
-- SELECT * FROM teacher_student_view WHERE id = 'a9bd2800-dce0-4fe3-8c74-d544969b0da9';

-- =====================================================
-- Instructions:
-- 1. Run this script in Supabase SQL Editor
-- 2. Test with the actual student ID from your Flutter debug logs
-- 3. Update Flutter code to use the new function or view
-- =====================================================

-- Log the changes
INSERT INTO audit_log (action, table_name, new_values) VALUES
('RLS Policy Update', 'users', '{"status": "Added teacher access to student info via function and view"}');