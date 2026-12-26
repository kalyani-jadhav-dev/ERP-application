# Student Management System (Servlet + JSP + Hibernate + PostgreSQL)

## Hibernate
- Entities are in `src/main/java/com/sms/model`; the SessionFactory is in `HibernateUtil.java`.
- Adding, updating and deleting application data uses Hibernate entities inside a transaction (`DB.tx`).
- Simple lists use HQL (`DB.hql`). Reports, search and audit queries use native SQL on the Hibernate session (`DB.query`).
- In Eclipse: right click the project, Maven, Update Project (downloads the new jars).

## Setup
1. Create DB `sms_db`, then run `sql/schema.sql` (fresh install, **wipes data**).
   Already have data? Run `sql/migration.sql` instead (adds phone/course/semester, subjects, attendance).
2. Set DB password / Razorpay keys in `DB.java` (or env variables DB_PASS, RAZORPAY_KEY_ID, RAZORPAY_KEY_SECRET).
3. `mvn clean package` and deploy the WAR on Tomcat 9.

Demo logins: admin@sms.com/admin123 | teacher@sms.com/teacher123 | student@sms.com/student123

## Features
- One login page (no public registration - admin/teacher create accounts)
- Admin: dashboard, add/delete students & teachers, create exam forms, payments, quiz results, **audit logs**
- Teacher: daily attendance (per subject), subjects, quizzes + questions, add/delete students
- Student: dashboard, quizzes, exam form, Razorpay payments, subject-wise attendance, profile & password

## Audit logging (PostgreSQL triggers)
- Every INSERT / UPDATE / DELETE on users, subjects, attendance, quizzes, questions, results, exams and exam_forms is
  stored in the `audit_log` table by a database trigger (old value -> new value, who, when, IP). Logins, failed
  logins and logouts are logged too.
- Admin -> **Audit Logs** tab shows the last 300 entries with table/action filters.
- Passwords are never stored in the log (a password change shows as `[changed]`). `audit_log` is append-only:
  UPDATE / DELETE / TRUNCATE on it are blocked by a trigger.
- `sql/audit.sql` is the single source of truth. It is copied at the end of `schema.sql` and `migration.sql`, and the
  app also runs it automatically at startup, so existing databases get audit logging without any manual step.
- Manual check:  `SELECT * FROM audit_log ORDER BY id DESC LIMIT 20;`

## Performance (connection pooling, indexes, pagination)

**Connection pooling - HikariCP** (`DB.java`, `PoolShutdown.java`)
Before, every query opened a new PostgreSQL connection (login handshake each time). Now `DB.conn()` borrows one from a
pool of 10 (env `DB_POOL_SIZE`) and `close()` gives it back. Measured with pgbench (SCRAM password login, localhost):
new connection per query **7.19 ms** vs reused connection **0.061 ms** per query. A page that runs 5 queries saves ~35 ms.
The audit-log user id is set with `set_config(..., true)` (transaction-local), so it is safe with a shared pool.

**Indexes** (`sql/performance.sql`, applied at startup and included in `schema.sql` / `migration.sql`)
PostgreSQL indexes PRIMARY KEY / UNIQUE columns automatically but NOT foreign keys, and a composite index only helps queries that
use its first column. So only the missing ones were added, only on tables that can grow large:
`users(role,id DESC)`, `attendance(student_id,subject_id)`, `results(student_id)`, `exam_forms(exam_id)`, and trigram
indexes on `users.name` / `users.email` for the search box. `exam_forms.status` is deliberately NOT indexed (2-3 distinct
values, the planner would ignore it). Tiny tables (quizzes, questions, subjects, exams) need nothing. Every index slows
INSERT/UPDATE a little, so more is not better.

**Pagination + server-side search** (`DB.loadUsers`, `userpanel.jspf`)
Students/Teachers lists load 20 rows per page (LIMIT/OFFSET) with a name/email search, instead of the whole table.

**Measured results** (PostgreSQL 16, median of 5 warm runs, `sql/benchmark.sql`; run it yourself - numbers depend on your PC):

| Query (ms) | 10,000 students, 150k attendance | 100,000 students, 1.5M attendance |
|---|---|---|
| Student's overall attendance | 10.4 -> 0.12 | 39.6 -> 0.07 |
| Student's quiz results count | 0.67 -> 0.04 | 1.39 -> 0.03 |
| Teachers tab (page 1) | 1.4 -> 0.02 | 7.7 -> 0.02 |
| Search name/email "udent 777" | 1.9 -> 0.52 | 13.4 -> 1.5 |
| Delete one student (FK cascade) | 11.7 -> 3.9 | 64.9 -> 2.4 |
| Exam forms "applied" count per exam | 29.8 -> 12.6 | 310.6 -> 112.2 |
| Students tab page 1, student count, per-subject attendance | no change | no change |

The last row is honest: those queries were already fast (primary-key / UNIQUE index, or they must count most of the table anyway).
At 10,000 rows PostgreSQL is already quick; the benefit grows with table size.

**Try it:** run `sql/seed_demo_data.sql` (10,000 students in ~3 s; audit triggers are paused during the load), then
`psql -U postgres -d sms_db -f sql/benchmark.sql` and look for `Seq Scan` vs `Index Scan` in each plan.
Known limit: the teacher's Attendance tab still lists every student on one page; for 10,000+ students a course/semester filter would be the next step.

