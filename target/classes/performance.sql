-- =====================================================================
-- PERFORMANCE INDEXES  (safe to run many times; the app also runs this at startup)
--
-- PostgreSQL already indexes PRIMARY KEY and UNIQUE columns automatically
-- (users.email, attendance(subject_id,student_id,att_date), results(quiz_id,student_id),
--  exam_forms(student_id,exam_id)).  It does NOT index foreign keys, and a composite
-- index only helps queries that use its FIRST column.  So we add only what is missing,
-- and only on tables that can really grow big.
-- (Tiny tables like quizzes/questions/subjects/exams do not need extra indexes.)
-- =====================================================================

-- Students / Teachers list: WHERE role=? ORDER BY id DESC LIMIT 20  (+ count)
CREATE INDEX IF NOT EXISTS idx_users_role_id ON users(role, id DESC);

-- A student's attendance (dashboard, attendance tab) and FK lookups when a student is deleted.
-- The UNIQUE index starts with subject_id, so it cannot serve "WHERE student_id=?".
CREATE INDEX IF NOT EXISTS idx_attendance_student ON attendance(student_id, subject_id);

-- A student's quiz results (dashboard counts, quiz list) and FK lookups on delete.
-- The UNIQUE index starts with quiz_id, so it cannot serve "WHERE student_id=?".
CREATE INDEX IF NOT EXISTS idx_results_student ON results(student_id);

-- "applied" count per exam and FK lookups when an exam is deleted.
-- The UNIQUE index starts with student_id, so it cannot serve "WHERE exam_id=?".
CREATE INDEX IF NOT EXISTS idx_exam_forms_exam ON exam_forms(exam_id);

-- NOTE: no index on exam_forms.status on purpose. It has only 2-3 distinct values, so
-- PostgreSQL would ignore it and just make every INSERT/UPDATE slower.

-- Search box (name / email contains text):  ILIKE '%abc%'  cannot use a normal B-tree.
-- A trigram GIN index can. Needs the pg_trgm extension (ships with PostgreSQL); if it is
-- not available we skip it and search still works, just with a normal scan.
DO $$
BEGIN
  CREATE EXTENSION IF NOT EXISTS pg_trgm;
  CREATE INDEX IF NOT EXISTS idx_users_name_trgm  ON users USING gin (name  gin_trgm_ops);
  CREATE INDEX IF NOT EXISTS idx_users_email_trgm ON users USING gin (email gin_trgm_ops);
EXCEPTION WHEN OTHERS THEN
  RAISE NOTICE 'pg_trgm not available - search will use a normal scan (%)', SQLERRM;
END $$;
