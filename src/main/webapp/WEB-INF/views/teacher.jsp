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
    <div class="stat t-violet"><div class="ico"><svg class="ic"><use href="#i-book"/></svg></div><div><b data-count="${stats.subjects}">0</b><span>My subjects</span></div></div>
    <div class="stat t-teal"><div class="ico"><svg class="ic"><use href="#i-help"/></svg></div><div><b data-count="${stats.quizzes}">0</b><span>My quizzes</span></div></div>
    <div class="stat t-green"><div class="ico"><svg class="ic"><use href="#i-check-sq"/></svg></div><div><b>${stats.marked_today} / ${stats.subjects}</b><span>Attendance marked today</span></div></div>
  </div>
  <div class="split even">
    <div class="card">
      <div class="card-head"><h3>Mark today's attendance</h3></div>
      <c:choose>
        <c:when test="${empty subjects}"><div class="empty"><svg class="ic"><use href="#i-book"/></svg><b>No subjects yet</b><a href="${ctx}/teacher?tab=attendance">Add your first subject</a></div></c:when>
        <c:otherwise><div class="list">
          <c:forEach var="s" items="${subjects}">
            <a class="item" href="${ctx}/teacher?tab=attendance&subject=${s.id}" style="text-decoration:none;color:inherit">
              <div class="avatar av-${s.id % 5}"><svg class="ic"><use href="#i-check-sq"/></svg></div>
              <div class="grow"><b><c:out value="${s.name}"/></b><small><c:out value="${empty s.code ? 'Subject' : s.code}"/></small></div>
              <span class="badge t-brand">Mark</span></a>
          </c:forEach></div></c:otherwise>
      </c:choose>
    </div>
    <div class="card">
      <div class="card-head"><h3>Latest quiz attempts</h3><a class="btn soft sm" href="${ctx}/teacher?tab=quizzes">My quizzes</a></div>
      <c:choose>
        <c:when test="${empty recent}"><div class="empty"><svg class="ic"><use href="#i-chart"/></svg><b>No attempts yet</b>Students' scores will show up here.</div></c:when>
        <c:otherwise><div class="list">
          <c:forEach var="r" items="${recent}">
            <div class="item"><div class="avatar av-${r.score % 5}"><c:out value="${fn:toUpperCase(fn:substring(r.student,0,1))}"/></div>
              <div class="grow"><b><c:out value="${r.student}"/></b><small><c:out value="${r.quiz}"/></small></div>
              <span class="badge ok">${r.score}/${r.total}</span></div>
          </c:forEach></div></c:otherwise>
      </c:choose>
    </div>
  </div>
</c:when>

<%-- ================= ATTENDANCE ================= --%>
<c:when test="${tab == 'attendance'}">
  <div class="card">
    <div class="card-head"><div><h3>My subjects</h3><p class="sub">Pick a subject below to mark attendance.</p></div></div>
    <div class="chips" style="margin-bottom:16px">
      <c:forEach var="s" items="${subjects}">
        <span class="chip"><a href="${ctx}/teacher?tab=attendance&subject=${s.id}" style="color:inherit;text-decoration:none"><c:out value="${s.name}"/><c:if test="${not empty s.code}"> (<c:out value="${s.code}"/>)</c:if></a>
          <form method="post" action="${ctx}/teacher" data-confirm="Delete subject '${fn:escapeXml(s.name)}' and all its attendance records?">
            <input type="hidden" name="action" value="deleteSubject"><input type="hidden" name="id" value="${s.id}"><input type="hidden" name="tab" value="attendance">
            <button data-noload aria-label="Delete subject"><svg class="ic"><use href="#i-x"/></svg></button></form></span>
      </c:forEach>
      <c:if test="${empty subjects}"><span class="muted">No subjects yet - add one below.</span></c:if>
    </div>
    <form method="post" action="${ctx}/teacher" class="form-grid" style="align-items:end">
      <input type="hidden" name="action" value="addSubject"><input type="hidden" name="tab" value="attendance">
      <div class="field"><label>New subject</label><input name="name" placeholder="e.g. Java Programming" required></div>
      <div class="field"><label>Code (optional)</label><input name="code" placeholder="JAVA" maxlength="20"></div>
      <div><button><svg class="ic"><use href="#i-plus"/></svg>Add subject</button></div>
    </form>
  </div>

  <c:if test="${not empty subjectId}">
    <div class="card">
      <form method="get" action="${ctx}/teacher" class="form-grid" style="align-items:end">
        <input type="hidden" name="tab" value="attendance">
        <div class="field"><label>Subject</label>
          <select name="subject" onchange="this.form.submit()">
            <c:forEach var="s" items="${subjects}"><option value="${s.id}" ${s.id == subjectId ? 'selected' : ''}><c:out value="${s.name}"/></option></c:forEach>
          </select></div>
        <div class="field"><label>Date</label><input type="date" name="date" value="${date}" max="${today}" onchange="this.form.submit()"></div>
      </form>
    </div>

    <fmt:parseDate value="${date}" pattern="yyyy-MM-dd" var="dateObj"/>
    <div class="split wide">
      <div class="card">
        <div class="card-head">
          <div><h3>Roster &middot; <fmt:formatDate value="${dateObj}" pattern="dd MMM yyyy"/></h3>
            <div class="tally" style="margin-top:8px"><span class="badge ok">Present <b id="cntP">0</b></span><span class="badge bad">Absent <b id="cntA">0</b></span></div></div>
          <div class="chips"><button type="button" class="soft sm" data-markall="P" data-noload>All present</button><button type="button" class="ghost sm" data-markall="A" data-noload>All absent</button></div>
        </div>
        <c:choose>
          <c:when test="${empty roster}"><div class="empty"><svg class="ic"><use href="#i-users"/></svg><b>No students yet</b><a href="${ctx}/teacher?tab=students">Add students first</a></div></c:when>
          <c:otherwise>
          <form method="post" action="${ctx}/teacher" id="roster">
            <input type="hidden" name="action" value="saveAttendance"><input type="hidden" name="tab" value="attendance">
            <input type="hidden" name="subjectId" value="${subjectId}"><input type="hidden" name="date" value="${date}">
            <c:forEach var="r" items="${roster}">
              <div class="roster-row">
                <div class="avatar av-${r.id % 5}"><c:out value="${fn:toUpperCase(fn:substring(r.name,0,1))}"/></div>
                <div class="grow"><b><c:out value="${r.name}"/></b><div class="muted" style="font-size:12.5px"><c:out value="${r.email}"/></div></div>
                <div class="seg">
                  <input type="radio" id="p${r.id}" name="s${r.id}" value="P" ${r.status == 'A' ? '' : 'checked'}><label for="p${r.id}" class="p">Present</label>
                  <input type="radio" id="a${r.id}" name="s${r.id}" value="A" ${r.status == 'A' ? 'checked' : ''}><label for="a${r.id}" class="a">Absent</label>
                </div>
              </div>
            </c:forEach>
            <button class="green block" style="margin-top:18px"><svg class="ic"><use href="#i-check"/></svg>Save attendance</button>
          </form>
          </c:otherwise>
        </c:choose>
      </div>

      <div class="card">
        <div class="card-head"><h3>Subject report</h3></div>
        <c:forEach var="r" items="${report}">
          <div style="margin-bottom:16px" class="${r.pct >= 75 ? 't-green' : (r.pct >= 50 ? 't-amber' : 't-rose')}">
            <div style="display:flex;justify-content:space-between;margin-bottom:6px"><b><c:out value="${r.name}"/></b><small class="muted">${r.present}/${r.total} classes</small></div>
            <div class="pbar"><div class="bar"><i data-w="${r.pct}"></i></div><span class="pct">${r.pct}%</span></div>
          </div>
        </c:forEach>
      </div>
    </div>
  </c:if>
</c:when>

<%-- ================= QUIZZES ================= --%>
<c:when test="${tab == 'quizzes'}">
  <div class="split">
    <div>
      <div class="card">
        <div class="card-head"><div><h3>Create quiz</h3><p class="sub">Then add questions with "Manage".</p></div></div>
        <form method="post" action="${ctx}/teacher" class="form-stack">
          <input type="hidden" name="action" value="addQuiz"><input type="hidden" name="tab" value="quizzes">
          <div class="field"><label>Quiz title</label><input name="title" placeholder="Unit 1 Test" required></div>
          <div class="field"><label>Subject</label><input name="subject" list="subjList" placeholder="Pick or type" required>
            <datalist id="subjList"><c:forEach var="s" items="${subjects}"><option value="<c:out value='${s.name}'/>"></c:forEach></datalist></div>
          <button><svg class="ic"><use href="#i-plus"/></svg>Create quiz</button>
        </form>
      </div>
      <div class="card">
        <div class="card-head"><h3>My quizzes</h3></div>
        <c:choose>
          <c:when test="${empty quizzes}"><div class="empty"><svg class="ic"><use href="#i-help"/></svg><b>No quizzes yet</b>Create your first quiz above.</div></c:when>
          <c:otherwise><div class="list">
            <c:forEach var="q" items="${quizzes}">
              <div class="item ${not empty quiz and quiz.id == q.id ? 'active' : ''}">
                <div class="grow"><b><c:out value="${q.title}"/></b><small><c:out value="${q.subject}"/> &middot; ${q.qcount} Qs &middot; ${q.attempts} attempts</small></div>
                <a class="btn soft sm" href="${ctx}/teacher?tab=quizzes&quiz=${q.id}">Manage</a>
                <form method="post" action="${ctx}/teacher" class="inline" data-confirm="Delete this quiz with all its questions and results?">
                  <input type="hidden" name="action" value="deleteQuiz"><input type="hidden" name="id" value="${q.id}"><input type="hidden" name="tab" value="quizzes">
                  <button class="danger sm" data-noload aria-label="Delete quiz"><svg class="ic"><use href="#i-trash"/></svg></button></form>
              </div>
            </c:forEach></div></c:otherwise>
        </c:choose>
      </div>
    </div>

    <div>
      <c:choose>
      <c:when test="${not empty quiz}">
        <div class="card">
          <div class="card-head"><div><h3>Questions: <c:out value="${quiz.title}"/></h3><p class="sub">${fn:length(questions)} question(s)</p></div></div>
          <c:if test="${empty questions}"><div class="empty"><svg class="ic"><use href="#i-help"/></svg><b>No questions yet</b>Add the first one below.</div></c:if>
          <div class="list" style="margin-bottom:20px">
            <c:forEach var="q" items="${questions}" varStatus="s">
              <div class="item" style="align-items:flex-start">
                <div class="grow"><b>${s.count}. <c:out value="${q.question}"/></b>
                  <div class="q-view">
                    <span class="opt-pill ${q.correct == 'A' ? 'right' : ''}">A) <c:out value="${q.opt_a}"/></span>
                    <span class="opt-pill ${q.correct == 'B' ? 'right' : ''}">B) <c:out value="${q.opt_b}"/></span>
                    <span class="opt-pill ${q.correct == 'C' ? 'right' : ''}">C) <c:out value="${q.opt_c}"/></span>
                    <span class="opt-pill ${q.correct == 'D' ? 'right' : ''}">D) <c:out value="${q.opt_d}"/></span>
                  </div></div>
                <form method="post" action="${ctx}/teacher" class="inline" data-confirm="Delete this question?">
                  <input type="hidden" name="action" value="deleteQuestion"><input type="hidden" name="id" value="${q.id}">
                  <input type="hidden" name="quizId" value="${quiz.id}"><input type="hidden" name="tab" value="quizzes">
                  <button class="danger sm" data-noload aria-label="Delete question"><svg class="ic"><use href="#i-trash"/></svg></button></form>
              </div>
            </c:forEach>
          </div>
          <h4 style="margin-bottom:12px">Add question</h4>
          <form method="post" action="${ctx}/teacher" class="form-stack">
            <input type="hidden" name="action" value="addQuestion"><input type="hidden" name="quizId" value="${quiz.id}"><input type="hidden" name="tab" value="quizzes">
            <div class="field"><textarea name="question" rows="2" placeholder="Type the question" required></textarea></div>
            <div class="form-grid">
              <input name="optA" placeholder="Option A" required><input name="optB" placeholder="Option B" required>
              <input name="optC" placeholder="Option C" required><input name="optD" placeholder="Option D" required>
            </div>
            <div class="form-grid" style="align-items:end">
              <div class="field"><label>Correct answer</label><select name="correct"><option value="A">A</option><option value="B">B</option><option value="C">C</option><option value="D">D</option></select></div>
              <div><button class="green"><svg class="ic"><use href="#i-plus"/></svg>Add question</button></div>
            </div>
          </form>
        </div>

        <div class="card">
          <div class="card-head"><h3>Student results</h3></div>
          <c:choose>
            <c:when test="${empty results}"><div class="empty"><svg class="ic"><use href="#i-chart"/></svg><b>No attempts yet</b></div></c:when>
            <c:otherwise><div class="table-wrap"><table>
              <thead><tr><th>Student</th><th>Score</th><th>Date</th></tr></thead>
              <tbody><c:forEach var="r" items="${results}">
                <tr><td><b><c:out value="${r.student}"/></b><br><small class="muted"><c:out value="${r.email}"/></small></td>
                  <td><span class="badge ok">${r.score} / ${r.total}</span></td><td><fmt:formatDate value="${r.taken_at}" pattern="dd MMM yyyy"/></td></tr>
              </c:forEach></tbody></table></div></c:otherwise>
          </c:choose>
        </div>
      </c:when>
      <c:otherwise>
        <div class="card"><div class="empty"><svg class="ic"><use href="#i-help"/></svg><b>Select a quiz</b>Click "Manage" on a quiz to add questions and see results.</div></div>
      </c:otherwise>
      </c:choose>
    </div>
  </div>
</c:when>

<%-- ================= STUDENTS ================= --%>
<c:when test="${tab == 'students'}">
  <c:set var="panelRole" value="STUDENT"/><c:set var="panelTarget" value="teacher"/><c:set var="panelTab" value="students"/>
  <%@ include file="userpanel.jspf" %>
</c:when>

</c:choose>
<%@ include file="footer.jspf" %>
