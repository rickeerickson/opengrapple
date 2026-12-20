/* Prototype helper: offline simulation, dialogs, and form fill. No network use. */
(function () {
  'use strict';
  var KEY = 'grapple-offline';
  var params = new URLSearchParams(window.location.search);
  var stored = false;
  try { stored = window.localStorage.getItem(KEY) === '1'; } catch (e) { stored = false; }
  var offline = stored;
  if (params.get('offline') === '1') { offline = true; }
  if (params.get('offline') === '0') { offline = false; }
  try { window.localStorage.setItem(KEY, offline ? '1' : '0'); } catch (e) { /* ignore */ }

  function ready(fn) {
    if (document.readyState !== 'loading') { fn(); } else { document.addEventListener('DOMContentLoaded', fn); }
  }

  ready(function () {
    var toggle = document.getElementById('offline-toggle');
    if (toggle) {
      toggle.checked = offline;
      toggle.addEventListener('change', function () {
        var url = new URL(window.location.href);
        url.searchParams.set('offline', toggle.checked ? '1' : '0');
        window.location.href = url.toString();
      });
    }

    if (offline) {
      document.body.classList.add('is-offline');
      var banner = document.createElement('div');
      banner.id = 'offline-banner';
      banner.setAttribute('role', 'status');
      banner.innerHTML = 'Offline. <span>Showing the last known state, synced at 10:12. Approvals, stops, and goal starts are off.</span>';
      document.body.insertBefore(banner, document.body.firstChild);

      Array.prototype.forEach.call(document.querySelectorAll('.action'), function (el) {
        if (el.tagName === 'BUTTON') {
          el.disabled = true;
        } else {
          el.setAttribute('aria-disabled', 'true');
          el.addEventListener('click', function (ev) { ev.preventDefault(); });
        }
      });
      Array.prototype.forEach.call(document.querySelectorAll('form'), function (f) {
        f.addEventListener('submit', function (ev) { ev.preventDefault(); });
      });
    }

    var flag = offline ? '1' : '0';
    /* Carry the flag, on or off, in links, so the mode survives where localStorage is not shared between files. */
    Array.prototype.forEach.call(document.querySelectorAll('a[href]'), function (a) {
      var href = a.getAttribute('href');
      if (!href || href.charAt(0) === '#' || /^[a-z][a-z0-9+.-]*:/i.test(href)) { return; }
      var hash = '';
      var i = href.indexOf('#');
      if (i >= 0) { hash = href.slice(i); href = href.slice(0, i); }
      if (href.indexOf('offline=') >= 0) { return; }
      a.setAttribute('href', href + (href.indexOf('?') >= 0 ? '&' : '?') + 'offline=' + flag + hash);
    });
    Array.prototype.forEach.call(document.querySelectorAll('form[method="get"]'), function (f) {
      var h = document.createElement('input');
      h.type = 'hidden'; h.name = 'offline'; h.value = flag;
      f.appendChild(h);
    });

    Array.prototype.forEach.call(document.querySelectorAll('[data-open-dialog]'), function (btn) {
      btn.addEventListener('click', function () {
        var open = document.querySelector('dialog[open]');
        if (open) { open.close(); }
        var d = document.getElementById(btn.getAttribute('data-open-dialog'));
        if (d && d.showModal) { d.showModal(); }
      });
    });
    Array.prototype.forEach.call(document.querySelectorAll('[data-close-dialog]'), function (btn) {
      btn.addEventListener('click', function () {
        var d = btn.closest('dialog');
        if (d) { d.close(); }
      });
    });

    /* Narrow-scope choice feeds the passkey dialog link and the result page. */
    var scopeRadios = document.querySelectorAll('input[name="scope"]');
    var narrowGo = document.getElementById('narrow-go');
    if (scopeRadios.length && narrowGo) {
      var update = function () {
        var v = 'node';
        Array.prototype.forEach.call(scopeRadios, function (r) { if (r.checked) { v = r.value; } });
        var base = narrowGo.getAttribute('data-base');
        narrowGo.setAttribute('href', base + '?scope=' + v + '&offline=' + (offline ? '1' : '0'));
        /* The passkey sheet names the exact scope being signed. */
        var sheetScope = document.getElementById('narrow-sheet-scope');
        if (sheetScope) {
          sheetScope.textContent = v === '30m'
            ? 'node_v5bn6e and its future children, for 30 minutes'
            : 'node_v5bn6e only, not its future children';
        }
      };
      Array.prototype.forEach.call(scopeRadios, function (r) { r.addEventListener('change', update); });
      update();
    }
    var scopeOut = document.getElementById('scope-out');
    if (scopeOut && params.get('scope') === '30m') {
      scopeOut.textContent = 'node_v5bn6e and its future children, for 30 minutes';
      var note = document.getElementById('scope-note');
      if (note) { note.textContent = 'Its future children get the grant too, until 30 minutes after 10:13.'; }
    }

    /* Template buttons fill the task box. */
    Array.prototype.forEach.call(document.querySelectorAll('[data-fill]'), function (btn) {
      btn.addEventListener('click', function () {
        var t = document.getElementById('task');
        if (t) { t.value = btn.getAttribute('data-fill'); t.focus(); }
      });
    });
    var taskOut = document.getElementById('task-out');
    if (taskOut && params.get('task')) { taskOut.textContent = params.get('task'); }
  });
})();
