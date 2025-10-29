-- =====================================================
-- Fix RLS Policy Recursion for Users Table
-- The current admin policy creates infinite recursion by checking
-- the users table within a policy on the users table
-- =====================================================

-- First, drop all existing policies on the users table
DROP POLICY IF EXISTS "Users can view own profile" ON users;
DROP POLICY IF EXISTS "Users can update own profile" ON users;
DROP POLICY IF EXISTS "Users can insert their own profile" ON users;
DROP POLICY IF EXISTS "Admins can manage all users" ON users;

-- Create new, non-recursive policies

-- Users can view their own profile
CREATE POLICY "Users can view own profile" ON users
  FOR SELECT USING (auth.uid() = id);

-- Users can update their own profile
CREATE POLICY "Users can update own profile" ON users
  FOR UPDATE USING (auth.uid() = id);

-- Users can insert their own profile (for signup)
CREATE POLICY "Users can insert their own profile" ON users
  FOR INSERT WITH CHECK (auth.uid() = id);

-- Admin policy - Use auth.jwt() instead of querying users table to avoid recursion
CREATE POLICY "Admins can manage all users" ON users
  FOR ALL USING (
    auth.jwt() ->> 'role' = 'Admin'
  );

-- Alternative approach if the above doesn't work:
-- Create a separate admin check function
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS BOOLEAN AS $$
BEGIN
  RETURN auth.jwt() ->> 'role' = 'Admin';
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- And use it in the policy:
-- CREATE POLICY "Admins can manage all users" ON users
--   FOR ALL USING (public.is_admin());

-- Verify the policies are working
SELECT
  schemaname,
  tablename,
  policyname,
  permissive,
  roles,
  cmd,
  qual,
  with_check
FROM pg_policies
WHERE tablename = 'users';