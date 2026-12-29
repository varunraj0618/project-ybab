/* Little Bean for iPhone: stands in for the pieces of Claude's page runtime that the Little Bean page uses,
   so the page's own files run unchanged. Storage goes to the app (which syncs it), questions go to the
   on-device model, and connectors are not offered. */
(() => {
  'use strict';
  const boot = window.__LB_BOOT || {};
  const send = msg => { try { window.webkit.messageHandlers.lb.postMessage(msg); } catch (e) {} };
  const clone = v => (v == null ? v : JSON.parse(JSON.stringify(v)));

  /* The page's Nunito font, from the app itself, so it looks the same with no network. */
  try { const st = document.createElement('style');
    st.textContent = '@font-face{font-family:Nunito;font-style:normal;font-weight:200 1000;font-display:block;src:url(fonts/nunito-latin-ext-wght-normal.woff2) format("woff2");unicode-range:U+0100-02BA,U+02BD-02C5,U+02C7-02CC,U+02CE-02D7,U+02DD-02FF,U+1D00-1DBF,U+1E00-1E9F,U+1EF2-1EFF,U+20A0-20C0,U+2C60-2C7F,U+A720-A7FF}'
      + '@font-face{font-family:Nunito;font-style:normal;font-weight:200 1000;font-display:block;src:url(fonts/nunito-latin-wght-normal.woff2) format("woff2");unicode-range:U+0000-00FF,U+0131,U+0152-0153,U+02BB-02BC,U+02C6,U+02DA,U+02DC,U+0304,U+0308,U+0329,U+2000-206F,U+20AC,U+2122,U+2191,U+2193,U+2212,U+2215,U+FEFF,U+FFFD}';
    (document.head || document.documentElement).appendChild(st); } catch (e) {}

  /* ---------- documents ---------- */
  const docs = new Map(Object.entries(boot.docs || {}));
  let ready = !!boot.ready;
  const parentOf = p => p.slice(0, p.lastIndexOf('/'));
  const idOf = p => p.slice(p.lastIndexOf('/') + 1);
  const ABC = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
  const newId = () => { const a = new Uint8Array(20); crypto.getRandomValues(a); return Array.from(a, b => ABC[b % ABC.length]).join(''); };
  const colSubs = new Map(), docSubs = new Map();
  const docSnap = path => { const d = docs.get(path); return { id: idOf(path), exists: d !== undefined, data: () => clone(d), metadata: { fromCache: !ready } }; };
  const colSnap = coll => { const out = []; for (const [p, d] of docs) if (parentOf(p) === coll) out.push({ id: idOf(p), exists: true, data: () => clone(d) });
    return { docs: out, size: out.length, empty: !out.length, metadata: { fromCache: !ready }, forEach: f => out.forEach(f) }; };
  const fire = paths => {
    const colls = new Set(paths.map(parentOf));
    for (const c of colls) for (const f of colSubs.get(c) || []) { try { f(colSnap(c)); } catch (e) { console.error(e); } }
    for (const p of paths) for (const f of docSubs.get(p) || []) { try { f(docSnap(p)); } catch (e) { console.error(e); } }
  };
  const fireAll = () => { for (const c of colSubs.keys()) fire([c + '/\u0000']); for (const p of docSubs.keys()) fire([p]); };
  const sub = (map, key, fn) => { if (!map.has(key)) map.set(key, new Set()); map.get(key).add(fn); return () => map.get(key).delete(fn); };
  const write = (path, data) => {
    if (typeof path !== 'string' || !path || path.split('/').length % 2) return Promise.reject({ code: 'invalid_argument', message: 'Bad path' });
    if (data === null) docs.delete(path); else docs.set(path, clone(data));
    send({ op: data === null ? 'del' : 'set', path, coll: parentOf(path), data: data === null ? null : clone(data) });
    queueMicrotask(() => fire([path]));
    return Promise.resolve();
  };
  const docRef = path => ({
    id: idOf(path), path,
    set: data => write(path, data && typeof data === 'object' ? data : {}),
    update: data => write(path, { ...(docs.get(path) || {}), ...data }),
    delete: () => write(path, null),
    get: () => Promise.resolve(docSnap(path)),
    onSnapshot: (fn, err) => { const off = sub(docSubs, path, fn); queueMicrotask(() => fn(docSnap(path))); return off; },
  });
  const colRef = coll => ({
    id: idOf(coll), path: coll,
    doc: id => docRef(coll + '/' + (id || newId())),
    add: async data => { const r = docRef(coll + '/' + newId()); await r.set(data); return r; },
    get: () => Promise.resolve(colSnap(coll)),
    onSnapshot: (fn, err) => { const off = sub(colSubs, coll, fn); queueMicrotask(() => fn(colSnap(coll))); return off; },
  });
  const db = { collection: colRef, doc: docRef };

  /* the app calls this with what changed on the server or on the widget */
  window.__lbApply = (changes, isReady) => {
    const paths = [];
    for (const c of changes || []) { if (!c || typeof c.path !== 'string') continue; if (c.data == null) docs.delete(c.path); else docs.set(c.path, c.data); paths.push(c.path); }
    const was = ready; if (isReady) ready = true;
    if (!was && ready) fireAll(); else if (paths.length) fire(paths);
  };

  /* ---------- questions, answered on the iPhone ---------- */
  const asks = new Map();
  window.__lbAI = (id, m) => { const a = asks.get(id); if (!a) return;
    if (m.text != null && a.onText) { try { a.onText({ text: m.text }); } catch (e) {} }
    if (m.done) { asks.delete(id); a.resolve({ text: m.text || '', truncated: !!m.truncated, sources: [] }); }
    if (m.error) { asks.delete(id); a.reject({ code: m.error, message: m.message || m.error }); } };
  const ask = (input, opts = {}) => new Promise((resolve, reject) => {
    const id = newId(); asks.set(id, { resolve, reject, onText: opts.onText });
    if (opts.signal) opts.signal.addEventListener('abort', () => { if (asks.has(id)) { asks.delete(id); send({ op: 'aiCancel', id }); reject({ code: 'cancelled' }); } });
    send({ op: 'ai', id, input: typeof input === 'string' ? [{ role: 'user', content: input }] : input });
  });
  ask.limits = async () => ({ images: null, webSearch: false });
  ask.json = () => Promise.reject({ code: 'image_rejected' });
  ask.text = (input, opts) => ask(input, opts).then(r => r.text);

  window.claude = {
    use: async name => (name === 'db' ? db : name === 'sample' ? (boot.ai ? ask : null) : null),
  };

  /* A long press on the Little Bean name opens the family code sheet (sharing with a partner). */
  document.addEventListener('DOMContentLoaded', () => {
    const brand = document.querySelector('claude-header .brand'); if (!brand) return; let t = 0;
    const go = () => { clearTimeout(t); t = setTimeout(() => send({ op: 'family' }), 650); }, stop = () => clearTimeout(t);
    brand.addEventListener('touchstart', go, { passive: true }); brand.addEventListener('touchend', stop); brand.addEventListener('touchmove', stop); brand.addEventListener('touchcancel', stop);
    brand.addEventListener('contextmenu', e => e.preventDefault());
  });
})();
