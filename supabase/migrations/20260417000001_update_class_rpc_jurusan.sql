-- Migration: Update class RPC functions to support jurusan_id
-- Created: 2026-04-17

CREATE OR REPLACE FUNCTION public.create_class_for_admin(
  p_name TEXT,
  p_grade_level INTEGER,
  p_description TEXT DEFAULT NULL,
  p_jurusan_id UUID DEFAULT NULL
) RETURNS UUID
LANGUAGE plpgsql SECURITY DEFINER AS $function$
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
    INSERT INTO classes (name, description, grade_level, jurusan_id)
    VALUES (p_name, p_description, p_grade_level, p_jurusan_id)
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
            'grade_level', p_grade_level,
            'jurusan_id', p_jurusan_id
        )
    );

    RETURN v_class_id;
END;
$function$;

CREATE OR REPLACE FUNCTION public.update_class_for_admin(
  p_class_id UUID,
  p_name TEXT,
  p_grade_level INTEGER,
  p_description TEXT DEFAULT NULL,
  p_jurusan_id UUID DEFAULT NULL
) RETURNS BOOLEAN
LANGUAGE plpgsql SECURITY DEFINER AS $function$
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
        'grade_level', grade_level,
        'jurusan_id', jurusan_id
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
        jurusan_id = p_jurusan_id,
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
            'grade_level', p_grade_level,
            'jurusan_id', p_jurusan_id
        )
    );

    RETURN TRUE;
END;
$function$;
