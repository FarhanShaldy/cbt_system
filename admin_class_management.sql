-- =====================================================
-- SQL Functions for Admin Class Management Screen
-- =====================================================
-- Execute this script in your Supabase SQL Editor
-- =====================================================

-- Function to get all classes with student count
CREATE OR REPLACE FUNCTION get_all_classes_for_admin()
RETURNS TABLE (
    id UUID,
    name TEXT,
    description TEXT,
    grade_level INTEGER,
    student_count BIGINT,
    created_at TIMESTAMP WITH TIME ZONE,
    updated_at TIMESTAMP WITH TIME ZONE
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        c.id,
        c.name,
        c.description,
        c.grade_level,
        COALESCE(s.student_count, 0) as student_count,
        c.created_at,
        c.updated_at
    FROM classes c
    LEFT JOIN (
        SELECT class_id, COUNT(*)::BIGINT as student_count
        FROM students
        GROUP BY class_id
    ) s ON c.id = s.class_id
    ORDER BY c.grade_level ASC, c.name ASC;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to create new class (for admin)
CREATE OR REPLACE FUNCTION create_class_for_admin(
    p_name TEXT,
    p_grade_level INTEGER,
    p_description TEXT DEFAULT NULL
)
RETURNS UUID AS $$
DECLARE
    v_class_id UUID;
    v_admin_user_id UUID;
BEGIN
    -- Check if caller is admin
    SELECT id INTO v_admin_user_id
    FROM users
    WHERE id = auth.uid() AND role = 'Admin';

    IF v_admin_user_id IS NULL THEN
        RAISE EXCEPTION 'Only admin users can create classes';
    END IF;

    -- Validate inputs
    IF p_name IS NULL OR p_name = '' THEN
        RAISE EXCEPTION 'Class name is required';
    END IF;

    IF p_grade_level IS NULL OR p_grade_level < 1 OR p_grade_level > 13 THEN
        RAISE EXCEPTION 'Grade level must be between 1 and 13';
    END IF;

    -- Check if class name already exists for the same grade level
    IF EXISTS (
        SELECT 1 FROM classes
        WHERE name = p_name AND grade_level = p_grade_level
    ) THEN
        RAISE EXCEPTION 'Class name already exists for this grade level';
    END IF;

    -- Create class
    INSERT INTO classes (name, description, grade_level)
    VALUES (p_name, p_description, p_grade_level)
    RETURNING id INTO v_class_id;

    -- Log the action
    INSERT INTO audit_log (
        user_id,
        action,
        table_name,
        record_id,
        new_values
    ) VALUES (
        v_admin_user_id,
        'Class Created',
        'classes',
        v_class_id,
        json_build_object(
            'name', p_name,
            'description', p_description,
            'grade_level', p_grade_level
        )
    );

    RETURN v_class_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to update class (for admin)
CREATE OR REPLACE FUNCTION update_class_for_admin(
    p_class_id UUID,
    p_name TEXT,
    p_grade_level INTEGER,
    p_description TEXT DEFAULT NULL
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
        RAISE EXCEPTION 'Only admin users can update classes';
    END IF;

    -- Validate inputs
    IF p_name IS NULL OR p_name = '' THEN
        RAISE EXCEPTION 'Class name is required';
    END IF;

    IF p_grade_level IS NULL OR p_grade_level < 1 OR p_grade_level > 13 THEN
        RAISE EXCEPTION 'Grade level must be between 1 and 13';
    END IF;

    -- Get old values for audit
    SELECT json_build_object(
        'name', name,
        'description', description,
        'grade_level', grade_level
    ) INTO v_old_values
    FROM classes
    WHERE id = p_class_id;

    IF v_old_values IS NULL THEN
        RAISE EXCEPTION 'Class not found';
    END IF;

    -- Check if new class name conflicts with existing class (excluding current)
    IF EXISTS (
        SELECT 1 FROM classes
        WHERE name = p_name
        AND grade_level = p_grade_level
        AND id != p_class_id
    ) THEN
        RAISE EXCEPTION 'Class name already exists for this grade level';
    END IF;

    -- Update class
    UPDATE classes
    SET
        name = p_name,
        description = p_description,
        grade_level = p_grade_level,
        updated_at = NOW()
    WHERE id = p_class_id;

    -- Check if update was successful
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Class not found';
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
        'Class Updated',
        'classes',
        p_class_id,
        v_old_values,
        json_build_object(
            'name', p_name,
            'description', p_description,
            'grade_level', p_grade_level
        )
    );

    RETURN TRUE;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to delete class (for admin)
CREATE OR REPLACE FUNCTION delete_class_for_admin(p_class_id UUID)
RETURNS BOOLEAN AS $$
DECLARE
    v_admin_user_id UUID;
    v_class_data JSONB;
    v_student_count BIGINT;
BEGIN
    -- Check if caller is admin
    SELECT id INTO v_admin_user_id
    FROM users
    WHERE id = auth.uid() AND role = 'Admin';

    IF v_admin_user_id IS NULL THEN
        RAISE EXCEPTION 'Only admin users can delete classes';
    END IF;

    -- Get class data for audit
    SELECT json_build_object(
        'name', name,
        'description', description,
        'grade_level', grade_level
    ) INTO v_class_data
    FROM classes
    WHERE id = p_class_id;

    IF v_class_data IS NULL THEN
        RAISE EXCEPTION 'Class not found';
    END IF;

    -- Check if class has students
    SELECT COUNT(*) INTO v_student_count
    FROM students
    WHERE class_id = p_class_id;

    IF v_student_count > 0 THEN
        RAISE EXCEPTION 'Cannot delete class with enrolled students. First reassign or remove all students.';
    END IF;

    -- Delete class (this will cascade to related tables if properly set up)
    DELETE FROM classes WHERE id = p_class_id;

    -- Log the action
    INSERT INTO audit_log (
        user_id,
        action,
        table_name,
        record_id,
        old_values
    ) VALUES (
        v_admin_user_id,
        'Class Deleted',
        'classes',
        p_class_id,
        v_class_data
    );

    RETURN TRUE;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to get class statistics
CREATE OR REPLACE FUNCTION get_class_statistics()
RETURNS TABLE (
    total_classes BIGINT,
    total_students BIGINT,
    average_students_per_class DECIMAL,
    classes_without_students BIGINT,
    classes_by_grade JSONB
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        (SELECT COUNT(*)::BIGINT FROM classes) AS total_classes,
        (SELECT COUNT(*)::BIGINT FROM students) AS total_students,
        (SELECT AVG(student_count)::DECIMAL FROM (
            SELECT COUNT(*)::BIGINT as student_count
            FROM students
            GROUP BY class_id
        ) counts) AS average_students_per_class,
        (SELECT COUNT(*)::BIGINT FROM classes c
         LEFT JOIN students s ON c.id = s.class_id
         WHERE s.id IS NULL) AS classes_without_students,
        (SELECT json_object_agg(grade_level, class_count) FROM (
            SELECT grade_level, COUNT(*)::BIGINT as class_count
            FROM classes
            GROUP BY grade_level
            ORDER BY grade_level
        ) grade_stats) AS classes_by_grade;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to get students in a class
CREATE OR REPLACE FUNCTION get_class_students(p_class_id UUID)
RETURNS TABLE (
    student_id UUID,
    user_id UUID,
    full_name TEXT,
    email TEXT,
    student_number TEXT,
    enrolled_at TIMESTAMP WITH TIME ZONE
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        s.id,
        s.user_id,
        u.full_name,
        u.email,
        s.student_number,
        s.enrolled_at
    FROM students s
    JOIN users u ON s.user_id = u.id
    WHERE s.class_id = p_class_id
    ORDER BY u.full_name ASC;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Grant execute permissions
GRANT EXECUTE ON FUNCTION get_all_classes_for_admin TO authenticated;
GRANT EXECUTE ON FUNCTION get_all_classes_for_admin TO service_role;

GRANT EXECUTE ON FUNCTION create_class_for_admin TO authenticated;
GRANT EXECUTE ON FUNCTION create_class_for_admin TO service_role;

GRANT EXECUTE ON FUNCTION update_class_for_admin TO authenticated;
GRANT EXECUTE ON FUNCTION update_class_for_admin TO service_role;

GRANT EXECUTE ON FUNCTION delete_class_for_admin TO authenticated;
GRANT EXECUTE ON FUNCTION delete_class_for_admin TO service_role;

GRANT EXECUTE ON FUNCTION get_class_statistics TO authenticated;
GRANT EXECUTE ON FUNCTION get_class_statistics TO service_role;

GRANT EXECUTE ON FUNCTION get_class_students TO authenticated;
GRANT EXECUTE ON FUNCTION get_class_students TO service_role;

-- Create sample classes if they don't exist
DO $$
BEGIN
    -- Create sample classes if they don't exist
    INSERT INTO classes (name, description, grade_level)
    SELECT '10A', 'Kelas 10-A - Sains', 10
    WHERE NOT EXISTS (SELECT 1 FROM classes WHERE name = '10A' AND grade_level = 10);

    INSERT INTO classes (name, description, grade_level)
    SELECT '10B', 'Kelas 10-B - Sosial', 10
    WHERE NOT EXISTS (SELECT 1 FROM classes WHERE name = '10B' AND grade_level = 10);

    INSERT INTO classes (name, description, grade_level)
    SELECT '11A', 'Kelas 11-A - Matematika', 11
    WHERE NOT EXISTS (SELECT 1 FROM classes WHERE name = '11A' AND grade_level = 11);

    INSERT INTO classes (name, description, grade_level)
    SELECT '11B', 'Kelas 11-B - Bahasa', 11
    WHERE NOT EXISTS (SELECT 1 FROM classes WHERE name = '11B' AND grade_level = 11);

    INSERT INTO classes (name, description, grade_level)
    SELECT '12A', 'Kelas 12-A - IPA', 12
    WHERE NOT EXISTS (SELECT 1 FROM classes WHERE name = '12A' AND grade_level = 12);

    INSERT INTO classes (name, description, grade_level)
    SELECT '12B', 'Kelas 12-B - IPS', 12
    WHERE NOT EXISTS (SELECT 1 FROM classes WHERE name = '12B' AND grade_level = 12);

    RAISE NOTICE 'Sample classes created successfully';
END $$;

-- Test the functions (uncomment to test)
-- SELECT * FROM get_all_classes_for_admin();
-- SELECT * FROM get_class_statistics();
-- SELECT * FROM get_class_students((SELECT id FROM classes LIMIT 1));

-- Log the setup
INSERT INTO audit_log (action, table_name, new_values) VALUES
('Class Management Setup', 'functions', '{"action": "Created class management functions for admin"}');

SELECT 'Admin Class Management Functions Created Successfully!' as status;