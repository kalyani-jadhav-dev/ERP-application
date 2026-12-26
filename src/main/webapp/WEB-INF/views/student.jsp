<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="http://java.sun.com/jsp/jstl/core" %>
<%@ taglib prefix="fn" uri="http://java.sun.com/jsp/jstl/functions" %>
<%@ taglib prefix="fmt" uri="http://java.sun.com/jsp/jstl/fmt" %>
<%@ include file="header.jspf" %>

<c:choose>

<%-- ================= OVERVIEW ================= --%>
<c:when test="${tab == 'overview'}">
  <div class="grid stagger">
    <div class="stat ${stats.att_pct >= 75 ? 't-green' : (stats.att_pct >= 50 ? 't-amber' : 't-rose')}"><div class="ico"><svg class="ic"><use href="#i-calendar"/></svg></div><div><b><span data-count="${stats.att_pct}">0</span>%</b><span>Overall attendance</span></div></div>
    <div class="stat t-brand"><div class="ico"><svg class="ic"><use href="#i-help"/></svg></div><div><b data-count="${stats.quizzes_open}">0</b><span>Quizzes to attempt</span></div></div>
    <div class="stat t-teal"><div class="ico"><svg class="ic"><use href="#i-check-sq"/></svg></div><div><b data-count="${stats.quizzes_done}">0</b><span>Quizzes completed</span></div></div>
    <div class="stat t-amber"><div class="ico"><svg class="ic"><use href="#i-card"/></svg></div><div><b data-count="${stats.pay_pending}">0</b><span>Payments pending</span></div></div>
  </div>
  <div class="split even">
    <div class="card">
      <div class="card-head"><h3>Attendance by subject</h3><a class="btn soft sm" href="${ctx}/student?tab=attendance">Details</a></div>
      <c:choose>
        <c:when test="${empty subjAtt}"><div class="empty"><svg class="ic"><use href="#i-calendar"/></svg><b>No subjects yet</b></div></c:when>
        <c:otherwise><c:forEach var="s" items="${subjAtt}">
          <div style="margin-bottom:16px" class="${s.pct >= 75 ? 't-green' : (s.pct >= 50 ? 't-amber' : 't-rose')}">
            <div style="display:flex;justify-content:space-between;margin-bottom:6px"><b><c:out value="${s.name}"/></b><small class="muted">${s.present}/${s.total}</small></div>
            <div class="pbar"><div class="bar"><i data-w="${s.pct}"></i></div><span class="pct">${s.pct}%</span></div></div>
        </c:forEach></c:otherwise>
      </c:choose>
    </div>
    <div>
      <div class="card">
        <div class="card-head"><h3>Quizzes waiting for you</h3><a class="btn soft sm" href="${ctx}/student?tab=quizzes">All quizzes</a></div>
        <c:choose>
          <c:when test="${empty openQuizzes}"><div class="empty"><svg class="ic"><use href="#i-check-sq"/></svg><b>All caught up</b>No pending quizzes.</div></c:when>
          <c:otherwise><div class="list"><c:forEach var="q" items="${openQuizzes}">
            <a class="item" style="text-decoration:none;color:inherit" href="${ctx}/student?action=quiz&id=${q.id}">
              <div class="avatar av-${q.id % 5}"><svg class="ic"><use href="#i-help"/></svg></div>
              <div class="grow"><b><c:out value="${q.title}"/></b><small><c:out value="${q.subject}"/></small></div><span class="badge t-brand">Start</span></a>
          </c:forEach></div></c:otherwise>
        </c:choose>
      </div>
      <div class="card">
        <div class="card-head"><h3>Upcoming exams</h3><a class="btn soft sm" href="${ctx}/student?tab=exams">Exam form</a></div>
        <c:choose>
          <c:when test="${empty exams}"><div class="empty"><svg class="ic"><use href="#i-file"/></svg><b>No exams announced</b></div></c:when>
          <c:otherwise><div class="list"><c:forEach var="e" items="${exams}" end="2">
            <div class="item"><div class="grow"><b><c:out value="${e.name}"/></b><small><fmt:formatDate value="${e.exam_date}" pattern="dd MMM yyyy"/> &middot; &#8377;${e.fee}</small></div>
              <span class="badge ${empty e.form_status ? 'warn' : e.form_status}">${empty e.form_status ? 'Not applied' : e.form_status}</span></div>
          </c:forEach></div></c:otherwise>
        </c:choose>
      </div>
    </div>
  </div>
</c:when>

<%-- ================= QUIZZES ================= --%>
<c:when test="${tab == 'quizzes'}">
  <c:choose>
    <c:when test="${empty quizzes}"><div class="card"><div class="empty"><svg class="ic"><use href="#i-help"/></svg><b>No quizzes yet</b>Your teachers haven't published any quiz.</div></div></c:when>
    <c:otherwise>
    <div class="grid cols-3 stagger">
      <c:forEach var="q" items="${quizzes}">
        <div class="card hover" style="margin:0;display:flex;flex-direction:column;gap:14px">
          <div style="display:flex;justify-content:space-between;align-items:center"><span class="badge t-violet"><c:out value="${q.subject}"/></span><small class="muted">${q.qcount} questions</small></div>
          <div><h3><c:out value="${q.title}"/></h3><p class="sub">by <c:out value="${q.teacher}"/></p></div>
          <div style="margin-top:auto">
          <c:choose>
            <c:when test="${not empty q.score}">
              <c:set var="p" value="${q.score * 100 / q.total}"/>
              <div class="pbar ${p >= 60 ? 't-green' : (p >= 35 ? 't-amber' : 't-rose')}"><div class="bar"><i data-w="${p}"></i></div><span class="pct">${q.score}/${q.total}</span></div>
            </c:when>
            <c:when test="${q.qcount > 0}"><a class="btn block" href="${ctx}/student?action=quiz&id=${q.id}">Start quiz</a></c:when>
            <c:otherwise><span class="muted">No questions yet</span></c:otherwise>
          </c:choose></div>
        </div>
      </c:forEach>
    </div></c:otherwise>
  </c:choose>
</c:when>

<%-- ================= EXAM FORM ================= --%>
<c:when test="${tab == 'exams'}">
  <c:choose>
    <c:when test="${empty exams}"><div class="card"><div class="empty"><svg class="ic"><use href="#i-file"/></svg><b>No exams announced yet</b>Check back later.</div></div></c:when>
    <c:otherwise>
    <div class="grid cols-3 stagger">
      <c:forEach var="e" items="${exams}">
        <div class="card hover" style="margin:0;display:flex;flex-direction:column;gap:14px">
          <div class="avatar t-teal" style="border-radius:14px;width:46px;height:46px"><svg class="ic"><use href="#i-file"/></svg></div>
          <div><h3><c:out value="${e.name}"/></h3>
            <p class="sub"><fmt:formatDate value="${e.exam_date}" pattern="EEE, dd MMM yyyy"/></p></div>
          <div style="font-size:22px;font-weight:800">&#8377;${e.fee}</div>
          <div style="margin-top:auto">
            <c:choose>
              <c:when test="${empty e.form_status}">
                <button class="block" type="button" data-noload data-open="applyModal" data-exam-id="${e.id}" data-exam-name="<c:out value='${e.name}'/>">Fill exam form</button>
              </c:when>
              <c:when test="${e.form_status == 'PAID'}"><span class="badge PAID">Form submitted &middot; Paid</span></c:when>
              <c:otherwise><a class="btn green block" href="${ctx}/student?tab=payments">Submitted &middot; Pay now</a></c:otherwise>
            </c:choose>
          </div>
        </div>
      </c:forEach>
    </div></c:otherwise>
  </c:choose>

  <div class="modal-back" id="applyModal">
    <div class="modal">
      <h3>Exam form</h3><p class="sub" data-bind="examName"></p>
      <form method="post" action="${ctx}/student" class="form-stack" style="margin-top:16px">
        <input type="hidden" name="action" value="apply"><input type="hidden" name="examId" data-bind="examId">
        <div class="field"><label>Full name</label><input name="fullName" value="<c:out value='${profile.name}'/>" required></div>
        <div class="form-grid">
          <div class="field"><label>Mobile (10 digits)</label><input name="phone" value="<c:out value='${profile.phone}'/>" pattern="[0-9]{10}" maxlength="10" required></div>
          <div class="field"><label>Semester</label><select name="semester"><c:forEach begin="1" end="8" var="i"><option ${profile.semester == i ? 'selected' : ''}>${i}</option></c:forEach></select></div>
        </div>
        <div class="field"><label>Course</label><input name="course" value="<c:out value='${profile.course}'/>" placeholder="e.g. B.Tech CE" required></div>
        <div class="actions"><button type="button" class="ghost" data-close data-noload>Cancel</button><button class="green">Submit form</button></div>
      </form>
    </div>
  </div>
</c:when>

<%-- ================= PAYMENTS ================= --%>
<c:when test="${tab == 'payments'}">
  <div class="grid stagger">
    <div class="stat t-green"><div class="ico"><svg class="ic"><use href="#i-check"/></svg></div><div><b data-count="${sums.paid}" data-prefix="&#8377;">0</b><span>Paid</span></div></div>
    <div class="stat t-amber"><div class="ico"><svg class="ic"><use href="#i-card"/></svg></div><div><b data-count="${sums.due}" data-prefix="&#8377;">0</b><span>Due</span></div></div>
  </div>
  <div class="card">
    <div class="card-head"><h3>My exam forms &amp; payments</h3></div>
    <c:choose>
      <c:when test="${empty forms}"><div class="empty"><svg class="ic"><use href="#i-card"/></svg><b>No exam forms yet</b><a href="${ctx}/student?tab=exams">Fill an exam form</a> to pay the fee.</div></c:when>
      <c:otherwise><div class="table-wrap"><table>
        <thead><tr><th>Exam</th><th>Exam date</th><th>Amount</th><th>Status</th><th>Payment ID</th><th></th></tr></thead>
        <tbody><c:forEach var="f" items="${forms}">
          <tr><td><b><c:out value="${f.exam}"/></b></td><td><fmt:formatDate value="${f.exam_date}" pattern="dd MMM yyyy"/></td>
            <td>&#8377;${f.amount}</td><td><span class="badge ${f.status}">${f.status}</span></td>
            <td class="muted"><c:out value="${empty f.payment_id ? '-' : f.payment_id}"/></td>
            <td style="text-align:right"><c:if test="${f.status == 'PENDING'}"><button class="green sm" type="button" data-noload onclick="pay(${f.id}, this)">Pay with Razorpay</button></c:if></td></tr>
        </c:forEach></tbody></table></div></c:otherwise>
    </c:choose>
  </div>

  <form id="verifyForm" method="post" action="${ctx}/student" data-noload>
    <input type="hidden" name="action" value="verify"><input type="hidden" name="formId" id="v_form">
    <input type="hidden" name="razorpay_order_id" id="v_order"><input type="hidden" name="razorpay_payment_id" id="v_pay">
    <input type="hidden" name="razorpay_signature" id="v_sig">
  </form>
  <script src="https://checkout.razorpay.com/v1/checkout.js"></script>
  <script>
  function pay(formId, btn) {
    btn.classList.add('loading');
    function done() { btn.classList.remove('loading'); }
    fetch('${ctx}/student', {
      method: 'POST',
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: 'action=createOrder&formId=' + formId
    }).then(function (r) { return r.json(); }).then(function (d) {
      if (d.error) { done(); toast(d.error, true); return; }
      var rzp = new Razorpay({
        key: d.key, amount: d.amount, currency: 'INR', order_id: d.orderId,
        name: 'Student Management System', description: 'Exam Fee',
        theme: {color: '#5468ff'},
        modal: {ondismiss: done},
        handler: function (r) {
          document.getElementById('v_form').value = formId;
          document.getElementById('v_order').value = r.razorpay_order_id;
          document.getElementById('v_pay').value = r.razorpay_payment_id;
          document.getElementById('v_sig').value = r.razorpay_signature;
          document.getElementById('verifyForm').submit();
        }
      });
      rzp.open();
    }).catch(function () { done(); toast('Could not start payment. Try again.', true); });
  }
  </script>
</c:when>

<%-- ================= ATTENDANCE ================= --%>
<c:when test="${tab == 'attendance'}">
  <div class="grid stagger">
    <div class="stat ${overall.pct >= 75 ? 't-green' : (overall.pct >= 50 ? 't-amber' : 't-rose')}"><div class="ico"><svg class="ic"><use href="#i-calendar"/></svg></div><div><b><span data-count="${overall.pct}">0</span>%</b><span>Overall attendance</span></div></div>
    <div class="stat t-teal"><div class="ico"><svg class="ic"><use href="#i-check"/></svg></div><div><b data-count="${overall.present}">0</b><span>Classes attended</span></div></div>
    <div class="stat t-brand"><div class="ico"><svg class="ic"><use href="#i-book"/></svg></div><div><b data-count="${overall.total}">0</b><span>Total classes</span></div></div>
  </div>
  <c:choose>
    <c:when test="${empty subjAtt}"><div class="card"><div class="empty"><svg class="ic"><use href="#i-book"/></svg><b>No subjects yet</b>Attendance will appear once your teachers add subjects.</div></div></c:when>
    <c:otherwise>
      <h3 style="margin:6px 0 14px">Subject-wise attendance</h3>
      <div class="grid cols-3 stagger">
        <c:forEach var="s" items="${subjAtt}">
          <a class="card hover sub-card ${s.id == subjectId ? 'active' : ''} ${s.pct >= 75 ? 't-green' : (s.pct >= 50 ? 't-amber' : 't-rose')}" style="margin:0" href="${ctx}/student?tab=attendance&subject=${s.id}">
            <div style="display:flex;justify-content:space-between;align-items:start;margin-bottom:14px">
              <div><h3><c:out value="${s.name}"/></h3><p class="sub"><c:out value="${s.teacher}"/><c:if test="${not empty s.code}"> &middot; <c:out value="${s.code}"/></c:if></p></div>
              <span class="badge">${s.pct >= 75 ? 'Good' : (s.pct >= 50 ? 'Low' : 'Critical')}</span></div>
            <div class="pbar"><div class="bar"><i data-w="${s.pct}"></i></div><span class="pct">${s.pct}%</span></div>
            <p class="sub" style="margin-top:8px">${s.present} present of ${s.total} classes</p>
          </a>
        </c:forEach>
      </div>
      <div class="card" style="margin-top:20px">
        <div class="card-head"><div><h3>Daily log</h3><p class="sub">Last 60 classes of the selected subject</p></div></div>
        <c:choose>
          <c:when test="${empty attLog}"><div class="empty"><svg class="ic"><use href="#i-calendar"/></svg><b>No records yet</b>Your teacher hasn't marked attendance for this subject.</div></c:when>
          <c:otherwise><div class="log">
            <c:forEach var="a" items="${attLog}" varStatus="st">
              <div class="dot ${a.status == 'P' ? 't-green' : 't-rose'}" style="animation-delay:${st.index * 25}ms" title="${a.status == 'P' ? 'Present' : 'Absent'}">
                <fmt:formatDate value="${a.att_date}" pattern="dd"/><small><fmt:formatDate value="${a.att_date}" pattern="MMM"/></small>${a.status}</div>
            </c:forEach></div>
            <p class="sub" style="margin-top:14px"><span class="badge ok">P</span> Present &nbsp; <span class="badge bad">A</span> Absent</p></c:otherwise>
        </c:choose>
      </div>
    </c:otherwise>
  </c:choose>
</c:when>

<%-- ================= PROFILE ================= --%>
<c:when test="${tab == 'profile'}">
  <div class="split">
    <div class="card">
      <div class="profile-hero">
        <div class="avatar lg av-${profile.id % 5}"><c:out value="${fn:toUpperCase(fn:substring(profile.name,0,1))}"/></div>
        <div><h3 style="font-size:20px"><c:out value="${profile.name}"/></h3><span class="badge STUDENT">Student</span></div>
      </div>
      <div class="kv">
        <div><span>Email</span><b><c:out value="${profile.email}"/></b></div>
        <div><span>Mobile</span><b><c:out value="${empty profile.phone ? '-' : profile.phone}"/></b></div>
        <div><span>Course</span><b><c:out value="${empty profile.course ? '-' : profile.course}"/></b></div>
        <div><span>Semester</span><b><c:out value="${empty profile.semester ? '-' : profile.semester}"/></b></div>
        <div><span>Member since</span><b><fmt:formatDate value="${profile.created_at}" pattern="dd MMM yyyy"/></b></div>
      </div>
    </div>
    <div>
      <div class="card">
        <div class="card-head"><div><h3>Edit profile</h3><p class="sub">Email can only be changed by the admin.</p></div></div>
        <form method="post" action="${ctx}/student" class="form-stack">
          <input type="hidden" name="action" value="updateProfile">
          <div class="form-grid">
            <div class="field"><label>Full name</label><input name="name" value="<c:out value='${profile.name}'/>" required></div>
            <div class="field"><label>Mobile</label><input name="phone" value="<c:out value='${profile.phone}'/>" pattern="[0-9]{10}" maxlength="10" placeholder="10 digits"></div>
            <div class="field"><label>Course</label><input name="course" value="<c:out value='${profile.course}'/>" placeholder="B.Tech CE"></div>
            <div class="field"><label>Semester</label><select name="semester"><option value="">-</option><c:forEach begin="1" end="8" var="i"><option ${profile.semester == i ? 'selected' : ''}>${i}</option></c:forEach></select></div>
          </div>
          <div><button>Save changes</button></div>
        </form>
      </div>
      <div class="card">
        <div class="card-head"><h3>Change password</h3></div>
        <form method="post" action="${ctx}/student" class="form-stack">
          <input type="hidden" name="action" value="changePassword">
          <div class="field"><label>Current password</label><input type="password" name="current" required></div>
          <div class="form-grid">
            <div class="field"><label>New password</label><input type="password" name="newPassword" minlength="6" required></div>
            <div class="field"><label>Confirm new password</label><input type="password" name="confirm" minlength="6" required></div>
          </div>
          <div><button class="soft">Update password</button></div>
        </form>
      </div>
    </div>
  </div>
</c:when>

</c:choose>
<%@ include file="footer.jspf" %>
