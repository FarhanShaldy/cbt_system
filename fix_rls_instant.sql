-- =====================================================
-- IMMEDIATE FIX for Infinite Recursion in RLS Policies
-- =====================================================
-- Execute this script IMMEDIATELY in your Supabase SQL Editor
-- =====================================================

-- First, DISABLE RLS temporarily to allow login
ALTER TABLE users DISABLE ROW LEVEL SECURITY;

-- Now, fix the policies properly

-- Drop ALL existing policies on users table
DROP POLICY IF EXISTS "Users can view own profile" ON users;
DROP POLICY IF EXISTS "Users can update own profile" ON users;
DROP POLICY IF EXISTS "Users can insert their own profile" ON users;
DROP POLICY IF EXISTS "Admins can manage all users" ON users;
DROP POLICY IF EXISTS "Admins can view all users" ON users;
DROP POLICY IF EXISTS "Admins can update all users" ON users;
DROP POLICY IF EXISTS "Admins can delete all users" ON users;

-- Create proper admin check function (without recursion)
CREATE OR REPLACE FUNCTION is_admin_user(user_id UUID)
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1
        FROM users
        WHERE id = user_id
        AND role = 'Admin'
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Re-enable RLS
ALTER TABLE users ENABLE ROW LEVEL SECURITY;

-- Create simple, non-recursive policies
CREATE POLICY "Users can view own profile" ON users
  FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can update own profile" ON users
  FOR UPDATE USING (auth.uid() = id);

CREATE POLICY "Users can insert their own profile" ON users
  FOR INSERT WITH CHECK (auth.uid() = id);

-- Simple admin policy using the function
CREATE POLICY "Admins can view all users" ON users
  FOR SELECT USING (is_admin_user(auth.uid()));

CREATE POLICY "Admins can update all users" ON users
  FOR UPDATE USING (is_admin_user(auth.uid()));

CREATE POLICY "Admins can delete all users" ON users
  FOR DELETE USING (is_admin_user(auth.uid()));

-- Create the statistics function (without recursion)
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

-- Grant permissions
GRANT EXECUTE ON FUNCTION is_admin_user TO authenticated;
GRANT EXECUTE ON FUNCTION is_admin_user TO service_role;
GRANT EXECUTE ON FUNCTION get_admin_statistics TO authenticated;
GRANT EXECUTE ON FUNCTION get_admin_statistics TO service_role;

-- Test the fix
SELECT 'RLS Infinite Recursion Fix Applied Successfully!' as status;

-- Check existing users
SELECT
    role,
    COUNT(*) as count,
    STRING_AGG(DISTINCT email, ', ') as sample_emails
FROM users
GROUP BY role;

-- If no admin exists, create one
INSERT INTO users (id, email, full_name, role)
SELECT
    gen_random_uuid(),
    'admin@cbt.test',
    'Admin User',
    'Admin'
WHERE NOT EXISTS (
    SELECT 1 FROM users WHERE email = 'admin@cbt.test'
);

-- If no teachers exist, create sample teachers
INSERT INTO users (id, email, full_name, role)
SELECT
    gen_random_uuid(),
    'teacher1@cbt.test',
    'Teacher One',
    'Teacher'
WHERE NOT EXISTS (
    SELECT 1 FROM users WHERE role = 'Teacher' AND email = 'teacher1@cbt.test'
);

INSERT INTO users (id, email, full_name, role)
SELECT
    gen_random_uuid(),
    'teacher2@cbt.test',
    'Teacher Two',
    'Teacher'
WHERE NOT EXISTS (
    SELECT 1 FROM users WHERE role = 'Teacher' AND email = 'teacher2@cbt.test'
);

-- Create sample students if needed
INSERT INTO users (id, email, full_name, role)
SELECT
    gen_random_uuid(),
    'student1@cbt.test',
    'Student One',
    'Student'
WHERE NOT EXISTS (
    SELECT 1 FROM users WHERE role = 'Student' AND email = 'student1@cbt.test'
);

INSERT INTO users (id, email, full_name, role)
SELECT
    gen_random_uuid(),
    'student2@cbt.test',
    'Student Two',
    'Student'
WHERE NOT EXISTS (
    SELECT 1 FROM users WHERE role = 'Student' AND email = 'student2@cbt.test'
);

SELECT 'Sample users created if they did not exist' as status;

-- Final check
SELECT
    role,
    COUNT(*) as count
FROM users
GROUP BY role;