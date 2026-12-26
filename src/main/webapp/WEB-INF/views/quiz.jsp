<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="http://java.sun.com/jsp/jstl/core" %>
<%@ taglib prefix="fn" uri="http://java.sun.com/jsp/jstl/functions" %>
<%@ include file="header.jspf" %>
<div style="max-width:780px;margin:0 auto">
  <div class="card" style="display:flex;justify-content:space-between;gap:14px;align-items:center;flex-wrap:wrap">
    <div><h3 style="font-size:20px"><c:out value="${quiz.title}"/></h3><p class="sub"><span class="badge t-violet"><c:out value="${quiz.subject}"/></span> &nbsp;${fn:length(questions)} questions &middot; one attempt only</p></div>
    <a class="btn ghost" href="${ctx}/student?tab=quizzes">Cancel</a>
  </div>
  <form method="post" action="${ctx}/student" id="quizForm" data-confirm="Submit the quiz? You can attempt it only once.">
    <input type="hidden" name="action" value="submitQuiz"><input type="hidden" name="id" value="${quiz.id}">
    <div class="quiz-bar">
      <div style="display:flex;justify-content:space-between;margin-bottom:8px;font-weight:700;font-size:13px"><span>Progress</span><span><span id="qDone">0</span> / ${fn:length(questions)} answered</span></div>
      <div class="bar"><i id="qBar"></i></div>
    </div>
    <c:forEach var="q" items="${questions}" varStatus="s">
      <div class="q-card">
        <h4><span>${s.count}</span><c:out value="${q.question}"/></h4>
        <label class="opt"><input type="radio" name="q${q.id}" value="A" required><i>A</i><c:out value="${q.opt_a}"/></label>
        <label class="opt"><input type="radio" name="q${q.id}" value="B"><i>B</i><c:out value="${q.opt_b}"/></label>
        <label class="opt"><input type="radio" name="q${q.id}" value="C"><i>C</i><c:out value="${q.opt_c}"/></label>
        <label class="opt"><input type="radio" name="q${q.id}" value="D"><i>D</i><c:out value="${q.opt_d}"/></label>
      </div>
    </c:forEach>
    <button class="green block" style="padding:14px"><svg class="ic"><use href="#i-check"/></svg>Submit quiz</button>
  </form>
</div>
<%@ include file="footer.jspf" %>
