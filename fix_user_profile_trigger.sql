-- =====================================================
-- Fix User Profile Creation Trigger
-- This trigger automatically creates a user profile in the users table
-- when a new user signs up through Supabase Auth
-- =====================================================

-- First, let's create a function to handle user profile creation
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  -- Insert user profile into public.users table
  INSERT INTO public.users (id, email, full_name, role, created_at)
  VALUES (
    NEW.id,
    NEW.email,
    COALESCE(NEW.raw_user_meta_data->>'full_name', 'Unknown User'),
    COALESCE(NEW.raw_user_meta_data->>'role', 'Student'),
    NOW()
  );

  -- Return the user record
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Drop the existing trigger if it exists
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;

-- Create the trigger that fires when a new user is created
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Grant necessary permissions
GRANT USAGE ON SCHEMA public TO anon, authenticated;
GRANT ALL ON public.users TO authenticated;
GRANT SELECT ON public.users TO anon;

-- Also, let's create a function to manually sync existing users
CREATE OR REPLACE FUNCTION public.sync_existing_user(user_id UUID, user_email TEXT, full_name TEXT DEFAULT 'Unknown User', user_role TEXT DEFAULT 'Student')
RETURNS VOID AS $$
BEGIN
  -- Insert or update user profile
  INSERT INTO public.users (id, email, full_name, role, created_at, updated_at)
  VALUES (user_id, user_email, full_name, user_role, NOW(), NOW())
  ON CONFLICT (id)
  DO UPDATE SET
    email = EXCLUDED.email,
    full_name = EXCLUDED.full_name,
    role = EXCLUDED.role,
    updated_at = NOW();
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Grant permission to execute the sync function
GRANT EXECUTE ON FUNCTION public.sync_existing_user TO authenticated;

-- =====================================================
-- For existing users who are already in auth.users but not in public.users
-- You can run this query to sync them:
-- =====================================================

/*
-- Sync existing authentication users to public.users table
INSERT INTO public.users (id, email, full_name, role, created_at)
SELECT
  au.id,
  au.email,
  COALESCE(au.raw_user_meta_data->>'full_name', 'Unknown User'),
  COALESCE(au.raw_user_meta_data->>'role', 'Student'),
  au.created_at
FROM auth.users au
LEFT JOIN public.users pu ON au.id = pu.id
WHERE pu.id IS NULL
AND au.email_confirmed_at IS NOT NULL;
*/