package com.sms;

import java.io.IOException;
import java.util.Map;
import javax.servlet.*;
import javax.servlet.annotation.WebFilter;
import javax.servlet.http.*;

/** Role-based access: /admin -> ADMIN, /teacher -> TEACHER, /student -> STUDENT. */
@WebFilter(urlPatterns = {"/admin", "/teacher", "/student"})
public class AuthFilter implements Filter {
    @Override public void init(FilterConfig f) { }
    @Override public void destroy() { }

    @Override
    public void doFilter(ServletRequest rq, ServletResponse rs, FilterChain ch) throws IOException, ServletException {
        HttpServletRequest req = (HttpServletRequest) rq;
        HttpServletResponse res = (HttpServletResponse) rs;
        Map<String, Object> u = DB.user(req);
        String needed = req.getServletPath().substring(1).toUpperCase();
        if (u == null || !needed.equals(u.get("role"))) {
            res.sendRedirect(req.getContextPath() + "/auth");
            return;
        }
        res.setHeader("Cache-Control", "no-store");
        DB.setActor(DB.uid(req), req.getRemoteAddr());          // audit triggers record this user
        try { ch.doFilter(rq, rs); } finally { DB.clearActor(); }
    }
}
