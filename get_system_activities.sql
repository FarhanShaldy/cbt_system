-- Query untuk mendapatkan aktivitas sistem terkini
-- Mirip dengan fungsi getSystemActivities() di AdminService

-- 1. Ujian baru dibuat oleh guru
SELECT
    'exam_created' as activity_type,
    'Ujian Baru Dibuat' as title,
    CONCAT(e.title, ' oleh ', u.full_name) as subtitle,
    u.full_name as user_name,
    'quiz' as icon_name,
    'blue' as color_name,
    COALESCE(e.updated_at, e.created_at) as created_at,
    e.id
FROM exams e
JOIN users u ON e.created_by = u.id
WHERE u.role = 'Teacher'
ORDER BY COALESCE(e.updated_at, e.created_at) DESC
LIMIT 10;

-- 2. Siswa memulai ujian
SELECT
    'exam_started' as activity_type,
    'Ujian Dimulai' as title,
    CONCAT(u.full_name, ' memulai ', e.title) as subtitle,
    u.full_name as user_name,
    'play_circle' as icon_name,
    'green' as color_name,
    ses.created_at,
    ses.id
FROM student_exam_sessions ses
JOIN users u ON ses.student_id = u.id
JOIN exams e ON ses.exam_id = e.id
ORDER BY ses.created_at DESC
LIMIT 10;

-- 3. Siswa menyelesaikan ujian
SELECT
    'exam_completed' as activity_type,
    'Ujian Selesai' as title,
    CONCAT(u.full_name, ' menyelesaikan ', e.title, ' (Score: ', sr.score, ')') as subtitle,
    u.full_name as user_name,
    'check_circle' as icon_name,
    'orange' as color_name,
    sr.created_at,
    sr.id
FROM student_results sr
JOIN users u ON sr.student_id = u.id
JOIN exams e ON sr.exam_id = e.id
ORDER BY sr.created_at DESC
LIMIT 10;

-- 4. User baru bergabung
SELECT
    'user_registered' as activity_type,
    'Pengguna Baru' as title,
    CONCAT(u.full_name, '(',
        CASE u.role
            WHEN 'Student' THEN 'Siswa'
            WHEN 'Teacher' THEN 'Guru'
            WHEN 'Admin' THEN 'Admin'
            ELSE u.role
        END, ') bergabung') as subtitle,
    u.full_name as user_name,
    'person_add' as icon_name,
    'purple' as color_name,
    u.created_at,
    u.full_name as id
FROM users u
ORDER BY u.created_at DESC
LIMIT 10;

-- Query gabungan untuk semua aktivitas
WITH exam_activities AS (
    SELECT
        'exam_created' as activity_type,
        'Ujian Baru Dibuat' as title,
        CONCAT(e.title, ' oleh ', u.full_name) as subtitle,
        u.full_name as user_name,
        'quiz' as icon_name,
        'blue' as color_name,
        COALESCE(e.updated_at, e.created_at) as created_at,
        e.id::text as id,
        ROW_NUMBER() OVER (ORDER BY COALESCE(e.updated_at, e.created_at) DESC) as rn
    FROM exams e
    JOIN users u ON e.created_by = u.id
    WHERE u.role = 'Teacher'
),
session_activities AS (
    SELECT
        'exam_started' as activity_type,
        'Ujian Dimulai' as title,
        CONCAT(u.full_name, ' memulai ', e.title) as subtitle,
        u.full_name as user_name,
        'play_circle' as icon_name,
        'green' as color_name,
        ses.created_at,
        ses.id::text as id,
        ROW_NUMBER() OVER (ORDER BY ses.created_at DESC) as rn
    FROM student_exam_sessions ses
    JOIN users u ON ses.student_id = u.id
    JOIN exams e ON ses.exam_id = e.id
),
result_activities AS (
    SELECT
        'exam_completed' as activity_type,
        'Ujian Selesai' as title,
        CONCAT(u.full_name, ' menyelesaikan ', e.title, ' (Score: ', sr.score, ')') as subtitle,
        u.full_name as user_name,
        'check_circle' as icon_name,
        'orange' as color_name,
        sr.created_at,
        sr.id::text as id,
        ROW_NUMBER() OVER (ORDER BY sr.created_at DESC) as rn
    FROM student_results sr
    JOIN users u ON sr.student_id = u.id
    JOIN exams e ON sr.exam_id = e.id
),
user_activities AS (
    SELECT
        'user_registered' as activity_type,
        'Pengguna Baru' as title,
        CONCAT(u.full_name, '(',
            CASE u.role
                WHEN 'Student' THEN 'Siswa'
                WHEN 'Teacher' THEN 'Guru'
                WHEN 'Admin' THEN 'Admin'
                ELSE u.role
            END, ') bergabung') as subtitle,
        u.full_name as user_name,
        'person_add' as icon_name,
        'purple' as color_name,
        u.created_at,
        u.full_name as id,
        ROW_NUMBER() OVER (ORDER BY u.created_at DESC) as rn
    FROM users u
)
SELECT * FROM (
    SELECT * FROM exam_activities WHERE rn <= 10
    UNION ALL
    SELECT * FROM session_activities WHERE rn <= 10
    UNION ALL
    SELECT * FROM result_activities WHERE rn <= 10
    UNION ALL
    SELECT * FROM user_activities WHERE rn <= 10
) combined_activities
ORDER BY created_at DESC
LIMIT 20;

-- Query untuk testing format waktu (format time ago)
SELECT
    created_at,
    EXTRACT(EPOCH FROM NOW() - created_at) as seconds_ago,
    EXTRACT(EPOCH FROM NOW() - created_at) / 60 as minutes_ago,
    EXTRACT(EPOCH FROM NOW() - created_at) / 3600 as hours_ago,
    CASE
        WHEN EXTRACT(EPOCH FROM NOW() - created_at) < 60 THEN 'Baru saja'
        WHEN EXTRACT(EPOCH FROM NOW() - created_at) < 3600 THEN
            CONCAT(FLOOR(EXTRACT(EPOCH FROM NOW() - created_at) / 60), ' menit yang lalu')
        WHEN EXTRACT(EPOCH FROM NOW() - created_at) < 86400 THEN
            CONCAT(FLOOR(EXTRACT(EPOCH FROM NOW() - created_at) / 3600), ' jam yang lalu')
        ELSE
            CONCAT(FLOOR(EXTRACT(EPOCH FROM NOW() - created_at) / 86400), ' hari yang lalu')
    END as time_ago
FROM (
    SELECT created_at FROM exams ORDER BY created_at DESC LIMIT 5
    UNION
    SELECT created_at FROM student_exam_sessions ORDER BY created_at DESC LIMIT 5
    UNION
    SELECT created_at FROM student_results ORDER BY created_at DESC LIMIT 5
    UNION
    SELECT created_at FROM users ORDER BY created_at DESC LIMIT 5
) all_activities
ORDER BY created_at DESC;