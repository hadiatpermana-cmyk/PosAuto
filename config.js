// Memuat konfigurasi Supabase milik pembeli. Harus dimuat sebelum kode yang memakai window.APP_CONFIG.
(function () {
  var KEY = 'app_sb_config', cfg = null;
  try {
    // 1) Link dari admin: index.html#cfg=...
    var m = location.hash.match(/cfg=([^&]+)/);
    if (m) {
      var c = JSON.parse(decodeURIComponent(escape(atob(m[1]))));
      if (c.url && c.key) { localStorage.setItem(KEY, JSON.stringify(c)); history.replaceState(null, '', location.pathname + location.search); }
    }
    // 2) Tersimpan di browser ini
    cfg = JSON.parse(localStorage.getItem(KEY) || 'null');
  } catch (e) {}
  // 3) Environment Variables Vercel lewat /api/config
  if (!cfg || !cfg.url || !cfg.key) {
    try {
      var x = new XMLHttpRequest(); x.open('GET', '/api/config', false); x.send();
      if (x.status === 200) { var e = JSON.parse(x.responseText); if (e.url && e.key) cfg = e; }
    } catch (e) {}
  }
  var onSetup = /setup\.html$/.test(location.pathname);
  if ((!cfg || !cfg.url || !cfg.key) && !onSetup) { location.replace('setup.html'); cfg = { url: 'https://invalid.local', key: 'x' }; }
  window.APP_CONFIG = cfg || { url: '', key: '' };
  window.APP_CONFIG_KEY = KEY;
})();
