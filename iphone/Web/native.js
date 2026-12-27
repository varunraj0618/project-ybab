/* Runs before the page. Gives it the same document database it uses as a Claude artifact,
   backed by a file on this iPhone (see LogStore.swift). Paths look like "months/2026-12/events/<id>". */
(() => {
  const post = m => window.webkit.messageHandlers.bean.postMessage(m);
  const copy = v => JSON.parse(JSON.stringify(v));
  const docs = new Map(), subs = new Set();
  const parent = p => p.slice(0, p.lastIndexOf('/')), last = p => p.slice(p.lastIndexOf('/') + 1);
  const newId = () => Array.from(crypto.getRandomValues(new Uint8Array(15)), b => (b % 36).toString(36)).join('');
  const docSnap = p => { const v = docs.get(p); return { id: last(p), exists: v !== undefined, data: () => (v === undefined ? undefined : copy(v)) }; };
  const colSnap = p => ({ metadata: { fromCache: false }, docs: [...docs.keys()].filter(k => parent(k) === p).map(docSnap) });
  const emit = s => { if (subs.has(s)) s.fn(s.col ? colSnap(s.path) : docSnap(s.path)); };
  const watch = (path, col, fn) => { const s = { path, col, fn }; subs.add(s); queueMicrotask(() => emit(s)); return () => subs.delete(s); };
  const changed = path => { for (const s of [...subs]) if (s.path === (s.col ? parent(path) : path)) emit(s); };

  /* The page only hears about a change after it is safely on disk. */
  const doc = path => ({
    id: last(path), path,
    get: async () => docSnap(path),
    set: async data => { const v = copy(data); await post({ op: 'set', path, data: JSON.stringify(v) }); docs.set(path, v); changed(path); },
    delete: async () => { await post({ op: 'delete', path }); docs.delete(path); changed(path); },
    onSnapshot: fn => watch(path, false, fn),
  });
  const collection = path => ({
    doc: id => doc(path + '/' + (id || newId())),
    add: async data => { const d = doc(path + '/' + newId()); await d.set(data); return d; },
    onSnapshot: fn => watch(path, true, fn),
  });

  let db = null;
  window.claude = { use: async name => {
    if (name !== 'db') return null;
    if (!db) { for (const [k, v] of Object.entries(JSON.parse(await post({ op: 'load' })))) docs.set(k, v); db = { doc, collection }; }
    return db;
  } };

  window.Native = {
    alert: (at, minutes) => post({ op: 'alert', at, minutes }).catch(() => {}),
    importLogs: () => post({ op: 'import' }),
    exportLogs: () => post({ op: 'export' }),
  };
  /* The page already calls vibrate() for its ticks; here that is a real iPhone haptic. */
  navigator.vibrate = ms => { post({ op: 'haptic', strong: ms >= 8 }).catch(() => {}); return true; };
})();
