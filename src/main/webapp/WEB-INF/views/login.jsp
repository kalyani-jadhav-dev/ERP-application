<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="http://java.sun.com/jsp/jstl/core" %>
<%@ include file="header.jspf" %>
<div class="auth">
  <section class="auth-art">
    <div class="blob b1"></div><div class="blob b2"></div><div class="blob b3"></div>
    <div class="art-inner">
      <div class="logo" style="width:52px;height:52px;border-radius:16px"><svg class="ic" style="width:26px;height:26px"><use href="#i-cap"/></svg></div>
      <h2>Everything your campus needs, in one place.</h2>
      <p>Attendance, quizzes, exam forms and fee payments - simple for admins, teachers and students.</p>
      <div class="feat t-brand"><div class="ico"><svg class="ic"><use href="#i-check-sq"/></svg></div><div><b>Daily attendance</b><span>Mark in seconds, track subject-wise</span></div></div>
      <div class="feat t-violet"><div class="ico"><svg class="ic"><use href="#i-help"/></svg></div><div><b>Online quizzes</b><span>Create, attempt and auto-grade</span></div></div>
      <div class="feat t-teal"><div class="ico"><svg class="ic"><use href="#i-file"/></svg></div><div><b>Exam forms</b><span>Fill the form online and track status</span></div></div>
      <div class="feat t-amber"><div class="ico"><svg class="ic"><use href="#i-card"/></svg></div><div><b>Secure payments</b><span>Pay exam fees with Razorpay</span></div></div>
    </div>
  </section>

  <section class="auth-form">
    <div class="auth-card">
      <h1>Welcome back</h1>
      <p class="sub" style="margin-bottom:24px">Sign in with the email and password given by your college.</p>
      <c:if test="${not empty error}"><div class="alert err"><c:out value="${error}"/></div></c:if>
      <form method="post" action="${ctx}/auth" class="form-stack">
        <input type="hidden" name="action" value="login">
        <div class="field"><label for="email">Email</label>
          <div class="input-icon"><svg class="ic"><use href="#i-mail"/></svg>
            <input id="email" type="email" name="email" placeholder="you@college.com" value="<c:out value='${email}'/>" required autofocus></div></div>
        <div class="field"><label for="password">Password</label>
          <div class="input-icon"><svg class="ic"><use href="#i-lock"/></svg>
            <input id="password" type="password" name="password" placeholder="Your password" required>
            <button type="button" class="eye" data-eye="password" data-noload aria-label="Show password"><svg class="ic"><use href="#i-eye"/></svg></button></div></div>
        <button class="block">Sign in</button>
      </form>
      <div class="demo">
        <p>Demo accounts - tap to fill:</p>
        <div class="row">
          <button type="button" class="soft sm" data-fill="admin@sms.com|admin123" data-noload>Admin</button>
          <button type="button" class="soft sm" data-fill="teacher@sms.com|teacher123" data-noload>Teacher</button>
          <button type="button" class="soft sm" data-fill="student@sms.com|student123" data-noload>Student</button>
        </div>
      </div>
    </div>
  </section>
</div>
<%@ include file="footer.jspf" %>
