-- =====================================================================
-- DEMO DATA for performance testing:  10,000 students, 150,000 attendance rows,
-- 10,000 quiz results, 19 extra exams and ~30,000 exam forms.   Takes a few seconds.
-- Test logins:  student1@test.com ... student10000@test.com  /  student123
-- Safe to re-run (ON CONFLICT DO NOTHING).  Run sql/schema.sql (or migration.sql) first.
-- Remove later:  see the DELETE at the bottom.
-- =====================================================================

-- pause the audit triggers, otherwise ~200,000 audit_log rows would be written
ALTER TABLE users DISABLE TRIGGER trg_audit;
ALTER TABLE attendance DISABLE TRIGGER trg_audit;
ALTER TABLE results DISABLE TRIGGER trg_audit;
ALTER TABLE exams DISABLE TRIGGER trg_audit;
ALTER TABLE exam_forms DISABLE TRIGGER trg_audit;

INSERT INTO users(name,email,password,role,phone,course,semester)
SELECT 'Student ' || g, 'student' || g || '@test.com',
       '703b0a3d6ad75b649a28adde7d83c6251da457549263bc7ff45ec709b0a8448b',   -- student123
       'STUDENT', (9000000000 + g)::text,
       (ARRAY['B.Tech CE','B.Tech IT','BCA','MCA','B.Sc CS'])[1 + g % 5], (1 + g % 8)::text
FROM generate_series(1, 10000) g
ON CONFLICT DO NOTHING;

-- 10,000 students x 3 subjects x 5 days
INSERT INTO attendance(subject_id, student_id, att_date, status)
SELECT s.id, u.id, CURRENT_DATE - d, CASE WHEN random() < 0.85 THEN 'P' ELSE 'A' END
FROM users u CROSS JOIN subjects s CROSS JOIN generate_series(1,5) d
WHERE u.email LIKE 'student%@test.com'
ON CONFLICT DO NOTHING;

INSERT INTO results(quiz_id, student_id, score, total)
SELECT 1, u.id, (random()*3)::int, 3 FROM users u
WHERE u.email LIKE 'student%@test.com' AND EXISTS (SELECT 1 FROM quizzes WHERE id = 1)
ON CONFLICT DO NOTHING;

INSERT INTO exams(name, fee, exam_date)
SELECT 'Demo Exam ' || g, 100 + g * 10, CURRENT_DATE + g
FROM generate_series(1, 19) g WHERE (SELECT count(*) FROM exams) < 5;

INSERT INTO exam_forms(student_id, exam_id, full_name, phone, course, semester, amount, status)
SELECT u.id, e.id, u.name, u.phone, u.course, u.semester, e.fee, CASE WHEN random() < 0.6 THEN 'PAID' ELSE 'PENDING' END
FROM users u JOIN exams e ON (u.id + e.id) % 7 = 0
WHERE u.email LIKE 'student%@test.com'
ON CONFLICT DO NOTHING;

ALTER TABLE users ENABLE TRIGGER trg_audit;
ALTER TABLE attendance ENABLE TRIGGER trg_audit;
ALTER TABLE results ENABLE TRIGGER trg_audit;
ALTER TABLE exams ENABLE TRIGGER trg_audit;
ALTER TABLE exam_forms ENABLE TRIGGER trg_audit;

ANALYZE;   -- refresh planner statistics (important after loading lots of rows)

-- To remove the demo students again (attendance/results/forms go with them via ON DELETE CASCADE):
--   ALTER TABLE users DISABLE TRIGGER trg_audit; ALTER TABLE attendance DISABLE TRIGGER trg_audit;
--   ALTER TABLE results DISABLE TRIGGER trg_audit; ALTER TABLE exam_forms DISABLE TRIGGER trg_audit;
--   DELETE FROM users WHERE email LIKE 'student%@test.com';
--   (then re-enable the four triggers with ENABLE TRIGGER)
