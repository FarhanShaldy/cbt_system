-- =====================================================
-- Add remaining_time column to student_exam_sessions table
-- For tracking remaining time in active exam sessions
-- =====================================================

-- 1. Add the remaining_time column to store remaining seconds
ALTER TABLE student_exam_sessions
ADD COLUMN IF NOT EXISTS remaining_time INTEGER DEFAULT 0;

-- 2. Add index for better performance on queries using remaining_time
CREATE INDEX IF NOT EXISTS idx_student_exam_sessions_remaining_time
ON student_exam_sessions(remaining_time);

-- 3. Add comment to document the column purpose
COMMENT ON COLUMN student_exam_sessions.remaining_time IS 'Remaining time in seconds for the exam session';

-- 4. Update existing sessions to calculate remaining time (optional)
-- This updates existing sessions based on exam duration and elapsed time
UPDATE student_exam_sessions
SET remaining_time = GREATEST(0,
    (SELECT et.duration_minutes * 60
     FROM exams e
     JOIN exam_types et ON e.exam_type_id = et.id
     WHERE e.id = student_exam_sessions.exam_id) -
    EXTRACT(EPOCH FROM (NOW() - student_exam_sessions.start_time))::INTEGER
)
WHERE remaining_time = 0
AND status = 'In Progress';

-- 5. Add trigger to automatically update remaining_time
CREATE OR REPLACE FUNCTION update_remaining_time()
RETURNS TRIGGER AS $$
BEGIN
    -- Calculate remaining time when session is updated
    IF NEW.status = 'In Progress' AND OLD.status != 'In Progress' THEN
        -- Session just started, set full duration
        NEW.remaining_time = (SELECT et.duration_minutes * 60
                             FROM exams e
                             JOIN exam_types et ON e.exam_type_id = et.id
                             WHERE e.id = NEW.exam_id);
    ELSIF NEW.status = 'In Progress' AND NEW.remaining_time > 0 THEN
        -- Decrease remaining time based on time elapsed since last update
        IF OLD.updated_at IS NOT NULL THEN
            NEW.remaining_time = GREATEST(0, NEW.remaining_time -
                EXTRACT(EPOCH FROM (NOW() - OLD.updated_at))::INTEGER);
        END IF;
    ELSIF NEW.status IN ('Completed', 'Terminated') THEN
        -- Session ended, set remaining time to 0
        NEW.remaining_time = 0;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- 6. Create trigger to automatically update remaining_time
DROP TRIGGER IF EXISTS trigger_update_remaining_time ON student_exam_sessions;
CREATE TRIGGER trigger_update_remaining_time
BEFORE UPDATE ON student_exam_sessions
FOR EACH ROW
EXECUTE FUNCTION update_remaining_time();

-- 7. Test the setup
-- Check if column was added successfully
SELECT column_name, data_type, column_default
FROM information_schema.columns
WHERE table_name = 'student_exam_sessions'
AND column_name = 'remaining_time';

-- =====================================================
-- Instructions:
-- 1. Run this script in Supabase SQL Editor
-- 2. Update Flutter code to fetch remaining_time from sessions
-- 3. The trigger will automatically manage remaining_time updates
-- =====================================================