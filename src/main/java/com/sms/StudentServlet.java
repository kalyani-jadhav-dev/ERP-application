package com.sms;

import java.io.IOException;
import java.math.BigDecimal;
import java.util.List;
import java.util.Map;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.*;
import com.sms.model.*;

@WebServlet("/student")
public class StudentServlet extends HttpServlet {

    private static final String[] TABS = {"overview", "quizzes", "exams", "payments", "attendance", "profile"};

    private static final String SUBJECT_ATT =
        "SELECT s.id, s.name, s.code, t.name teacher, COUNT(a.id) total,"
      + " COALESCE(SUM(CASE WHEN a.status='P' THEN 1 ELSE 0 END),0) present,"
      + " COALESCE(ROUND(100.0*SUM(CASE WHEN a.status='P' THEN 1 ELSE 0 END)/NULLIF(COUNT(a.id),0)),0)::int pct "
      + "FROM subjects s JOIN users t ON t.id=s.teacher_id "
      + "LEFT JOIN attendance a ON a.subject_id=s.id AND a.student_id=? "
      + "GROUP BY s.id,s.name,s.code,t.name ORDER BY s.name";

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse res) throws ServletException, IOException {
        int uid = DB.uid(req);
        String ctx = req.getContextPath();

        if ("quiz".equals(req.getParameter("action"))) {          // open a quiz
            int id = DB.num(req.getParameter("id"));
            Map<String, Object> quiz = DB.one("SELECT id,title,subject FROM quizzes WHERE id=?", id);
            if (quiz == null || DB.one("SELECT 1 FROM results WHERE quiz_id=? AND student_id=?", id, uid) != null) {
                DB.flash(req, "Quiz not available or already attempted");
                res.sendRedirect(ctx + "/student?tab=quizzes");
                return;
            }
            List<Map<String, Object>> qs = DB.query(
                "SELECT id,question,opt_a,opt_b,opt_c,opt_d FROM questions WHERE quiz_id=? ORDER BY id", id);
            if (qs.isEmpty()) {
                DB.flash(req, "This quiz has no questions yet");
                res.sendRedirect(ctx + "/student?tab=quizzes");
                return;
            }
            req.setAttribute("quiz", quiz);
            req.setAttribute("questions", qs);
            req.setAttribute("tab", "quizzes");
            req.getRequestDispatcher("/WEB-INF/views/quiz.jsp").forward(req, res);
            return;
        }

        String tab = DB.tab(req, TABS);
        req.setAttribute("tab", tab);

        switch (tab) {
            case "quizzes":
                req.setAttribute("quizzes", DB.query(
                    "SELECT q.id,q.title,q.subject,t.name teacher,"
                  + " (SELECT count(*) FROM questions WHERE quiz_id=q.id) qcount, r.score, r.total "
                  + "FROM quizzes q JOIN users t ON t.id=q.teacher_id "
                  + "LEFT JOIN results r ON r.quiz_id=q.id AND r.student_id=? ORDER BY q.id DESC", uid));
                break;
            case "exams":
                req.setAttribute("exams", examsQuery(uid));
                req.setAttribute("profile", profile(uid));
                break;
            case "payments":
                req.setAttribute("forms", DB.hql(0,
                    "select new map(f.id as id, f.exam.name as exam, f.exam.examDate as exam_date, f.amount as amount, "
                  + "f.status as status, f.razorpayPaymentId as payment_id, f.createdAt as created_at) "
                  + "from ExamForm f where f.student.id = :uid order by f.id desc", "uid", uid));
                req.setAttribute("sums", DB.one(
                    "SELECT COALESCE(SUM(CASE WHEN status='PAID' THEN amount END),0) paid,"
                  + " COALESCE(SUM(CASE WHEN status='PENDING' THEN amount END),0) due FROM exam_forms WHERE student_id=?", uid));
                break;
            case "attendance": {
                List<Map<String, Object>> subj = DB.query(SUBJECT_ATT, uid);
                req.setAttribute("subjAtt", subj);
                int sid = DB.num(req.getParameter("subject"));
                if (sid == 0 && !subj.isEmpty()) sid = ((Number) subj.get(0).get("id")).intValue();
                req.setAttribute("subjectId", sid);
                req.setAttribute("attLog", DB.hql(60,
                    "select new map(a.attDate as att_date, a.status as status) from Attendance a "
                  + "where a.student.id = :uid and a.subject.id = :sid order by a.attDate desc", "uid", uid, "sid", sid));
                req.setAttribute("overall", DB.one(
                    "SELECT COUNT(*) total, COALESCE(SUM(CASE WHEN status='P' THEN 1 ELSE 0 END),0) present,"
                  + " COALESCE(ROUND(100.0*SUM(CASE WHEN status='P' THEN 1 ELSE 0 END)/NULLIF(COUNT(*),0)),0)::int pct "
                  + "FROM attendance WHERE student_id=?", uid));
                break;
            }
            case "profile":
                req.setAttribute("profile", profile(uid));
                break;
            default:
                req.setAttribute("stats", DB.one(
                    "SELECT (SELECT count(*) FROM results WHERE student_id=?) quizzes_done,"
                  + " (SELECT count(*) FROM quizzes q WHERE EXISTS (SELECT 1 FROM questions WHERE quiz_id=q.id)"
                  + "   AND NOT EXISTS (SELECT 1 FROM results WHERE quiz_id=q.id AND student_id=?)) quizzes_open,"
                  + " (SELECT count(*) FROM exam_forms WHERE student_id=? AND status='PENDING') pay_pending,"
                  + " (SELECT COALESCE(ROUND(100.0*SUM(CASE WHEN status='P' THEN 1 ELSE 0 END)/NULLIF(COUNT(*),0)),0)::int "
                  + "   FROM attendance WHERE student_id=?) att_pct", uid, uid, uid, uid));
                req.setAttribute("subjAtt", DB.query(SUBJECT_ATT, uid));
                req.setAttribute("openQuizzes", DB.query(
                    "SELECT q.id,q.title,q.subject FROM quizzes q WHERE EXISTS (SELECT 1 FROM questions WHERE quiz_id=q.id) "
                  + "AND NOT EXISTS (SELECT 1 FROM results WHERE quiz_id=q.id AND student_id=?) ORDER BY q.id DESC LIMIT 4", uid));
                req.setAttribute("exams", examsQuery(uid));
        }
        req.getRequestDispatcher("/WEB-INF/views/student.jsp").forward(req, res);
    }

    private List<Map<String, Object>> examsQuery(int uid) {
        return DB.query(
            "SELECT e.id,e.name,e.fee,e.exam_date, f.status form_status FROM exams e "
          + "LEFT JOIN exam_forms f ON f.exam_id=e.id AND f.student_id=? ORDER BY e.exam_date", uid);
    }

    private Map<String, Object> profile(int uid) {
        return DB.one("SELECT id,name,email,role,phone,course,semester,created_at FROM users WHERE id=?", uid);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse res) throws ServletException, IOException {
        int uid = DB.uid(req);
        String a = req.getParameter("action");
        String ctx = req.getContextPath();

        if ("createOrder".equals(a)) { createOrder(req, res, uid); return; }

        String back = "quizzes";
        String msg = "Done";
        try {
            if ("submitQuiz".equals(a)) {
                int id = DB.num(req.getParameter("id"));
                msg = DB.tx(session -> {
                    List<?> qs = session.createQuery("from Question q where q.quiz.id = :id")
                            .setParameter("id", id).getResultList();
                    if (qs.isEmpty()) return "Quiz not found";
                    int score = 0;
                    for (Object o : qs) {
                        Question q = (Question) o;
                        if (q.getCorrect().equals(req.getParameter("q" + q.getId()))) score++;
                    }
                    Result r = new Result();
                    r.setQuiz(session.load(Quiz.class, id));
                    r.setStudent(session.load(User.class, uid));
                    r.setScore(score);
                    r.setTotal(qs.size());
                    try { session.persist(r); }          // UNIQUE(quiz_id, student_id) allows one attempt
                    catch (RuntimeException dup) { throw new IllegalArgumentException("You have already attempted this quiz"); }
                    return "Quiz submitted! Your score: " + score + " / " + qs.size();
                });
            } else if ("apply".equals(a)) {
                back = "payments";
                String phone = DB.s(req, "phone");
                if (!phone.matches("[0-9]{10}")) throw new IllegalArgumentException("Mobile number must be 10 digits");
                int examId = DB.num(req.getParameter("examId"));
                boolean applied = DB.tx(session -> {
                    Exam exam = session.get(Exam.class, examId);
                    if (exam == null) return false;
                    ExamForm form = new ExamForm();
                    form.setStudent(session.load(User.class, uid));
                    form.setExam(exam);
                    form.setFullName(DB.s(req, "fullName"));
                    form.setPhone(phone);
                    form.setCourse(DB.s(req, "course"));
                    form.setSemester(DB.s(req, "semester"));
                    form.setAmount(exam.getFee());          // the fee comes from the database, not the browser
                    form.setStatus("PENDING");
                    session.persist(form);
                    return true;
                });
                msg = applied ? "Exam form submitted. Please pay the fee to confirm." : "Exam not found";
            } else if ("verify".equals(a)) {
                back = "payments";
                Map<String, Object> f = DB.one("SELECT razorpay_order_id FROM exam_forms WHERE id=? AND student_id=?",
                    DB.num(req.getParameter("formId")), uid);
                String order = DB.s(req, "razorpay_order_id"), pay = DB.s(req, "razorpay_payment_id");
                if (f != null && order.equals(f.get("razorpay_order_id"))
                        && DB.verify(order, pay, DB.s(req, "razorpay_signature"))) {
                    int formId = DB.num(req.getParameter("formId"));
                    DB.tx(session -> {
                        ExamForm form = session.get(ExamForm.class, formId);
                        form.setStatus("PAID");
                        form.setRazorpayPaymentId(pay);
                        return null;
                    });
                    msg = "Payment successful! Payment ID: " + pay;
                } else {
                    msg = "Payment verification failed. If money was deducted, contact admin.";
                }
            } else if ("updateProfile".equals(a)) {
                back = "profile";
                String name = DB.s(req, "name"), phone = DB.s(req, "phone");
                if (name.isEmpty()) throw new IllegalArgumentException("Name cannot be empty");
                if (!phone.isEmpty() && !phone.matches("[0-9]{10}")) throw new IllegalArgumentException("Mobile number must be 10 digits");
                DB.tx(session -> {
                    User u = session.get(User.class, uid);
                    u.setName(name);
                    u.setPhone(phone.isEmpty() ? null : phone);
                    u.setCourse(DB.s(req, "course").isEmpty() ? null : DB.s(req, "course"));
                    u.setSemester(DB.s(req, "semester").isEmpty() ? null : DB.s(req, "semester"));
                    return null;
                });
                DB.user(req).put("name", name);                 // refresh name shown in the sidebar
                msg = "Profile updated";
            } else if ("changePassword".equals(a)) {
                back = "profile";
                String np = DB.s(req, "newPassword");
                if (DB.one("SELECT 1 FROM users WHERE id=? AND password=?", uid, DB.sha256(DB.s(req, "current"))) == null)
                    throw new IllegalArgumentException("Current password is wrong");
                if (np.length() < 6) throw new IllegalArgumentException("New password must be at least 6 characters");
                if (!np.equals(DB.s(req, "confirm"))) throw new IllegalArgumentException("Passwords do not match");
                DB.tx(session -> { session.get(User.class, uid).setPassword(DB.sha256(np)); return null; });
                msg = "Password changed";
            }
        } catch (IllegalArgumentException e) {
            msg = "Error: " + (e.getMessage() == null ? "invalid input" : e.getMessage());
        } catch (Exception e) {
            msg = "Error: please check your input or you already applied";
        }
        DB.flash(req, msg);
        res.sendRedirect(ctx + "/student?tab=" + back);
    }

    /** AJAX: creates Razorpay order and returns JSON for checkout.js */
    private void createOrder(HttpServletRequest req, HttpServletResponse res, int uid) throws IOException {
        res.setContentType("application/json;charset=UTF-8");
        int formId = DB.num(req.getParameter("formId"));
        Map<String, Object> f = DB.one("SELECT amount,status FROM exam_forms WHERE id=? AND student_id=?", formId, uid);
        if (f == null || "PAID".equals(f.get("status"))) {
            res.setStatus(400);
            res.getWriter().write("{\"error\":\"Form not found or already paid\"}");
            return;
        }
        try {
            long paise = ((BigDecimal) f.get("amount")).movePointRight(2).longValue();
            String orderId = DB.createOrder(paise, "form_" + formId);
            DB.tx(session -> { session.get(ExamForm.class, formId).setRazorpayOrderId(orderId); return null; });
            res.getWriter().write("{\"orderId\":\"" + orderId + "\",\"amount\":" + paise + ",\"key\":\"" + DB.RZP_KEY + "\"}");
        } catch (Exception e) {
            String m = String.valueOf(e.getMessage()).replace("\\", "/").replace("\"", "'").replaceAll("[\\r\\n]+", " ");
            res.setStatus(500);
            res.getWriter().write("{\"error\":\"" + m + "\"}");
        }
    }
}
