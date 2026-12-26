<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="http://java.sun.com/jsp/jstl/core" %>
<%@ taglib prefix="fn" uri="http://java.sun.com/jsp/jstl/functions" %>
<%@ taglib prefix="fmt" uri="http://java.sun.com/jsp/jstl/fmt" %>
<%@ include file="header.jspf" %>

<c:choose>

<%-- ================= OVERVIEW ================= --%>
<c:when test="${tab == 'overview'}">
  <div class="grid stagger">
    <div class="stat t-brand"><div class="ico"><svg class="ic"><use href="#i-users"/></svg></div><div><b data-count="${stats.students}">0</b><span>Students</span></div></div>
    <div class="stat t-violet"><div class="ico"><svg class="ic"><use href="#i-briefcase"/></svg></div><div><b data-count="${stats.teachers}">0</b><span>Teachers</span></div></div>
    <div class="stat t-teal"><div class="ico"><svg class="ic"><use href="#i-help"/></svg></div><div><b data-count="${stats.quizzes}">0</b><span>Quizzes</span></div></div>
    <div class="stat t-green"><div class="ico"><svg class="ic"><use href="#i-card"/></svg></div><div><b data-count="${stats.collected}" data-prefix="&#8377;">0</b><span>Fees collected</span></div></div>
  </div>
  <div class="split even">
    <div class="card">
      <div class="card-head"><h3>Recent exam forms</h3><a class="btn soft sm" href="${ctx}/admin?tab=payments">View all</a></div>
      <c:choose>
        <c:when test="${empty forms}"><div class="empty"><svg class="ic"><use href="#i-file"/></svg><b>No exam forms yet</b>Forms will appear here once students apply.</div></c:when>
        <c:otherwise><div class="list">
          <c:forEach var="f" items="${forms}">
            <div class="item"><div class="avatar av-${f.id % 5}"><c:out value="${fn:toUpperCase(fn:substring(f.student,0,1))}"/></div>
              <div class="grow"><b><c:out value="${f.student}"/></b><small><c:out value="${f.exam}"/> &middot; &#8377;${f.amount}</small></div>
              <span class="badge ${f.status}">${f.status}</span></div>
          </c:forEach></div></c:otherwise>
      </c:choose>
    </div>
    <div class="card">
      <div class="card-head"><h3>Quick actions</h3></div>
      <div class="quick">
        <a class="item" href="${ctx}/admin?tab=students"><div class="avatar t-brand"><svg class="ic"><use href="#i-user-plus"/></svg></div><div class="grow"><b>Add a student</b><small>Create a student login</small></div></a>
        <a class="item" href="${ctx}/admin?tab=teachers"><div class="avatar t-violet"><svg class="ic"><use href="#i-briefcase"/></svg></div><div class="grow"><b>Add a teacher</b><small>Create a teacher login</small></div></a>
        <a class="item" href="${ctx}/admin?tab=exams"><div class="avatar t-teal"><svg class="ic"><use href="#i-file"/></svg></div><div class="grow"><b>Create exam form</b><small>Set exam name, fee and date</small></div></a>
      </div>
      <c:if test="${stats.pending > 0}"><p class="sub" style="margin-top:16px"><span class="badge PENDING">${stats.pending} pending</span> payment(s) waiting for students.</p></c:if>
    </div>
  </div>
</c:when>

<%-- ================= STUDENTS / TEACHERS ================= --%>
<c:when test="${tab == 'students'}">
  <c:set var="panelRole" value="STUDENT"/><c:set var="panelTarget" value="admin"/><c:set var="panelTab" value="students"/>
  <%@ include file="userpanel.jspf" %>
</c:when>
<c:when test="${tab == 'teachers'}">
  <c:set var="panelRole" value="TEACHER"/><c:set var="panelTarget" value="admin"/><c:set var="panelTab" value="teachers"/>
  <%@ include file="userpanel.jspf" %>
</c:when>

<%-- ================= EXAM FORMS ================= --%>
<c:when test="${tab == 'exams'}">
  <div class="split">
    <div class="card">
      <div class="card-head"><div><h3>Create exam form</h3><p class="sub">Students will see it and fill the form.</p></div></div>
      <form method="post" action="${ctx}/admin" class="form-stack">
        <input type="hidden" name="action" value="addExam"><input type="hidden" name="tab" value="exams">
        <div class="field"><label>Exam name</label><input name="name" placeholder="Semester 5 - Final Exam" required></div>
        <div class="form-grid">
          <div class="field"><label>Fee (&#8377;)</label><input type="number" name="fee" min="1" step="0.01" placeholder="500" required></div>
          <div class="field"><label>Exam date</label><input type="date" name="examDate" required></div>
        </div>
        <button><svg class="ic"><use href="#i-plus"/></svg>Create exam</button>
      </form>
    </div>
    <div class="card">
      <div class="card-head"><div><h3>All exams</h3><p class="sub">${fn:length(exams)} exam(s)</p></div></div>
      <c:choose>
        <c:when test="${empty exams}"><div class="empty"><svg class="ic"><use href="#i-file"/></svg><b>No exams yet</b>Create your first exam form.</div></c:when>
        <c:otherwise><div class="list">
          <c:forEach var="e" items="${exams}">
            <div class="item">
              <div class="avatar t-teal"><svg class="ic"><use href="#i-file"/></svg></div>
              <div class="grow"><b><c:out value="${e.name}"/></b><small><fmt:formatDate value="${e.exam_date}" pattern="dd MMM yyyy"/> &middot; &#8377;${e.fee} &middot; ${e.applied} applied</small></div>
              <form method="post" action="${ctx}/admin" class="inline" data-confirm="Delete this exam? All submitted forms for it will be removed.">
                <input type="hidden" name="action" value="deleteExam"><input type="hidden" name="id" value="${e.id}"><input type="hidden" name="tab" value="exams">
                <button class="danger sm" data-noload><svg class="ic"><use href="#i-trash"/></svg></button></form>
            </div>
          </c:forEach></div></c:otherwise>
      </c:choose>
    </div>
  </div>
</c:when>

<%-- ================= PAYMENTS ================= --%>
<c:when test="${tab == 'payments'}">
  <div class="grid stagger">
    <div class="stat t-green"><div class="ico"><svg class="ic"><use href="#i-check"/></svg></div><div><b data-count="${stats.collected}" data-prefix="&#8377;">0</b><span>Collected (${stats.paid_count} paid)</span></div></div>
    <div class="stat t-amber"><div class="ico"><svg class="ic"><use href="#i-card"/></svg></div><div><b data-count="${stats.due}" data-prefix="&#8377;">0</b><span>Pending (${stats.pending_count} forms)</span></div></div>
  </div>
  <div class="card">
    <div class="card-head"><h3>Exam forms &amp; payments</h3><div class="search"><svg class="ic"><use href="#i-search"/></svg><input type="search" placeholder="Search..." data-filter="payTable"></div></div>
    <c:choose>
      <c:when test="${empty forms}"><div class="empty"><svg class="ic"><use href="#i-card"/></svg><b>Nothing here yet</b>Submitted exam forms will show up here.</div></c:when>
      <c:otherwise><div class="table-wrap"><table id="payTable">
        <thead><tr><th>Student</th><th>Exam</th><th>Amount</th><th>Status</th><th>Razorpay payment ID</th><th>Date</th></tr></thead>
        <tbody><c:forEach var="f" items="${forms}">
          <tr><td><div class="who"><div class="avatar av-${f.id % 5}"><c:out value="${fn:toUpperCase(fn:substring(f.student,0,1))}"/></div><b><c:out value="${f.student}"/></b></div></td>
            <td><c:out value="${f.exam}"/></td><td>&#8377;${f.amount}</td><td><span class="badge ${f.status}">${f.status}</span></td>
            <td class="muted"><c:out value="${empty f.payment_id ? '-' : f.payment_id}"/></td>
            <td><fmt:formatDate value="${f.created_at}" pattern="dd MMM yyyy"/></td></tr>
        </c:forEach></tbody></table></div></c:otherwise>
    </c:choose>
  </div>
</c:when>

<%-- ================= QUIZ RESULTS ================= --%>
<c:when test="${tab == 'results'}">
  <div class="card">
    <div class="card-head"><h3>Recent quiz results</h3><div class="search"><svg class="ic"><use href="#i-search"/></svg><input type="search" placeholder="Search..." data-filter="resTable"></div></div>
    <c:choose>
      <c:when test="${empty results}"><div class="empty"><svg class="ic"><use href="#i-chart"/></svg><b>No results yet</b>Results appear when students submit quizzes.</div></c:when>
      <c:otherwise><div class="table-wrap"><table id="resTable">
        <thead><tr><th>Student</th><th>Quiz</th><th style="width:240px">Score</th><th>Date</th></tr></thead>
        <tbody><c:forEach var="r" items="${results}">
          <c:set var="p" value="${r.score * 100 / r.total}"/>
          <tr><td><b><c:out value="${r.student}"/></b></td>
            <td><c:out value="${r.quiz}"/> <span class="badge"><c:out value="${r.subject}"/></span></td>
            <td><div class="pbar ${p >= 60 ? 't-green' : (p >= 35 ? 't-amber' : 't-rose')}"><div class="bar"><i data-w="${p}"></i></div><span class="pct">${r.score}/${r.total}</span></div></td>
            <td><fmt:formatDate value="${r.taken_at}" pattern="dd MMM yyyy"/></td></tr>
        </c:forEach></tbody></table></div></c:otherwise>
    </c:choose>
  </div>
</c:when>

<%-- ================= AUDIT LOGS ================= --%>
<c:when test="${tab == 'audit'}">
  <div class="card">
    <div class="card-head">
      <div><h3>Audit log</h3><p class="sub">Last 300 database changes and logins. Entries cannot be edited or deleted.</p></div>
      <div class="search"><svg class="ic"><use href="#i-search"/></svg><input type="search" placeholder="Search..." data-filter="auditTable"></div>
    </div>
    <form method="get" action="${ctx}/admin" class="audit-filter">
      <input type="hidden" name="tab" value="audit">
      <select name="table"><option value="">All tables</option>
        <c:forEach var="t" items="${auditTables}"><option value="${t}" ${t == fTable ? 'selected' : ''}>${t}</option></c:forEach></select>
      <select name="act"><option value="">All actions</option>
        <c:forEach var="x" items="${auditActions}"><option value="${x}" ${x == fAct ? 'selected' : ''}>${x}</option></c:forEach></select>
      <button class="sm">Filter</button>
    </form>
    <c:choose>
      <c:when test="${empty audit}"><div class="empty"><svg class="ic"><use href="#i-shield"/></svg><b>No audit entries</b>Changes will appear here as users work.</div></c:when>
      <c:otherwise><div class="table-wrap"><table id="auditTable">
        <thead><tr><th>Time</th><th>User</th><th>Table</th><th>Action</th><th>Row</th><th>Details (changed values)</th><th>IP</th></tr></thead>
        <tbody><c:forEach var="r" items="${audit}">
          <tr>
            <td style="white-space:nowrap"><fmt:formatDate value="${r.changed_at}" pattern="dd MMM yyyy, HH:mm:ss"/></td>
            <td><c:choose>
              <c:when test="${empty r.actor_id}"><small>system / anonymous</small></c:when>
              <c:otherwise><b><c:out value="${empty r.actor_name ? 'user deleted' : r.actor_name}"/></b> <span class="badge ${r.actor_role}"><c:out value="${r.actor_role}"/></span></c:otherwise>
            </c:choose></td>
            <td><c:out value="${r.table_name}"/></td>
            <td><span class="badge ${r.action == 'INSERT' || r.action == 'LOGIN' ? 'ok' : (r.action == 'UPDATE' ? 'warn' : (r.action == 'DELETE' || r.action == 'LOGIN_FAILED' ? 'bad' : ''))}"><c:out value="${r.action}"/></span></td>
            <td><c:out value="${r.row_id}"/></td>
            <td><div class="audit-details"><c:out value="${r.details}"/></div></td>
            <td><c:out value="${r.ip_address}"/></td>
          </tr>
        </c:forEach></tbody></table></div></c:otherwise>
    </c:choose>
  </div>
</c:when>

</c:choose>
<%@ include file="footer.jspf" %>
