(function() {
  var oc = { log: console.log, error: console.error, warn: console.warn, info: console.info, debug: console.debug };
  var oe = window.onerror;
  var or = window.onunhandledrejection;
  var hooked = false;
  var onErr = null;
  var onRej = null;
  var q = [];
  var timer = null;
  var flushing = false;
  function fmt(a) {
    var parts = Array.prototype.map.call(a, function(v) {
      if (typeof v === 'string') return v;
      if (v instanceof Error) return v.stack || v.message || String(v);
      try { return JSON.stringify(v); } catch(e) { return String(v); }
    });
    if (parts.length && typeof parts[0] === 'string' && parts[0].indexOf('%c') !== -1) {
      parts[0] = parts[0].replace(/%c/g, '');
      parts = parts.filter(function(p, i) { return i === 0 || typeof a[i] !== 'string' || !/^color:|^font-|^background:|^padding:|^border:|^margin:/.test(p); });
    }
    return parts.join(' ').replace(/\s+/g, ' ').trim();
  }
  function flush(beacon) {
    if (!q.length) return;
    var batch = q.splice(0, q.length);
    var body = JSON.stringify({ type: 'console_batch', logs: batch });
    if (beacon && navigator.sendBeacon) {
      try { if (navigator.sendBeacon('/api/console/log', new Blob([body], { type: 'application/json' }))) return; } catch(e) {}
      q = batch.concat(q);
      return;
    }
    if (flushing) { q = batch.concat(q); return; }
    flushing = true;
    fetch('/api/console/log', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: body,
      keepalive: true
    }).catch(function() {
      if (q.length < 500) q = batch.concat(q);
    }).finally(function() { flushing = false; if (q.length) schedule(50); });
  }
  function schedule(ms) {
    if (timer) return;
    timer = setTimeout(function() { timer = null; flush(); }, ms);
  }
  function stk() {
    try {
      var s = (new Error()).stack;
      if (!s) return [];
      return String(s).split('\n').slice(1).map(function(line) {
        line = String(line).trim();
        var m = line.match(/^at\s+(?:(.*?)\s+\()?(.*?):(\d+):(\d+)\)?$/) || line.match(/^(.*?)@(.*?):(\d+):(\d+)$/);
        if (!m) return null;
        var fn = (m[1] || '<anon>').trim();
        if (!fn || fn === 'stk' || fn === 'st' || fn === 'console.log' || fn === 'console.error' || fn === 'console.warn' || fn === 'console.info' || fn === 'console.debug') return null;
        var url = m[2] || '';
        if (url.indexOf('/api/console/log') !== -1) return null;
        return { function: fn, url: url, line: parseInt(m[3], 10) || 0, column: parseInt(m[4], 10) || 0 };
      }).filter(Boolean).slice(0, 12);
    } catch (e) { return []; }
  }
  function st(l, a) {
    q.push({ type: 'console', level: l, message: fmt(a), source: 'browser', timestamp: new Date().toISOString(), stack: stk() });
    if (q.length >= 20 || l === 'error') { if (timer) { clearTimeout(timer); timer = null; } flush(); }
    else schedule(150);
  }
  function hook() {
    if (hooked) return;
    hooked = true;
    console.log = function() { oc.log.apply(console, arguments); st('log', arguments); };
    console.error = function() { oc.error.apply(console, arguments); st('error', arguments); };
    console.warn = function() { oc.warn.apply(console, arguments); st('warn', arguments); };
    console.info = function() { oc.info.apply(console, arguments); st('info', arguments); };
    console.debug = function() { oc.debug.apply(console, arguments); st('debug', arguments); };
    onErr = function(e) {
      var msg = e && e.message ? e.message : String(e);
      if (e && e.error && e.error.stack) msg = e.error.stack;
      else if (e && e.filename) msg = msg + ' at ' + e.filename + ':' + e.lineno + ':' + e.colno;
      st('error', [msg]);
    };
    onRej = function(e) {
      var r = e && e.reason;
      st('error', ['Unhandled rejection: ' + (r && (r.stack || r.message) ? (r.stack || r.message) : String(r))]);
    };
    window.addEventListener('error', onErr);
    window.addEventListener('unhandledrejection', onRej);
  }
  function unhook() {
    if (!hooked) return;
    hooked = false;
    flush();
    console.log = oc.log;
    console.error = oc.error;
    console.warn = oc.warn;
    console.info = oc.info;
    console.debug = oc.debug;
    if (onErr) window.removeEventListener('error', onErr);
    if (onRej) window.removeEventListener('unhandledrejection', onRej);
    onErr = null;
    onRej = null;
  }
  function check() {
    fetch('/api/cdp/status')
      .then(function(r) { return r.json(); })
      .then(function(j) { if (j && j.connected) unhook(); else hook(); })
      .catch(function() { hook(); });
  }
  document.addEventListener('visibilitychange', function() { if (document.visibilityState === 'hidden') flush(true); });
  window.addEventListener('pagehide', function() { flush(true); });
  if (window.__P5_CDP_ACTIVE) unhook(); else hook();
  setInterval(check, 3000);
})();
