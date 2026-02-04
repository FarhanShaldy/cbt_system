-- ============================================
-- INTEGRATION TEST: Automatic Exam Status Update
-- ============================================
-- Purpose: Verify pg_cron job updates exam status automatically
-- Duration: ~10 minutes (wait for auto-update)
-- Prerequisites: Tasks 1-7 completed successfully
-- ============================================

-- ============================================
-- STEP 1: Get Valid UUIDs for Test Data
-- ============================================
-- Run this first to get valid IDs for your database
-- ============================================

SELECT
    (SELECT id FROM subjects LIMIT 1) as subject_id,
    (SELECT id FROM classes LIMIT 1) as class_id,
    (SELECT id FROM exam_types LIMIT 1) as exam_type_id,
    (SELECT id FROM users WHERE role = 'Teacher' LIMIT 1) as teacher_id;

-- Copy the UUIDs from above and use them in STEP 2


-- ============================================
-- STEP 2: Create Integration Test Exam
-- ============================================
-- IMPORTANT: Replace the placeholder UUIDs below with actual values from STEP 1
-- This exam will become 'Active' in 8 minutes
-- ============================================

INSERT INTO exams (
    title,
    description,
    subject_id,
    class_id,
    exam_type_id,
    start_time,
    end_time,
    created_by,
    status
) VALUES (
    'Integration Test - Auto Status Update',
    'This exam should automatically change from Scheduled to Active when pg_cron runs',
    'YOUR_SUBJECT_ID_HERE',      -- Replace with actual UUID from STEP 1
    'YOUR_CLASS_ID_HERE',        -- Replace with actual UUID from STEP 1
    'YOUR_EXAM_TYPE_ID_HERE',    -- Replace with actual UUID from STEP 1
    NOW() + INTERVAL '8 minutes',   -- Starts in 8 minutes
    NOW() + INTERVAL '68 minutes',  -- Ends in 68 minutes
    'YOUR_TEACHER_ID_HERE',      -- Replace with actual UUID from STEP 1
    'Scheduled'
)
RETURNING
    id,
    title,
    status,
    start_time,
    end_time,
    NOW() as current_time;


-- ============================================
-- STEP 3: Verify Initial Status
-- ============================================
-- Should show status = 'Scheduled'
-- ============================================

SELECT
    title,
    status,
    start_time,
    end_time,
    NOW() as current_time,
    CASE
        WHEN NOW() < start_time THEN 'Expected: Scheduled'
        WHEN NOW() >= start_time AND NOW() < end_time THEN 'Expected: Active'
        WHEN NOW() >= end_time THEN 'Expected: Inactive'
    END as expected_status
FROM exams
WHERE title = 'Integration Test - Auto Status Update';


-- ============================================
-- STEP 4: Verify pg_cron Job Status
-- ============================================
-- Should show job is active and scheduled
-- ============================================

SELECT
    jobid,
    jobname,
    schedule,
    active,
    database,
    nodename
FROM cron.job
WHERE jobname = 'update-exam-status';


-- ============================================
-- STEP 5: Wait for pg_cron Execution
-- ============================================
-- INSTRUCTIONS:
-- 1. Wait 8-10 minutes for the pg_cron job to execute
-- 2. The job runs on schedule: */5 * * * * (every 5 minutes)
-- 3. You can check recent execution logs while waiting
-- ============================================

-- Check recent executions (run this while waiting)
SELECT
    jobid,
    status,
    start_time,
    end_time,
    end_time - start_time as execution_duration,
    message
FROM cron.job_run_details
WHERE jobid = (
    SELECT jobid FROM cron.job WHERE jobname = 'update-exam-status'
)
ORDER BY start_time DESC
LIMIT 5;


-- ============================================
-- STEP 6: Verify Status Update (After Waiting)
-- ============================================
-- Run this after 8-10 minutes
-- Should show status = 'Active' and updated_at timestamp changed
-- ============================================

SELECT
    title,
    status,
    start_time,
    end_time,
    NOW() as current_time,
    updated_at,
    NOW() - updated_at as time_since_last_update,
    CASE
        WHEN status = 'Active' AND NOW() >= start_time THEN '✅ SUCCESS: Auto-update worked!'
        WHEN status = 'Scheduled' AND NOW() < start_time THEN '⏳ Still waiting for start time'
        ELSE '❌ Check manually - something unexpected happened'
    END as test_result
FROM exams
WHERE title = 'Integration Test - Auto Status Update';


-- ============================================
-- STEP 7: Clean Up Test Data
-- ============================================
-- Run this after testing is complete
-- ============================================

DELETE FROM exams
WHERE title = 'Integration Test - Auto Status Update'
RETURNING
    title,
    status,
    id;


-- ============================================
-- VERIFICATION CHECKLIST
-- ============================================
-- Mark each step as completed:

-- Step 1: Got valid UUIDs from database ...................... [ ]
-- Step 2: Created test exam with Scheduled status ............ [ ]
-- Step 3: Verified initial status is 'Scheduled' ............. [ ]
-- Step 4: Confirmed pg_cron job is active .................... [ ]
-- Step 5: Waited 8-10 minutes for pg_cron execution ........... [ ]
-- Step 6: Verified status changed to 'Active' ................. [ ]
-- Step 7: Cleaned up test data ................................ [ ]

-- Test Result:
-- [ ] PASSED - All steps completed successfully
-- [ ] FAILED - Issues encountered (describe below)

-- Notes:
--
--
--
-- ============================================


-- ============================================
-- TROUBLESHOOTING
-- ============================================

-- If status didn't update, check for errors:
SELECT
    jobid,
    status,
    start_time,
    end_time,
    message
FROM cron.job_run_details
WHERE jobid = (
    SELECT jobid FROM cron.job WHERE jobname = 'update-exam-status'
)
AND status != 'succeeded'
ORDER BY start_time DESC;

-- Manually trigger the function (for testing):
SELECT update_exam_status_cron();

-- Check if function exists:
SELECT routine_name, routine_type
FROM information_schema.routines
WHERE routine_name = 'update_exam_status_cron';

-- Verify indexes are created:
SELECT indexname, indexdef
FROM pg_indexes
WHERE tablename = 'exams'
AND indexname IN ('idx_exams_start_time', 'idx_exams_end_time', 'idx_exams_status');

-- ============================================
