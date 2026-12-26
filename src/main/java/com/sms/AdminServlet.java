package com.sms;

import java.io.IOException;
import java.math.BigDecimal;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.*;
import com.sms.model.*;

@WebServlet("/admin")
public class AdminServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse res) throws ServletException, IOException {
        String tab = DB.tab(req, "overview", "students", "teachers", "exams", "payments", "results", "audit");
        req.setAttribute("tab", tab);

        switch (tab) {
            case "students":
                DB.loadUsers(req, "STUDENT");
                break;
            case "teachers":
                DB.loadUsers(req, "TEACHER");
                break;
            case "exams":
                req.setAttribute("exams", DB.query(
                    "SELECT e.id,e.name,e.fee,e.exam_date,(SELECT count(*) FROM exam_forms f WHERE f.exam_id=e.id) applied "
                  + "FROM exams e ORDER BY e.exam_date DESC"));
                break;
            case "payments":
                req.setAttribute("forms", formsQuery(0));
                req.setAttribute("stats", DB.one(
                    "SELECT (SELECT COALESCE(SUM(amount),0) FROM exam_forms WHERE status='PAID') collected,"
                  + " (SELECT COALESCE(SUM(amount),0) FROM exam_forms WHERE status='PENDING') due,"
                  + " (SELECT count(*) FROM exam_forms WHERE status='PAID') paid_count,"
                  + " (SELECT count(*) FROM exam_forms WHERE status='PENDING') pending_count"));
                break;
            case "audit":
                loadAudit(req);
                break;
            case "results":
                req.setAttribute("results", DB.hql(100,
                    "select new map(r.student.name as student, r.quiz.title as quiz, r.quiz.subject as subject, "
                  + "r.score as score, r.total as total, r.takenAt as taken_at) from Result r order by r.id desc"));
                break;
            default:
                req.setAttribute("stats", DB.one(
                    "SELECT (SELECT count(*) FROM users WHERE role='STUDENT') students,"
                  + " (SELECT count(*) FROM users WHERE role='TEACHER') teachers,"
                  + " (SELECT count(*) FROM quizzes) quizzes,"
                  + " (SELECT count(*) FROM exam_forms WHERE status='PENDING') pending,"
                  + " (SELECT COALESCE(SUM(amount),0) FROM exam_forms WHERE status='PAID') collected"));
                req.setAttribute("forms", formsQuery(6));
        }
        req.getRequestDispatcher("/WEB-INF/views/admin.jsp").forward(req, res);
    }

    private static final java.util.List<String> AUDIT_TABLES = java.util.Arrays.asList(
        "users", "subjects", "attendance", "quizzes", "questions", "results", "exams", "exam_forms", "auth");
    private static final java.util.List<String> AUDIT_ACTIONS = java.util.Arrays.asList(
        "INSERT", "UPDATE", "DELETE", "LOGIN", "LOGIN_FAILED", "LOGOUT");

    /** Audit Logs tab: last 300 rows, optional filters (values are whitelisted, then bound as parameters). */
    private void loadAudit(HttpServletRequest req) {
        String t = DB.s(req, "table"), a = DB.s(req, "act");
        if (!AUDIT_TABLES.contains(t)) t = "";
        if (!AUDIT_ACTIONS.contains(a)) a = "";
        StringBuilder sql = new StringBuilder(
            "SELECT id, changed_at, actor_name, actor_role, actor_id, ip_address, table_name, action, row_id,"
          + " CASE action"
          + "  WHEN 'UPDATE' THEN (SELECT string_agg(key || ': ' || COALESCE(old_data->>key,'null') || ' -> ' || COALESCE(value #>> '{}','null'), E'\\n') FROM jsonb_each(new_data))"
          + "  WHEN 'DELETE' THEN old_data::text"
          + "  ELSE COALESCE(new_data::text,'') END details "
          + "FROM audit_log WHERE 1=1");
        java.util.List<Object> p = new java.util.ArrayList<>();
        if (!t.isEmpty()) { sql.append(" AND table_name=?"); p.add(t); }
        if (!a.isEmpty()) { sql.append(" AND action=?"); p.add(a); }
        sql.append(" ORDER BY id DESC LIMIT 300");
        req.setAttribute("audit", DB.query(sql.toString(), p.toArray()));
        req.setAttribute("auditTables", AUDIT_TABLES);
        req.setAttribute("auditActions", AUDIT_ACTIONS);
        req.setAttribute("fTable", t);
        req.setAttribute("fAct", a);
    }

    private java.util.List<java.util.Map<String, Object>> formsQuery(int limit) {
        return DB.hql(limit,
            "select new map(f.id as id, f.student.name as student, f.exam.name as exam, f.amount as amount, "
          + "f.status as status, f.razorpayPaymentId as payment_id, f.createdAt as created_at) "
          + "from ExamForm f order by f.id desc");
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse res) throws ServletException, IOException {
        String a = req.getParameter("action");
        String tab = DB.tab(req, "overview", "students", "teachers", "exams", "payments", "results", "audit");
        String msg = "Done";
        try {
            if ("addUser".equals(a)) {
                String role = "TEACHER".equals(DB.s(req, "role")) ? "TEACHER" : "STUDENT";
                DB.addUser(req, role);
                msg = ("TEACHER".equals(role) ? "Teacher" : "Student") + " added successfully";
            } else if ("deleteUser".equals(a)) {
                DB.delete(User.class, DB.num(req.getParameter("id")), u -> !"ADMIN".equals(u.getRole()));
                msg = "User deleted";
            } else if ("addExam".equals(a)) {
                Exam exam = new Exam();
                exam.setName(DB.s(req, "name"));
                exam.setFee(new BigDecimal(DB.s(req, "fee")));
                exam.setExamDate(java.sql.Date.valueOf(DB.s(req, "examDate")));
                DB.tx(session -> { session.persist(exam); return null; });
                msg = "Exam created";
            } else if ("deleteExam".equals(a)) {
                DB.delete(Exam.class, DB.num(req.getParameter("id")), e -> true);
                msg = "Exam deleted";
            }
        } catch (IllegalArgumentException e) {
            msg = "Error: " + (e.getMessage() == null ? "invalid input" : e.getMessage());
        } catch (Exception e) {
            msg = "Error: invalid input (min fee is 1)";
        }
        DB.flash(req, msg);
        res.sendRedirect(req.getContextPath() + "/admin?tab=" + tab);
    }
}
