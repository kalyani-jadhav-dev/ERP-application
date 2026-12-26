package com.sms;

import java.io.IOException;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.HashMap;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.*;
import com.sms.model.*;

@WebServlet("/teacher")
public class TeacherServlet extends HttpServlet {

    private static final String[] TABS = {"overview", "attendance", "quizzes", "students"};

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse res) throws ServletException, IOException {
        int tid = DB.uid(req);
        String tab = DB.tab(req, TABS);
        req.setAttribute("tab", tab);
        req.setAttribute("today", LocalDate.now().toString());

        List<Map<String, Object>> subjects = DB.hql(0,
            "select new map(s.id as id, s.name as name, s.code as code) from Subject s "
          + "where s.teacher.id = :tid order by s.name", "tid", tid);

        switch (tab) {
            case "attendance": {
                req.setAttribute("subjects", subjects);
                int sid = DB.num(req.getParameter("subject"));
                if (sid == 0 && !subjects.isEmpty()) sid = ((Number) subjects.get(0).get("id")).intValue();
                String date = LocalDate.now().toString();
                try { date = java.sql.Date.valueOf(DB.s(req, "date")).toString(); } catch (Exception ignore) { }
                if (DB.one("SELECT 1 FROM subjects WHERE id=? AND teacher_id=?", sid, tid) != null) {
                    req.setAttribute("subjectId", sid);
                    req.setAttribute("date", date);
                    req.setAttribute("roster", DB.query(
                        "SELECT u.id,u.name,u.email,a.status FROM users u "
                      + "LEFT JOIN attendance a ON a.student_id=u.id AND a.subject_id=? AND a.att_date=? "
                      + "WHERE u.role='STUDENT' ORDER BY u.name", sid, java.sql.Date.valueOf(date)));
                    req.setAttribute("report", DB.query(
                        "SELECT u.id,u.name,COUNT(a.id) total,"
                      + " COALESCE(SUM(CASE WHEN a.status='P' THEN 1 ELSE 0 END),0) present,"
                      + " COALESCE(ROUND(100.0*SUM(CASE WHEN a.status='P' THEN 1 ELSE 0 END)/NULLIF(COUNT(a.id),0)),0)::int pct "
                      + "FROM users u LEFT JOIN attendance a ON a.student_id=u.id AND a.subject_id=? "
                      + "WHERE u.role='STUDENT' GROUP BY u.id,u.name ORDER BY u.name", sid));
                }
                break;
            }
            case "quizzes": {
                req.setAttribute("subjects", subjects);
                req.setAttribute("quizzes", DB.query(
                    "SELECT q.id,q.title,q.subject,"
                  + " (SELECT count(*) FROM questions WHERE quiz_id=q.id) qcount,"
                  + " (SELECT count(*) FROM results WHERE quiz_id=q.id) attempts "
                  + "FROM quizzes q WHERE q.teacher_id=? ORDER BY q.id DESC", tid));
                int qid = DB.num(req.getParameter("quiz"));
                if (qid > 0) {
                    Object quiz = DB.one("SELECT id,title,subject FROM quizzes WHERE id=? AND teacher_id=?", qid, tid);
                    if (quiz != null) {
                        req.setAttribute("quiz", quiz);
                        req.setAttribute("questions", DB.hql(0,
                            "select new map(x.id as id, x.question as question, x.optA as opt_a, x.optB as opt_b, "
                          + "x.optC as opt_c, x.optD as opt_d, x.correct as correct) "
                          + "from Question x where x.quiz.id = :qid order by x.id", "qid", qid));
                        req.setAttribute("results", DB.hql(0,
                            "select new map(r.student.name as student, r.student.email as email, r.score as score, "
                          + "r.total as total, r.takenAt as taken_at) from Result r "
                          + "where r.quiz.id = :qid order by r.score desc", "qid", qid));
                    }
                }
                break;
            }
            case "students":
                DB.loadUsers(req, "STUDENT");
                break;
            default:
                req.setAttribute("subjects", subjects);
                req.setAttribute("stats", DB.one(
                    "SELECT (SELECT count(*) FROM users WHERE role='STUDENT') students,"
                  + " (SELECT count(*) FROM subjects WHERE teacher_id=?) subjects,"
                  + " (SELECT count(*) FROM quizzes WHERE teacher_id=?) quizzes,"
                  + " (SELECT count(DISTINCT a.subject_id) FROM attendance a JOIN subjects s ON s.id=a.subject_id "
                  + "   WHERE s.teacher_id=? AND a.att_date=CURRENT_DATE) marked_today", tid, tid, tid));
                req.setAttribute("recent", DB.hql(5,
                    "select new map(r.student.name as student, r.quiz.title as quiz, r.score as score, "
                  + "r.total as total, r.takenAt as taken_at) from Result r "
                  + "where r.quiz.teacher.id = :tid order by r.id desc", "tid", tid));
        }
        req.getRequestDispatcher("/WEB-INF/views/teacher.jsp").forward(req, res);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse res) throws ServletException, IOException {
        int tid = DB.uid(req);
        String a = req.getParameter("action");
        String tab = DB.tab(req, TABS);
        int qid = DB.num(req.getParameter("quizId"));
        String back = "?tab=" + tab;
        String msg = "Done";
        try {
            if ("addQuiz".equals(a)) {
                String title = DB.s(req, "title"), subject = DB.s(req, "subject");
                DB.tx(session -> {
                    Quiz quiz = new Quiz();
                    quiz.setTitle(title);
                    quiz.setSubject(subject);
                    quiz.setTeacher(session.load(User.class, tid));
                    session.persist(quiz);
                    return null;
                });
                msg = "Quiz created. Click 'Manage' to add questions.";
            } else if ("deleteQuiz".equals(a)) {
                DB.delete(Quiz.class, DB.num(req.getParameter("id")), x -> x.getTeacher().getId() == tid);
                msg = "Quiz deleted";
            } else if ("addQuestion".equals(a)) {
                boolean added = DB.tx(session -> {
                    Quiz quiz = session.get(Quiz.class, qid);
                    if (quiz == null || quiz.getTeacher().getId() != tid) return false;
                    Question x = new Question();
                    x.setQuiz(quiz);
                    x.setQuestion(DB.s(req, "question"));
                    x.setOptA(DB.s(req, "optA"));
                    x.setOptB(DB.s(req, "optB"));
                    x.setOptC(DB.s(req, "optC"));
                    x.setOptD(DB.s(req, "optD"));
                    x.setCorrect(DB.s(req, "correct"));
                    session.persist(x);
                    return true;
                });
                msg = added ? "Question added" : "Quiz not found";
            } else if ("deleteQuestion".equals(a)) {
                DB.delete(Question.class, DB.num(req.getParameter("id")), x -> x.getQuiz().getTeacher().getId() == tid);
                msg = "Question deleted";
            } else if ("addUser".equals(a)) {                    // teachers can only add students
                DB.addUser(req, "STUDENT");
                msg = "Student added successfully";
            } else if ("deleteUser".equals(a)) {
                DB.delete(User.class, DB.num(req.getParameter("id")), u -> "STUDENT".equals(u.getRole()));
                msg = "Student deleted";
            } else if ("addSubject".equals(a)) {
                String name = DB.s(req, "name");
                if (name.isEmpty()) throw new IllegalArgumentException("Subject name is required");
                String code = DB.s(req, "code").toUpperCase();
                DB.tx(session -> {
                    Subject subject = new Subject();
                    subject.setName(name);
                    subject.setCode(code);
                    subject.setTeacher(session.load(User.class, tid));
                    session.persist(subject);
                    return null;
                });
                msg = "Subject added";
            } else if ("deleteSubject".equals(a)) {
                DB.delete(Subject.class, DB.num(req.getParameter("id")), x -> x.getTeacher().getId() == tid);
                msg = "Subject deleted (its attendance records were removed too)";
            } else if ("saveAttendance".equals(a)) {
                int sid = DB.num(req.getParameter("subjectId"));
                java.sql.Date d = java.sql.Date.valueOf(DB.s(req, "date"));
                if (d.toLocalDate().isAfter(LocalDate.now()))
                    throw new IllegalArgumentException("You cannot mark attendance for a future date");
                if (DB.one("SELECT 1 FROM subjects WHERE id=? AND teacher_id=?", sid, tid) == null)
                    throw new IllegalArgumentException("Subject not found");
                msg = saveAttendance(req, sid, d);
                back = "?tab=attendance&subject=" + sid + "&date=" + d;
            }
            if (qid > 0 && "quizzes".equals(tab)) back = "?tab=quizzes&quiz=" + qid;
        } catch (IllegalArgumentException e) {
            msg = "Error: " + (e.getMessage() == null ? "invalid input" : e.getMessage());
        } catch (Exception e) {
            msg = "Error: please fill all fields correctly (or the entry already exists)";
        }
        DB.flash(req, msg);
        res.sendRedirect(req.getContextPath() + "/teacher" + back);
    }

    /** Saves Present/Absent for every student in one transaction (insert or update). */
    private String saveAttendance(HttpServletRequest req, int sid, java.sql.Date d) {
        return DB.tx(session -> {
            // attendance already saved for this subject and date: student id -> entity
            Map<Integer, Attendance> saved = new HashMap<>();
            for (Object row : session.createQuery(
                    "select a.student.id, a from Attendance a where a.subject.id = :sid and a.attDate = :d")
                    .setParameter("sid", sid).setParameter("d", d).getResultList()) {
                Object[] r = (Object[]) row;
                saved.put((Integer) r[0], (Attendance) r[1]);
            }
            int present = 0, absent = 0;
            for (Object o : session.createQuery("select u.id from User u where u.role = 'STUDENT'").getResultList()) {
                int id = (Integer) o;
                String v = req.getParameter("s" + id);
                if (v == null) continue;
                String status = "A".equals(v) ? "A" : "P";
                if ("P".equals(status)) present++; else absent++;

                Attendance row = saved.get(id);
                if (row != null) {
                    row.setStatus(status);          // dirty checking: Hibernate runs UPDATE only if it changed
                } else {
                    row = new Attendance();
                    row.setSubject(session.load(Subject.class, sid));
                    row.setStudent(session.load(User.class, id));
                    row.setAttDate(d);
                    row.setStatus(status);
                    session.persist(row);
                }
            }
            return "Attendance saved: " + present + " present, " + absent + " absent";
        });
    }
}
