package com.sms;

import java.io.IOException;
import java.util.Map;
import javax.servlet.ServletException;
import javax.servlet.annotation.WebServlet;
import javax.servlet.http.*;

/** Single login page for every role. (Public registration removed - admin/teacher create accounts.) */
@WebServlet("/auth")
public class AuthServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse res) throws ServletException, IOException {
        if ("logout".equals(req.getParameter("action"))) {
            HttpSession s = req.getSession(false);
            if (s != null) {
                Map<String, Object> who = DB.user(req);
                if (who != null) DB.audit(who, "LOGOUT", req.getRemoteAddr(), String.valueOf(who.get("email")));
                s.invalidate();
            }
            res.sendRedirect(req.getContextPath() + "/auth");
            return;
        }
        Map<String, Object> u = DB.user(req);
        if (u != null) { go(req, res, u); return; }
        req.setAttribute("title", "Login");
        req.getRequestDispatcher("/WEB-INF/views/login.jsp").forward(req, res);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse res) throws ServletException, IOException {
        String email = DB.s(req, "email").toLowerCase();
        String pw = DB.s(req, "password");

        Map<String, Object> u = DB.one("SELECT id,name,email,role FROM users WHERE email=? AND password=?", email, DB.sha256(pw));
        if (u == null) {
            DB.audit(null, "LOGIN_FAILED", req.getRemoteAddr(), email);
            req.setAttribute("error", "Invalid email or password");
            req.setAttribute("email", email);
            req.getRequestDispatcher("/WEB-INF/views/login.jsp").forward(req, res);
            return;
        }
        HttpSession old = req.getSession(false);
        if (old != null) old.invalidate();             // prevent session fixation
        req.getSession(true).setAttribute("user", u);
        DB.audit(u, "LOGIN", req.getRemoteAddr(), email);
        go(req, res, u);
    }

    private void go(HttpServletRequest req, HttpServletResponse res, Map<String, Object> u) throws IOException {
        res.sendRedirect(req.getContextPath() + "/" + u.get("role").toString().toLowerCase());
    }
}
