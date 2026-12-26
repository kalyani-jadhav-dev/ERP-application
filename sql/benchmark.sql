-- =====================================================================
-- BENCHMARK: the real queries of this app, with EXPLAIN ANALYZE.
-- Run with psql:   psql -U postgres -d sms_db -f sql/benchmark.sql
-- Read the line  "Execution Time: ... ms"  under each query. Compare:
--   1) after seed_demo_data.sql but BEFORE performance.sql   (the app creates the indexes at
--      startup, so run this once before the first start, or drop them:  see bottom)
--   2) AFTER performance.sql
-- Look for "Seq Scan" (reads the whole table, slow) versus "Index Scan"/"Bitmap Index Scan".
-- =====================================================================
\pset pager off
SELECT id AS sid FROM users WHERE email = 'student5000@test.com' \gset

\echo '--- Q1 student dashboard: overall attendance of ONE student'
EXPLAIN (ANALYZE, COSTS OFF) SELECT COUNT(*), SUM(CASE WHEN status='P' THEN 1 ELSE 0 END) FROM attendance WHERE student_id = :sid;

\echo '--- Q2 student dashboard: attendance per subject'
EXPLAIN (ANALYZE, COSTS OFF)
SELECT s.id, s.name, COUNT(a.id) total FROM subjects s LEFT JOIN attendance a ON a.subject_id=s.id AND a.student_id=:sid GROUP BY s.id, s.name;

\echo '--- Q3 student dashboard: quizzes done by ONE student'
EXPLAIN (ANALYZE, COSTS OFF) SELECT count(*) FROM results WHERE student_id = :sid;

\echo '--- Q4 admin Students tab: page 1 (20 rows)'
EXPLAIN (ANALYZE, COSTS OFF) SELECT id,name,email,phone,course,semester,created_at FROM users WHERE role='STUDENT' ORDER BY id DESC LIMIT 20 OFFSET 0;

\echo '--- Q8 admin Teachers tab: page 1 (only 2 teachers hidden among all users)'
EXPLAIN (ANALYZE, COSTS OFF) SELECT id,name,email,phone,course,semester,created_at FROM users WHERE role='TEACHER' ORDER BY id DESC LIMIT 20 OFFSET 0;

\echo '--- Q9 admin Students tab: total count for the pager'
EXPLAIN (ANALYZE, COSTS OFF) SELECT count(*) FROM users WHERE role='STUDENT';

\echo '--- Q5 admin Students tab: search "udent 777" in name or email'
EXPLAIN (ANALYZE, COSTS OFF) SELECT id,name,email FROM users WHERE role='STUDENT' AND (name ILIKE '%udent 777%' OR email ILIKE '%udent 777%') ORDER BY id DESC LIMIT 20;

\echo '--- Q6 admin Exam Forms tab: "applied" count per exam'
EXPLAIN (ANALYZE, COSTS OFF) SELECT e.id, (SELECT count(*) FROM exam_forms f WHERE f.exam_id=e.id) applied FROM exams e;

\echo '--- Q7 delete ONE student (foreign keys must find his attendance/results/forms) - rolled back'
BEGIN;
EXPLAIN (ANALYZE, COSTS OFF) DELETE FROM users WHERE id = :sid;
ROLLBACK;

-- To get the "before" numbers again after the indexes exist:
--   DROP INDEX idx_users_role_id, idx_attendance_student, idx_results_student, idx_exam_forms_exam,
--              idx_users_name_trgm, idx_users_email_trgm;   ANALYZE;
