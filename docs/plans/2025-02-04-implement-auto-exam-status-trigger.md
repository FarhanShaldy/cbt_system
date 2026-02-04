# Automatic Exam Status Trigger Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Implement automatic exam status transition (Scheduled → Active → Inactive) using PostgreSQL pg_cron extension

**Architecture:** pg_cron scheduler executes a SQL function every 5 minutes that updates the `status` column in the `exams` table based on current time compared to `start_time` and `end_time`

**Tech Stack:** PostgreSQL, pg_cron extension, Supabase SQL Editor

---

## Prerequisites

- Supabase project access (project URL: `https://ajwibhjevezggszfmbyj.supabase.co`)
- Understanding of exams table schema (see `docs/supabase_setup.sql:60-77`)
- Service role key for admin operations (already in `exam_service.dart:13-14`)

---

### Task 1: Verify pg_cron Extension Availability

**Files:**
- Database: Supabase SQL Editor

**Step 1: Check if pg_cron extension exists**

Connect to Supabase Dashboard → SQL Editor and run:

```sql
-- Check if pg_cron is installed
SELECT * FROM pg_extension WHERE extname = 'pg_cron';
```

**Expected Result:**
- If returns 1 row: pg_cron is already installed
- If returns 0 rows: need to install

**Step 2: Install pg_cron if not present** (only if Step 1 returned 0 rows)

```sql
-- Install pg_cron extension
CREATE EXTENSION IF NOT EXISTS pg_cron;
```

**Expected Result:** Success message "Extension created"

**Step 3: Verify pg_cron is accessible**

```sql
-- Test pg_cron function
SELECT cron.schedule('test-job', '* * * * *', 'SELECT 1');
```

**Expected Result:** Returns a job ID (number)

**Step 4: Clean up test job**

```sql
-- Remove test job
SELECT cron.unschedule('test-job');
```

**Expected Result:** Returns `true`

---

### Task 2: Create Performance Indexes

**Files:**
- Database: Supabase SQL Editor

**Step 1: Create index on start_time**

```sql
-- Create index for start_time queries
CREATE INDEX IF NOT EXISTS idx_exams_start_time ON exams(start_time);
```

**Expected Result:** Success message

**Step 2: Create index on end_time**

```sql
-- Create index for end_time queries
CREATE INDEX IF NOT EXISTS idx_exams_end_time ON exams(end_time);
```

**Expected Result:** Success message

**Step 3: Create index on status**

```sql
-- Create index for status queries
CREATE INDEX IF NOT EXISTS idx_exams_status ON exams(status);
```

**Expected Result:** Success message

**Step 4: Verify indexes created**

```sql
-- List all indexes on exams table
SELECT
    indexname,
    indexdef
FROM pg_indexes
WHERE tablename = 'exams'
ORDER BY indexname;
```

**Expected Result:** Should see `idx_exams_start_time`, `idx_exams_end_time`, `idx_exams_status`

---

### Task 3: Create Status Update Function

**Files:**
- Database: Supabase SQL Editor

**Step 1: Create the main function**

```sql
-- Function to update exam status based on current time
CREATE OR REPLACE FUNCTION update_exam_status_cron()
RETURNS void AS $$
BEGIN
  -- Update exams that should be ACTIVE
  UPDATE exams
  SET
    status = 'Active',
    updated_at = NOW()
  WHERE
    status IN ('Scheduled', 'Inactive')
    AND NOW() >= start_time
    AND NOW() < end_time;

  -- Update exams that should be INACTIVE
  UPDATE exams
  SET
    status = 'Inactive',
    updated_at = NOW()
  WHERE
    status = 'Active'
    AND NOW() >= end_time;

  -- Update exams that should be SCHEDULED
  -- Handle edge case if time was manually changed
  UPDATE exams
  SET
    status = 'Scheduled',
    updated_at = NOW()
  WHERE
    status IN ('Active', 'Inactive')
    AND NOW() < start_time;
END;
$$ LANGUAGE plpgsql;
```

**Expected Result:** Success message "Function created"

**Step 2: Test function manually**

```sql
-- Execute function manually to test
SELECT update_exam_status_cron();
```

**Expected Result:** Returns void (success)

**Step 3: Verify function exists**

```sql
-- Check function was created
SELECT
    routine_name,
    routine_type
FROM information_schema.routines
WHERE routine_name = 'update_exam_status_cron';
```

**Expected Result:** Should return 1 row with function name

---

### Task 4: Create Test Data

**Files:**
- Database: Supabase SQL Editor

**Step 1: Get a valid subject_id, class_id, and exam_type_id**

```sql
-- Get valid IDs for test data
SELECT
    (SELECT id FROM subjects LIMIT 1) as subject_id,
    (SELECT id FROM classes LIMIT 1) as class_id,
    (SELECT id FROM exam_types LIMIT 1) as exam_type_id,
    (SELECT id FROM users WHERE role = 'Teacher' LIMIT 1) as teacher_id;
```

**Expected Result:** Returns 4 UUID values (use these in next step)

**Step 2: Insert test exam - Scheduled status**

```sql
-- Replace UUIDs with values from Step 1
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
    'Test Exam - Scheduled',
    'This should be Scheduled',
    '<subject_id_from_step_1>',
    '<class_id_from_step_1>',
    '<exam_type_id_from_step_1>',
    NOW() + INTERVAL '1 hour',
    NOW() + INTERVAL '2 hours',
    '<teacher_id_from_step_1>',
    'Draft'
);
```

**Expected Result:** Returns inserted exam UUID

**Step 3: Insert test exam - Active status**

```sql
-- Replace UUIDs with values from Step 1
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
    'Test Exam - Should Be Active',
    'This should be Active',
    '<subject_id_from_step_1>',
    '<class_id_from_step_1>',
    '<exam_type_id_from_step_1>',
    NOW() - INTERVAL '10 minutes',
    NOW() + INTERVAL '50 minutes',
    '<teacher_id_from_step_1>',
    'Scheduled'
);
```

**Expected Result:** Returns inserted exam UUID

**Step 4: Insert test exam - Inactive status**

```sql
-- Replace UUIDs with values from Step 1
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
    'Test Exam - Should Be Inactive',
    'This should be Inactive',
    '<subject_id_from_step_1>',
    '<class_id_from_step_1>',
    '<exam_type_id_from_step_1>',
    NOW() - INTERVAL '2 hours',
    NOW() - INTERVAL '1 hour',
    '<teacher_id_from_step_1>',
    'Active'
);
```

**Expected Result:** Returns inserted exam UUID

**Step 5: View current test data**

```sql
-- View test exams
SELECT
    title,
    status,
    start_time,
    end_time,
    NOW() as current_time,
    updated_at
FROM exams
WHERE title LIKE 'Test Exam%'
ORDER BY created_at DESC;
```

**Expected Result:** Should show 3 test exams with wrong status (Draft, Scheduled, Active)

---

### Task 5: Test Function Execution

**Files:**
- Database: Supabase SQL Editor

**Step 1: Run the status update function**

```sql
-- Execute function
SELECT update_exam_status_cron();
```

**Expected Result:** Returns void (success)

**Step 2: Verify status changes**

```sql
-- Check if status updated correctly
SELECT
    title,
    status,
    start_time,
    end_time,
    NOW() as current_time,
    updated_at
FROM exams
WHERE title LIKE 'Test Exam%'
ORDER BY created_at DESC;
```

**Expected Result:**
- "Test Exam - Scheduled" → status = 'Scheduled'
- "Test Exam - Should Be Active" → status = 'Active'
- "Test Exam - Should Be Inactive" → status = 'Inactive'

**Step 3: Verify updated_at changed**

```sql
-- Check updated_at is recent
SELECT
    title,
    status,
    updated_at,
    NOW() - updated_at as time_since_update
FROM exams
WHERE title LIKE 'Test Exam%'
ORDER BY created_at DESC;
```

**Expected Result:** `time_since_update` should be < 1 second

**Step 4: Clean up test data**

```sql
-- Remove test exams
DELETE FROM exams
WHERE title LIKE 'Test Exam%';
```

**Expected Result:** Success message

---

### Task 6: Schedule pg_cron Job

**Files:**
- Database: Supabase SQL Editor

**Step 1: Schedule the cron job**

```sql
-- Schedule every 5 minutes
SELECT cron.schedule(
  'update-exam-status',
  '*/5 * * * *',
  'SELECT update_exam_status_cron();'
);
```

**Expected Result:** Returns a job ID (e.g., 1234)

**Step 2: Verify job was scheduled**

```sql
-- Check scheduled job
SELECT
    jobid,
    schedule,
    command,
    nodename,
    nodeport,
    database,
    active,
    jobname
FROM cron.job
WHERE jobname = 'update-exam-status';
```

**Expected Result:** Should return 1 row with job details

**Step 3: Check next run time**

```sql
-- View job details
SELECT * FROM cron.job WHERE jobname = 'update-exam-status';
```

**Expected Result:** Should show schedule as `*/5 * * * *`

---

### Task 7: Monitor Cron Execution

**Files:**
- Database: Supabase SQL Editor

**Step 1: Wait for first execution** (5 minutes)

Wait approximately 5 minutes for the cron job to execute.

**Step 2: Check execution logs**

```sql
-- View recent executions
SELECT
    jobid,
    status,
    command,
    start_time,
    end_time,
    message
FROM cron.job_run_details
WHERE jobid = (
    SELECT jobid FROM cron.job WHERE jobname = 'update-exam-status'
)
ORDER BY start_time DESC
LIMIT 5;
```

**Expected Result:** Should show at least 1 successful execution (status = 'succeeded')

**Step 3: Verify function worked**

```sql
-- Check if any exams were updated
SELECT
    title,
    status,
    updated_at
FROM exams
WHERE updated_at > NOW() - INTERVAL '6 minutes'
ORDER BY updated_at DESC
LIMIT 10;
```

**Expected Result:** Shows exams updated within last 6 minutes (if any exams needed updates)

**Step 4: Check for errors**

```sql
-- Look for any failed executions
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
```

**Expected Result:** Should return 0 rows (no failures)

---

### Task 8: Integration Testing with Flutter App

**Files:**
- Modify: `lib/screens/student/student_exam_screen.dart` (if exists)
- Modify: `lib/services/exam_service.dart`

**Step 1: Verify app displays correct status**

No code changes needed. The app already reads `status` from database.

**Step 2: Test in app**

1. Run Flutter app: `flutter run`
2. Login as Student
3. Open exam list
4. Verify exam status matches database status (Scheduled/Active/Inactive)

**Expected Result:** App displays correct status for each exam

**Step 3: Create real-world test**

In Supabase SQL Editor:

```sql
-- Create exam that will become active in 5-10 minutes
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
    'Integration Test Exam',
    'Should auto-update to Active',
    '<your_subject_id>',
    '<your_class_id>',
    '<your_exam_type_id>',
    NOW() + INTERVAL '6 minutes',
    NOW() + INTERVAL '1 hour',
    '<your_teacher_id>',
    'Scheduled'
);
```

**Expected Result:** Exam created with Scheduled status

**Step 4: Wait and verify**

Wait 6-10 minutes, then check:

```sql
SELECT title, status, updated_at
FROM exams
WHERE title = 'Integration Test Exam';
```

**Expected Result:** Status should be 'Active'

**Step 5: Clean up integration test data**

```sql
DELETE FROM exams WHERE title = 'Integration Test Exam';
```

**Expected Result:** Test exam removed

---

### Task 9: Document Deployment

**Files:**
- Update: `docs/plans/2025-02-04-automatic-exam-status-trigger-design.md`

**Step 1: Add deployment notes to design doc**

Open design doc and add to "Deployment Steps" section:

```markdown
## Deployment Log

**Date Deployed:** 2025-02-04
**Deployed By:** [Your Name]
**Status:** ✅ Successful

### Deployment Details:
- pg_cron job ID: [actual_job_id]
- Function name: update_exam_status_cron()
- Schedule: */5 * * * * (every 5 minutes)
- Indexes created: idx_exams_start_time, idx_exams_end_time, idx_exams_status

### Verification:
- [x] pg_cron extension enabled
- [x] Function created successfully
- [x] Cron job scheduled
- [x] First execution successful
- [x] No errors in job_run_details
- [x] Integration test passed
```

**Expected Result:** Design doc updated with deployment log

---

### Task 10: Final Verification & Cleanup

**Files:**
- Database: Supabase SQL Editor

**Step 1: Full system health check**

```sql
-- Check all components
SELECT 'pg_cron extension' as component,
       CASE WHEN EXISTS(SELECT 1 FROM pg_extension WHERE extname = 'pg_cron')
            THEN '✅ Installed' ELSE '❌ Missing' END as status

UNION ALL

SELECT 'Function update_exam_status_cron',
       CASE WHEN EXISTS(SELECT 1 FROM information_schema.routines WHERE routine_name = 'update_exam_status_cron')
            THEN '✅ Created' ELSE '❌ Missing' END

UNION ALL

SELECT 'Cron job scheduled',
       CASE WHEN EXISTS(SELECT 1 FROM cron.job WHERE jobname = 'update-exam-status')
            THEN '✅ Scheduled' ELSE '❌ Missing' END

UNION ALL

SELECT 'Indexes created',
       CASE WHEN EXISTS(SELECT 1 FROM pg_indexes WHERE indexname IN ('idx_exams_start_time', 'idx_exams_end_time', 'idx_exams_status'))
            THEN '✅ Created' ELSE '❌ Missing' END;
```

**Expected Result:** All 4 components show ✅

**Step 2: Performance check**

```sql
-- Check average execution time
SELECT
    AVG(end_time - start_time) as avg_execution_time,
    COUNT(*) as total_executions,
    COUNT(*) FILTER (WHERE status = 'succeeded') as successful_runs
FROM cron.job_run_details
WHERE jobid = (SELECT jobid FROM cron.job WHERE jobname = 'update-exam-status');
```

**Expected Result:**
- avg_execution_time: < 1 second
- total_executions: > 0
- successful_runs: = total_executions (100% success rate)

**Step 3: Verify no orphaned test data**

```sql
-- Check for any remaining test exams
SELECT title, status, start_time, end_time
FROM exams
WHERE title LIKE 'Test Exam%' OR title LIKE 'Integration Test%';
```

**Expected Result:** Should return 0 rows (or clean them up if found)

**Step 4: Document any issues or notes**

If any issues encountered during deployment, add notes to design doc under "Deployment Notes" section.

---

## Success Criteria Verification

After completing all tasks, verify:

- [ ] pg_cron extension is enabled and working
- [ ] All 3 indexes are created on exams table
- [ ] Function `update_exam_status_cron()` exists
- [ ] Cron job is scheduled with job ID
- [ ] First execution appears in `cron.job_run_details`
- [ ] No errors in execution logs
- [ ] Exam status changes correctly when function runs
- [ ] `updated_at` timestamp updates on status change
- [ ] Flutter app displays correct status
- [ ] Performance impact is minimal (< 1 second execution)
- [ ] Design document updated with deployment log

## Rollback Procedure (if needed)

If deployment fails or causes issues:

```sql
-- 1. Unschedule cron job
SELECT cron.unschedule('update-exam-status');

-- 2. Drop function
DROP FUNCTION IF EXISTS update_exam_status_cron();

-- 3. Drop indexes (optional, won't break anything)
DROP INDEX IF EXISTS idx_exams_start_time;
DROP INDEX IF EXISTS idx_exams_end_time;
DROP INDEX IF EXISTS idx_exams_status;

-- 4. Manually correct exam statuses if needed
UPDATE exams SET status = 'Scheduled' WHERE status = 'Active' AND NOW() < start_time;
```

## Notes

- Cron jobs run with database owner permissions
- Function execution is logged in `cron.job_run_details`
- Status changes are atomic (PostgreSQL transaction)
- Manual status changes will be overridden on next cron run (by design)
- Maximum delay for status change is 5 minutes (acceptable for CBT system)
