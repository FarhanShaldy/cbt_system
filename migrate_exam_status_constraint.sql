-- =====================================================
-- MIGRATION: UPDATE EXAMS STATUS CONSTRAINT
-- =====================================================

-- Step 1: Drop existing constraint
ALTER TABLE exams DROP CONSTRAINT IF EXISTS exams_status_check;

-- Step 2: Add new constraint with all 4 status values
ALTER TABLE exams
ADD CONSTRAINT exams_status_check
CHECK (status IN ('Draft', 'Scheduled', 'Active', 'Inactive'));

-- Step 3: Update default value to 'Draft'
ALTER TABLE exams ALTER COLUMN status SET DEFAULT 'Draft';

-- Step 4: Verify the constraint
SELECT
    conname as constraint_name,
    pg_get_constraintdef(oid) as constraint_definition
FROM pg_constraint
WHERE conrelid = 'exams'::regclass
AND conname = 'exams_status_check';

-- Test query to verify constraint works
-- These should work:
INSERT INTO exams (title, subject_id, class_id, exam_type_id, start_time, end_time, created_by, status)
VALUES ('Test Exam',
        (SELECT id FROM subjects LIMIT 1),
        (SELECT id FROM classes LIMIT 1),
        (SELECT id FROM exam_types LIMIT 1),
        NOW(), NOW() + INTERVAL '1 hour',
        (SELECT id FROM users WHERE role = 'Teacher' LIMIT 1),
        'Draft');

INSERT INTO exams (title, subject_id, class_id, exam_type_id, start_time, end_time, created_by, status)
VALUES ('Test Scheduled Exam',
        (SELECT id FROM subjects LIMIT 1),
        (SELECT id FROM classes LIMIT 1),
        (SELECT id FROM exam_types LIMIT 1),
        NOW(), NOW() + INTERVAL '1 hour',
        (SELECT id FROM users WHERE role = 'Teacher' LIMIT 1),
        'Scheduled');

INSERT INTO exams (title, subject_id, class_id, exam_type_id, start_time, end_time, created_by, status)
VALUES ('Test Active Exam',
        (SELECT id FROM subjects LIMIT 1),
        (SELECT id FROM classes LIMIT 1),
        (SELECT id FROM exam_types LIMIT 1),
        NOW(), NOW() + INTERVAL '1 hour',
        (SELECT id FROM users WHERE role = 'Teacher' LIMIT 1),
        'Active');

INSERT INTO exams (title, subject_id, class_id, exam_type_id, start_time, end_time, created_by, status)
VALUES ('Test Inactive Exam',
        (SELECT id FROM subjects LIMIT 1),
        (SELECT id FROM classes LIMIT 1),
        (SELECT id FROM exam_types LIMIT 1),
        NOW(), NOW() + INTERVAL '1 hour',
        (SELECT id FROM users WHERE role = 'Teacher' LIMIT 1),
        'Inactive');

-- This should fail (expected):
-- INSERT INTO exams (title, subject_id, class_id, exam_type_id, start_time, end_time, created_by, status)
-- VALUES ('Test Invalid Exam',
--         (SELECT id FROM subjects LIMIT 1),
--         (SELECT id FROM classes LIMIT 1),
--         (SELECT id FROM exam_types LIMIT 1),
--         NOW(), NOW() + INTERVAL '1 hour',
--         (SELECT id FROM users WHERE role = 'Teacher' LIMIT 1),
--         'InvalidStatus');

-- Clean up test data
DELETE FROM exams WHERE title LIKE 'Test% Exam';

COMMIT;

SELECT 'Exams status constraint migration completed successfully!' AS result;