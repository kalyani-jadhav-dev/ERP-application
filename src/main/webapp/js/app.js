(function () {
  var $ = function (s, r) { return (r || document).querySelector(s); };
  var $$ = function (s, r) { return Array.prototype.slice.call((r || document).querySelectorAll(s)); };

  /* stagger entrance */
  $$('.stagger').forEach(function (g) { Array.prototype.forEach.call(g.children, function (c, i) { c.style.setProperty('--i', i); }); });

  /* count-up numbers */
  $$('[data-count]').forEach(function (el) {
    var end = parseFloat(el.dataset.count) || 0, pre = el.dataset.prefix || '', t0 = null, dur = 900;
    var fmt = function (v) { return pre + (end % 1 ? v.toFixed(2) : Math.round(v)).toLocaleString('en-IN'); };
    el.textContent = fmt(0);
    function step(t) {
      if (!t0) t0 = t;
      var p = Math.min((t - t0) / dur, 1), e = 1 - Math.pow(1 - p, 3);
      el.textContent = fmt(end * e);
      if (p < 1) requestAnimationFrame(step);
    }
    requestAnimationFrame(step);
  });

  /* animated progress bars */
  setTimeout(function () {
    $$('[data-w]').forEach(function (el) { el.style.width = Math.max(0, Math.min(100, parseFloat(el.dataset.w) || 0)) + '%'; });
  }, 150);

  /* toasts */
  var box = $('#toasts');
  function toast(msg, err) {
    if (!box) return;
    var t = document.createElement('div');
    t.className = 'toast' + (err ? ' err' : '');
    t.innerHTML = '<svg class="ic"><use href="#i-' + (err ? 'x' : 'check') + '"/></svg><div></div>';
    t.lastChild.textContent = msg;
    box.appendChild(t);
    setTimeout(function () { t.classList.add('out'); setTimeout(function () { t.remove(); }, 320); }, 4200);
  }
  window.toast = toast;
  var flash = $('#flash');
  if (flash) toast(flash.dataset.msg, /^(error|payment verification failed|invalid)/i.test(flash.dataset.msg));

  /* modals */
  function openModal(id, trigger) {
    var m = document.getElementById(id); if (!m) return;
    if (trigger) Object.keys(trigger.dataset).forEach(function (k) {
      $$('[data-bind="' + k + '"]', m).forEach(function (n) { if ('value' in n) n.value = trigger.dataset[k]; else n.textContent = trigger.dataset[k]; });
    });
    m.classList.add('open');
    var f = $('input:not([type=hidden]),select', m); if (f) setTimeout(function () { f.focus(); }, 120);
  }
  function closeModals() { $$('.modal-back.open').forEach(function (m) { m.classList.remove('open'); }); }
  document.addEventListener('click', function (e) {
    var o = e.target.closest('[data-open]'); if (o) { e.preventDefault(); openModal(o.dataset.open, o); return; }
    if (e.target.closest('[data-close]') || e.target.classList.contains('modal-back')) closeModals();
  });
  document.addEventListener('keydown', function (e) { if (e.key === 'Escape') closeModals(); });

  /* confirm dialog for forms with data-confirm */
  var pending = null;
  document.addEventListener('submit', function (e) {
    var f = e.target;
    if (f.dataset.confirm && !f.dataset.ok) {
      e.preventDefault(); pending = f;
      $('#confirmText').textContent = f.dataset.confirm;
      openModal('confirmModal');
      return;
    }
    var b = $('button:not([type=button])', f);
    if (b && !f.hasAttribute('data-noload')) setTimeout(function () { b.classList.add('loading'); }, 0);
  }, true);
  var ok = $('#confirmOk');
  if (ok) ok.addEventListener('click', function () { if (pending) { pending.dataset.ok = '1'; closeModals(); pending.submit(); } });

  /* sidebar (mobile) */
  var side = $('#side'), scrim = $('#scrim'), burger = $('#burger');
  function toggle(open) { side.classList.toggle('open', open); scrim.classList.toggle('open', open); }
  if (burger) burger.addEventListener('click', function () { toggle(!side.classList.contains('open')); });
  if (scrim) scrim.addEventListener('click', function () { toggle(false); });

  /* live table filter */
  $$('input[data-filter]').forEach(function (inp) {
    inp.addEventListener('input', function () {
      var q = inp.value.toLowerCase();
      $$('#' + inp.dataset.filter + ' tbody tr').forEach(function (tr) { tr.style.display = tr.textContent.toLowerCase().indexOf(q) > -1 ? '' : 'none'; });
    });
  });

  /* password eye */
  $$('[data-eye]').forEach(function (b) {
    b.addEventListener('click', function () {
      var i = document.getElementById(b.dataset.eye); i.type = i.type === 'password' ? 'text' : 'password';
    });
  });

  /* demo login chips */
  $$('[data-fill]').forEach(function (b) {
    b.addEventListener('click', function () {
      var p = b.dataset.fill.split('|');
      $('#email').value = p[0]; $('#password').value = p[1];
      $('#password').focus();
    });
  });

  /* attendance roster */
  var roster = $('#roster');
  if (roster) {
    var tally = function () {
      var p = $$('input[value=P]:checked', roster).length, a = $$('input[value=A]:checked', roster).length;
      $('#cntP').textContent = p; $('#cntA').textContent = a;
    };
    roster.addEventListener('change', tally); tally();
    $$('[data-markall]').forEach(function (b) {
      b.addEventListener('click', function () {
        $$('input[value=' + b.dataset.markall + ']', roster).forEach(function (r) { r.checked = true; }); tally();
      });
    });
  }

  /* quiz progress */
  var qf = $('#quizForm');
  if (qf) {
    var total = $$('.q-card', qf).length;
    var upd = function () {
      var done = $$('.q-card', qf).filter(function (c) { return $('input:checked', c); }).length;
      $('#qDone').textContent = done; $('#qBar').style.width = (done / total * 100) + '%';
    };
    qf.addEventListener('change', upd); upd();
    $$('.q-card', qf).forEach(function (c, i) { c.style.animationDelay = (i * 60) + 'ms'; });
  }
})();
