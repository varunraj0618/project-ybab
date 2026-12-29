/* Little Bean: weekly stages, milestones, library and journal. Content comes from the original app's content.json. */
(() => {
  const LB = window.LB; if (!LB) return;
  const { $, esc, S } = LB;
  const X = { c: null, err: false, ref: {}, les: {}, act: {}, obs: {}, checks: {}, comp: {}, read: {}, journal: [], week: null, lib: 'lessons', sym: {}, pat: 0, subs: false, jEdit: null };
  const pad = n => String(n).padStart(2, '0');
  const MASCOTS = ['baby', 'teddy', 'bunny', 'owl', 'duckling', 'elephant', 'fox', 'lion', 'bird', 'flower', 'moon', 'stars', 'heart', 'bottle'];
  const ymd = d => d.getFullYear() + '-' + pad(d.getMonth() + 1) + '-' + pad(d.getDate());
  const today = () => ymd(new Date());
  const url = u => (typeof u === 'string' && /^https:\/\//.test(u) ? u : null);
  const list = a => (Array.isArray(a) && a.length ? `<ul class="ul">${a.map(x => `<li>${esc(x)}</li>`).join('')}</ul>` : '');
  const fmtDate = d => d.toLocaleDateString([], { weekday: 'short', month: 'short', day: 'numeric' });

  const css = document.createElement('style');
  css.textContent = `.ul{margin:6px 0 0;padding-inline-start:20px}.ul li{margin:3px 0}
  .wkstrip{display:flex;gap:6px;overflow-x:auto;padding:4px 2px 10px;scroll-snap-type:x proximity;scrollbar-width:none}.wkstrip::-webkit-scrollbar{display:none}
  .wk{flex:none;scroll-snap-align:center;border:1px solid var(--line);border-radius:16px;min-width:50px;min-height:54px;background:var(--tint);font-weight:700;color:var(--ink);display:flex;flex-direction:column;align-items:center;justify-content:center;line-height:1.1;}
  .wk small{font-size:11px;font-weight:600;color:var(--mut)}.wk.planned{opacity:.5}.wk.now{border-color:var(--line);}.wk[aria-pressed=true]{background:var(--sel);color:var(--selt);border-color:transparent}.wk[aria-pressed=true] small{color:var(--selt)}
  .card{border-radius:22px;padding:16px;margin:12px 0}.card h3{margin:0 0 4px;font-size:19px;font-weight:700}.card h5{margin:12px 0 2px;font-size:15px;font-weight:700;color:var(--ink)}.card p,.card li,details.it2 p,details.it2 li{color:var(--mut)}
  .card.warn{border-color:var(--line);}.warn .tag{display:inline-block;background:var(--rose);color:var(--night);border-radius:99px;padding:2px 10px;font-size:13px;font-weight:700;margin-bottom:6px}
  .card.urgent{border-color:var(--line);background:light-dark(#FFD0D6,#7A1F3D)}
  .card.skill{border-color:var(--line)}.card.skill .eyb{color:var(--mint)}
  .eyb{font-size:13px;font-weight:600;;color:var(--mut)}
  .whead{display:flex;align-items:center;gap:12px}.whead>div{flex:1}.whead img{width:104px;height:104px;flex:none;filter:drop-shadow(0 10px 18px rgba(0,0,0,.35))}
  .chiprow{display:flex;flex-wrap:wrap;gap:6px;margin:8px 0}.pill{border:1px solid var(--line);background:var(--tint);border-radius:99px;padding:3px 12px;font-size:13px;font-weight:600;color:var(--mut)}
  .seg{display:flex;gap:4px;flex-wrap:wrap;margin-top:10px;padding:4px;border-radius:22px;background:var(--tint);border:1px solid var(--line)}.seg button{flex:1 1 auto;border:0;border-radius:18px;min-height:40px;padding:6px 14px;font-weight:600;font-size:14px;background:transparent;color:var(--mut)}.seg button[aria-pressed=true]{background:var(--sel);color:var(--selt);}
  details.it2{border-radius:20px;margin:8px 0;padding:0 16px}details.it2>summary{cursor:pointer;min-height:52px;display:flex;align-items:center;gap:8px;font-weight:600;list-style:none}details.it2>summary::-webkit-details-marker{display:none}details.it2>summary::after{content:"+";margin-inline-start:auto;font-size:20px;color:var(--lav)}details.it2[open]>summary::after{content:"\\2212"}details.it2>div{padding:0 0 16px}
  .meta{color:var(--mut2);font-size:14px;font-weight:500}.done{color:var(--mint);font-weight:600;font-size:14px}
  .chk{display:flex;gap:10px;align-items:flex-start;padding:9px 0;border-bottom:1px solid var(--line);color:var(--mut)}.chk input{width:22px;height:22px;min-height:0;margin-top:2px;flex:none;accent-color:var(--mint)}
  .refs a{color:var(--lav);font-weight:600;overflow-wrap:anywhere}
  .contrast{aspect-ratio:1;max-width:min(520px,100%);margin:10px auto;border-radius:22px;overflow:hidden;background:#fff;}
  .grid2{display:grid;grid-template-columns:minmax(0,1fr) minmax(0,1fr);gap:12px}@container (max-width:640px){.grid2{grid-template-columns:minmax(0,1fr)}}
  .bar2{height:10px;border-radius:99px;background:var(--tint);overflow:hidden}.bar2 i{display:block;height:100%;background:var(--mint);}`;
  document.head.appendChild(css);

  fetch('content.json').then(r => { if (!r.ok) throw new Error('HTTP ' + r.status); return r.json(); }).then(c => {
    X.c = c; (c.references || []).forEach(x => X.ref[x.id] = x); (c.lessons || []).forEach(x => X.les[x.id] = x); (c.activities || []).forEach(x => X.act[x.id] = x);
    LB.renderAll();
  }).catch(() => { X.err = true; LB.renderAll(); });

  /* ---------- age ---------- */
  function age() {
    const s = S.set; if (!s.dob) return null; const b = new Date(s.dob + 'T00:00'); if (isNaN(b)) return null;
    const t = new Date(); t.setHours(0, 0, 0, 0); const days = Math.max(0, Math.round((t - b) / 864e5));
    let dev = days, early = 0;
    if (s.corrected && s.due) { const d = new Date(s.due + 'T00:00'); early = Math.round((d - b) / 864e5); if (early > 0) dev = Math.max(0, days - early); else early = 0; }
    let months = (t.getFullYear() - b.getFullYear()) * 12 + t.getMonth() - b.getMonth(); if (t.getDate() < b.getDate()) months--;
    return { b, days, dev, early, corr: early > 0, weeks: Math.floor(days / 7), rem: days % 7, months: Math.max(0, months), week: Math.min(52, Math.floor(dev / 7) + 1), dayOfWeek: (dev % 7) + 1 };
  }
  const weekStart = (a, w) => { const d = new Date(a.b); d.setDate(d.getDate() + (w - 1) * 7 + a.early); return d; };
  function weekLabel() { const a = age(); if (!a || !X.c) return ''; const wk = X.c.curriculum[a.week - 1]; return 'Week ' + a.week + (wk && wk.status === 'published' ? ' · ' + wk.chapter : ''); }

  /* ---------- data ---------- */
  function connect(db) {
    if (X.subs || !db) return; X.subs = true;
    const sub = (path, fn) => db.collection(path).onSnapshot(s => { fn(s.docs); LB.renderAll(); }, () => {});
    sub('obs', d => { X.obs = {}; d.forEach(x => X.obs[x.id] = x.data()); });
    sub('checks', d => { X.checks = {}; d.forEach(x => X.checks[x.id] = x.data()); });
    sub('completions', d => { X.comp = {}; d.forEach(x => X.comp[x.id] = x.data()); });
    sub('lessonsRead', d => { X.read = {}; d.forEach(x => X.read[x.id] = x.data()); });
    sub('journal', d => { X.journal = d.map(x => ({ id: x.id, ...x.data() })).filter(e => typeof e.title === 'string'); });
  }
  const put = (path, data) => LB.guard(() => S.db.doc(path).set(data));
  const del = path => LB.guard(() => S.db.doc(path).delete());

  /* ---------- parts ---------- */
  const refsHtml = ids => { const r = (ids || []).map(id => X.ref[id]).filter(Boolean); return r.length ? `<div class="refs"><h5>Resources to read</h5><ul class="ul">${r.map(x => `<li>${url(x.url) ? `<a href="${esc(url(x.url))}" target="_blank" rel="noopener">${esc(x.title)}</a>` : esc(x.title)}<span class="meta"> · ${esc(x.publisher || '')}</span></li>`).join('')}</ul></div>` : ''; };
  const doneCount = (id, from) => Object.values(X.comp).filter(c => c.id === id && (!from || c.day >= from)).length;
  function activityHtml(a, weekFrom) {
    if (!a) return ''; const on = !!X.comp[a.id + '_' + today()], n = doneCount(a.id, weekFrom);
    return `<details class="it2" data-k="a-${esc(a.id)}"><summary>${esc(a.title)} <span class="meta">${esc(a.duration || '')}</span>${on ? ' <span class="done">Done today</span>' : ''}</summary><div>
      <p>${esc(a.benefit || '')}</p><h5>How</h5>${list(a.steps)}${a.safety && a.safety.length ? `<h5>Safety</h5>${list(a.safety)}` : ''}
      <div class="row" style="margin-top:10px"><button class="btn ${on ? '' : 'pri'}" data-play="${esc(a.id)}">${on ? 'Undo today' : 'Mark done today'}</button>${n ? `<span class="meta">Done ${n} time${n === 1 ? '' : 's'}${weekFrom ? ' this week' : ''}</span>` : ''}</div></div></details>`;
  }
  function lessonHtml(l) {
    if (!l) return ''; const r = !!X.read[l.id];
    return `<details class="it2" data-k="l-${esc(l.id)}"><summary>${esc(l.title)} <span class="meta">${esc(l.readMinutes || 3)} min</span>${r ? ' <span class="done">Read</span>' : ''}</summary><div>
      <p><b>${esc(l.summary || '')}</b></p>${(l.explanation || []).map(p => `<p>${esc(p)}</p>`).join('')}
      ${l.guidance && l.guidance.length ? `<h5>What helps</h5>${list(l.guidance)}` : ''}${l.safety && l.safety.length ? `<h5>Safety</h5>${list(l.safety)}` : ''}${refsHtml(l.references)}
      <div class="row" style="margin-top:10px"><button class="btn ${r ? '' : 'pri'}" data-read="${esc(l.id)}">${r ? 'Mark unread' : 'Mark as read'}</button></div></div></details>`;
  }
  const OBS = [['observed', 'Observed'], ['not_yet', 'Not yet'], ['unsure', 'Unsure']];
  const obsCtl = id => { const o = X.obs[id]; return `<div class="seg" role="group" aria-label="What you have seen">${OBS.map(([k, v]) => `<button data-obs="${esc(id)}" data-v="${k}" aria-pressed="${o && o.status === k}">${v}</button>`).join('')}</div>${o ? `<p class="meta" style="margin-top:6px">Marked ${esc(OBS.find(x => x[0] === o.status)?.[1] || '')} on ${esc(o.on || '')}</p>` : ''}`; };
  function purple(w, a, compact) {
    const h = (X.c.extraHeadsUps || []).find(x => x.id === 'purple-crying'); if (!h) return '';
    if (w < h.fromWeek - 1 || w > h.toWeek) return '';
    const peak = w >= h.peakFrom && w <= h.peakTo, soon = w === h.fromWeek - 1;
    const lead = soon ? 'Starting soon' : peak ? 'Usually at its peak now' : 'Can happen around now';
    if (compact) return `<li><b>${esc(h.title)}</b>: ${esc(lead.toLowerCase())}.</li>`;
    return `<div class="card warn"><span class="tag">Heads-up · ${esc(lead)}</span><h3>${esc(h.title)}</h3><p>${esc(h.summary)}</p>
      <h5>What PURPLE stands for</h5>${list(h.letters)}<h5>Plan for it</h5>${list(h.plan)}<p><b>${esc(h.never)}</b></p><p>${esc(h.call)}</p>
      <div class="refs"><h5>Resource</h5><ul class="ul"><li><a href="${esc(url(h.reference.url))}" target="_blank" rel="noopener">${esc(h.reference.title)}</a><span class="meta"> · ${esc(h.reference.publisher)}</span></li></ul></div></div>`;
  }
  function checkpointFor(a, w) {
    const cps = X.c.milestoneCheckpoints || []; const m = a ? a.months : Math.floor((w - 1) / 4.35);
    return cps.find(c => c.months > m) || cps.find(c => c.months >= m) || cps[cps.length - 1];
  }
  function checkpointHtml(cp) {
    if (!cp) return ''; let total = 0, seen = 0;
    const groups = cp.groups.map((g, gi) => `<h5>${esc(g.area)}</h5>${g.items.map((it, ii) => { const k = 'm' + cp.months + '_' + gi + '_' + ii, on = !!X.checks[k]; total++; if (on) seen++;
      return `<label class="chk"><input type="checkbox" data-chk="${k}" ${on ? 'checked' : ''}><span>${esc(it)}${on && X.checks[k].on ? `<span class="meta"> · seen ${esc(X.checks[k].on)}</span>` : ''}</span></label>`; }).join('')}`).join('');
    return `<div class="card"><h3>Milestones by about ${cp.months} months</h3><p class="meta">CDC checklist. Tick what you have seen: ${seen} of ${total}.</p><div class="bar2" aria-hidden="true"><i style="width:${total ? seen / total * 100 : 0}%"></i></div>${groups}
      <p style="margin-top:10px">${esc(X.c.actEarlyNote || '')}</p>${refsHtml([cp.referenceId])}</div>`;
  }
  const urgentHtml = () => `<div class="card urgent"><h3>Get medical help now if you see</h3>${list(X.c.urgentBaseline)}<p class="meta">In an emergency, call 911.</p></div>`;

  /* ---------- stages ---------- */
  function renderStages(el) {
    const c = X.c, a = age(); const w = Math.min(52, Math.max(1, X.week || (a ? a.week : 1))); const wk = c.curriculum[w - 1];
    const strip = c.curriculum.map(x => `<button class="wk${x.status !== 'published' ? ' planned' : ''}${a && x.week === a.week ? ' now' : ''}" data-week="${x.week}" aria-pressed="${x.week === w}" aria-label="Week ${x.week}${a && x.week === a.week ? ', this week' : ''}"><small>wk</small>${x.week}</button>`).join('');
    let when = '';
    if (a) { const st = weekStart(a, w), en = new Date(st); en.setDate(en.getDate() + 6);
      when = w === a.week ? `This week, day ${a.dayOfWeek} of 7` : w > a.week ? `Starts ${fmtDate(st)}, in ${Math.round((st - new Date().setHours(0, 0, 0, 0)) / 864e5)} days` : `${fmtDate(st)} to ${fmtDate(en)}`; }
    const ageChips = a ? `<div class="chiprow"><span class="pill">${a.days} days old</span><span class="pill">${a.weeks}w ${a.rem}d</span><span class="pill">${a.months} month${a.months === 1 ? '' : 's'}</span>${a.corr ? '<span class="pill">Corrected age</span>' : ''}</div>` : '';
    const pub = wk.status === 'published';
    const ahead = [w + 1, w + 2].filter(n => n <= 52).map(n => { const x = c.curriculum[n - 1]; const items = [];
      if (x.status === 'published' && x.challenge) items.push(`<li><b>${esc(x.challenge.title)}</b>: ${esc(x.challenge.description || '')}</li>`);
      if (x.status === 'published' && x.skill) items.push(`<li>Skill to watch for: ${esc(x.skill.name)}</li>`);
      const p = purple(n, a, true); if (p && !purple(w, a, true)) items.push(p);
      return items.length ? `<h5>Week ${n}${x.status === 'published' ? ' · ' + esc(x.chapter) : ''}${a ? ` <span class="meta">from ${esc(fmtDate(weekStart(a, n)))}</span>` : ''}</h5><ul class="ul">${items.join('')}</ul>
        <button class="btn" style="margin-top:6px" data-week="${n}">Open week ${n}</button>` : ''; }).join('');
    const from = a ? ymd(weekStart(a, w)) : null;
    const obsN = Object.values(X.obs).filter(o => o.status === 'observed').length, skills = c.skills || [];
    el.innerHTML = `${a ? '' : `<div class="banner">Add the baby's birth date in Settings to open the current week automatically. <button class="btn" data-settings style="margin-inline-start:8px">Open settings</button></div>`}
      <div class="whead"><div><div class="eyb">Chapter ${pad(w)}</div><h2>${pub ? esc(wk.chapter) : 'Week ' + w}</h2><p class="lead">${esc(when)}</p>${w === (a && a.week) ? ageChips : ''}</div>${MASCOTS.includes(wk.mascot) ? `<img src="illustrations/${wk.mascot}.svg" alt="">` : ''}</div>
      <div class="wkstrip" id="wkstrip">${strip}</div>
      <p>${esc(wk.intro || '')}</p>
      ${purple(w, a)}
      ${pub && wk.challenge ? `<div class="card warn"><span class="tag">Heads-up this week</span><h3>${esc(wk.challenge.title)}</h3><p>${esc(wk.challenge.description || '')}</p>
        ${wk.challenge.whyItMayOccur ? `<h5>Why it may happen</h5><p>${esc(wk.challenge.whyItMayOccur)}</p>` : ''}
        ${wk.challenge.commonSigns ? `<h5>Common signs</h5>${list(wk.challenge.commonSigns)}` : ''}${wk.challenge.steps ? `<h5>What to try</h5>${list(wk.challenge.steps)}` : ''}
        ${wk.challenge.avoid ? `<h5>Avoid</h5>${list(wk.challenge.avoid)}` : ''}${wk.challenge.callPediatrician ? `<h5>Call your pediatrician if</h5>${list(wk.challenge.callPediatrician)}` : ''}</div>` : ''}
      ${pub && wk.skill ? `<div class="card skill"><span class="eyb">Milestone to watch for</span><h3>${esc(wk.skill.name)}</h3><p>${esc(wk.skill.whyItMatters || '')}</p>
        <div class="grid2"><div><h5>What you may see</h5>${list(wk.skill.observe)}</div><div><h5>How to encourage it</h5>${list(wk.skill.encourage)}</div></div>
        ${wk.skill.visualCue ? `<p class="meta" style="margin-top:8px">${esc(wk.skill.visualCue)}</p>` : ''}${obsCtl(wk.skill.skillId)}${refsHtml(wk.skill.videoReferences)}</div>` : ''}
      ${ahead ? `<div class="card"><h3>Get ready: the next two weeks</h3>${ahead}</div>` : ''}
      ${(wk.activityIds || []).length ? `<h4>Play for this week</h4>${wk.activityIds.map(id => activityHtml(X.act[id], from)).join('')}` : ''}
      ${(wk.lessonIds || []).length ? `<h4>Read ahead</h4>${wk.lessonIds.map(id => lessonHtml(X.les[id])).join('')}` : ''}
      ${(wk.references || []).length ? `<div class="card">${refsHtml(wk.references)}</div>` : ''}
      ${checkpointHtml(checkpointFor(a, w))}
      <h4>Development passport</h4><p class="meta">${obsN} of ${skills.length} skills observed. A keepsake of what you've noticed, not a score.</p>
      ${skills.map(s => `<details class="it2" data-k="s-${esc(s.id)}"><summary>${esc(s.name)}${X.obs[s.id] ? ` <span class="${X.obs[s.id].status === 'observed' ? 'done' : 'meta'}">${esc(OBS.find(o => o[0] === X.obs[s.id].status)?.[1] || '')}</span>` : ''}</summary><div><p>${esc(s.description || '')}</p>${s.lookFor ? `<p class="meta">Look for: ${esc(s.lookFor)}</p>` : ''}${obsCtl(s.id)}</div></details>`).join('')}
      ${urgentHtml()}<p class="note">${esc(c.curriculumDisclaimer || '')}</p>`;
    const sel = el.querySelector('.wk[aria-pressed=true]'); if (sel) { const st = $('wkstrip'); st.scrollLeft = sel.offsetLeft - st.clientWidth / 2 + sel.clientWidth / 2; }
  }

  /* ---------- library ---------- */
  const LIBS = [['lessons', 'Lessons'], ['play', 'Play'], ['health', 'Health guides'], ['check', 'Symptom check'], ['contrast', 'High contrast']];
  const PATS = [
    ['Concentric circles', () => [90, 70, 50, 30, 15].map((r, i) => `<circle cx="100" cy="100" r="${r}" fill="${i % 2 ? '#fff' : '#111'}"/>`).join('')],
    ['Vertical stripes', () => Array.from({ length: 10 }, (_, i) => `<rect x="${i * 20}" y="0" width="20" height="200" fill="${i % 2 ? '#fff' : '#111'}"/>`).join('')],
    ['Checkerboard', () => Array.from({ length: 64 }, (_, k) => `<rect x="${(k % 8) * 25}" y="${Math.floor(k / 8) * 25}" width="25" height="25" fill="${((k % 8) + Math.floor(k / 8)) % 2 ? '#fff' : '#111'}"/>`).join('')],
    ['Simple smiling face', () => `<rect width="200" height="200" fill="#fff"/><circle cx="100" cy="100" r="70" fill="#111"/><circle cx="75" cy="90" r="10" fill="#fff"/><circle cx="125" cy="90" r="10" fill="#fff"/><path d="M70 120 Q100 150 130 120" stroke="#fff" stroke-width="8" fill="none" stroke-linecap="round"/>`],
    ['Geometric shapes', () => `<rect width="200" height="200" fill="#fff"/><circle cx="60" cy="70" r="32" fill="#111"/><rect x="110" y="38" width="64" height="64" fill="#111"/><polygon points="100,110 160,180 40,180" fill="#111"/>`],
    ['Bullseye with dots', () => `<rect width="200" height="200" fill="#fff"/><circle cx="100" cy="100" r="60" fill="none" stroke="#111" stroke-width="14"/><circle cx="100" cy="100" r="18" fill="#111"/>${[[30, 30], [170, 30], [30, 170], [170, 170]].map(([x, y]) => `<circle cx="${x}" cy="${y}" r="12" fill="#111"/>`).join('')}`],
  ];
  function evalSym() {
    const qs = X.c.symptomQuestions || [], a = age(), urgent = [], call = [];
    for (const q of qs) { const o = (q.options || []).find(o => o.value === X.sym[q.id]); if (!o || o.level === 'ok') continue; let lv = o.level;
      if (q.id === 'temperature' && o.value === 'fever' && (!a || a.days < 90)) lv = 'urgent';
      if (q.id === 'abdomen' && o.value === 'firm' && ['green', 'forceful', 'more'].includes(X.sym.vomiting)) lv = 'urgent';
      const why = q.id === 'temperature' && lv === 'urgent' ? 'Fever of 100.4°F or higher in a baby under 3 months' : o.reason || q.label;
      (lv === 'urgent' ? urgent : call).push(why); }
    return { urgent, call, n: Object.keys(X.sym).length, total: qs.length };
  }
  function renderLibrary(el) {
    const c = X.c; let body = '';
    if (X.lib === 'lessons') body = Object.entries(c.lessonCategories || {}).map(([k, v]) => { const ls = c.lessons.filter(l => l.category === k); return ls.length ? `<h4>${esc(v)}</h4>${ls.map(lessonHtml).join('')}` : ''; }).join('');
    if (X.lib === 'play') body = Object.entries(c.playCategories || {}).map(([k, v]) => { const as = c.activities.filter(x => x.category === k); return as.length ? `<h4>${esc(v)}</h4>${as.map(x => activityHtml(x)).join('')}` : ''; }).join('');
    if (X.lib === 'health') body = `<div class="card urgent"><h3>Emergency signs</h3>${list(c.emergencySigns)}<p class="meta">Call 911 or go to the nearest emergency room.</p></div>
      ${(c.healthGuides || []).map(g => `<details class="it2" data-k="h-${esc(g.id)}"><summary>${esc(g.title)}</summary><div><p>${esc(g.summary || '')}</p>${g.oftenNormal ? `<h5>Often normal</h5>${list(g.oftenNormal)}` : ''}${g.tryAtHome ? `<h5>Try at home</h5>${list(g.tryAtHome)}` : ''}${g.callPediatrician ? `<h5>Call your pediatrician</h5>${list(g.callPediatrician)}` : ''}${g.seekUrgentCare ? `<h5>Seek urgent care</h5>${list(g.seekUrgentCare)}` : ''}${refsHtml(g.references)}</div></details>`).join('')}
      <p class="note">${esc(c.medicalDisclaimer || '')}</p>`;
    if (X.lib === 'check') { const r = evalSym();
      body = `<p>Answer what you can. This tool never diagnoses and can't rule out illness. It only helps you decide when to call. If you're worried, call your pediatrician anyway.</p>
      ${r.urgent.length ? `<div class="card urgent" role="alert"><h3>Seek medical care now</h3>${list(r.urgent)}<p><b>Call 911</b>, or your pediatrician's after-hours line right away.</p></div>` : r.call.length ? `<div class="card warn"><h3>Call your pediatrician</h3>${list(r.call)}</div>` : r.n === r.total ? `<div class="card"><h3>No warning signs in these answers</h3><p>Keep watching, and call if anything changes or you're worried.</p></div>` : ''}
      ${(c.symptomQuestions || []).map(q => `<div class="card"><h3 style="font-size:17px">${esc(q.label)}</h3>${q.help ? `<p class="meta">${esc(q.help)}</p>` : ''}<div class="seg">${q.options.map(o => `<button data-sym="${esc(q.id)}" data-v="${esc(o.value)}" aria-pressed="${X.sym[q.id] === o.value}">${esc(o.label)}</button>`).join('')}</div></div>`).join('')}
      <button class="btn" data-symreset>Start over</button><p class="note">${esc(c.medicalDisclaimer || '')}</p>`; }
    if (X.lib === 'contrast') { const p = PATS[X.pat % PATS.length];
      body = `<p>Newborns see bold black and white best. Hold a card about 8 to 12 inches from the baby's face for short, calm sessions, and stop when they look away or fuss.</p>
      <div class="contrast"><svg viewBox="0 0 200 200" width="100%" height="100%" role="img" aria-label="${esc(p[0])}">${p[1]()}</svg></div>
      <div class="row" style="justify-content:center"><button class="btn" data-pat="-1">Previous</button><span class="meta">${esc(p[0])}, ${X.pat % PATS.length + 1} of ${PATS.length}</span><button class="btn pri" data-pat="1">Next</button></div>`; }
    el.innerHTML = `<h2>Library</h2><p class="lead">Lessons, play ideas and health guides from Little Bean.</p><div class="chips">${LIBS.map(([k, v]) => `<button class="chip" data-lib="${k}" aria-pressed="${X.lib === k}">${v}</button>`).join('')}</div>${body}`;
  }

  /* ---------- journal ---------- */
  const JC = [['first-smile', 'First smile'], ['first-coo', 'First coo'], ['first-head-lift', 'First head lift'], ['first-eye-contact', 'First eye contact'], ['bonding', 'Bonding'], ['observation', 'Observation'], ['custom', 'Custom']];
  function renderJournal(el) {
    const es = X.journal.slice().sort((a, b) => String(b.date).localeCompare(String(a.date)));
    el.innerHTML = `<h2>Magic memories</h2><p class="lead">Firsts and little moments, kept with the date. Saved to this page, so anyone you share it with can see them.</p>
      <div class="chips">${JC.slice(0, 4).map(([k, v]) => `<button class="chip" data-jnew="${k}">+ ${esc(v)}</button>`).join('')}<button class="chip" data-jnew="custom">+ Other memory</button></div>
      ${es.length ? es.map(e => `<div class="card"><span class="meta">${esc(JC.find(x => x[0] === e.cat)?.[1] || 'Memory')} · ${esc(e.date ? fmtDate(new Date(e.date + 'T12:00')) : '')}</span><h3>${esc(e.title)}</h3>${e.desc ? `<p style="white-space:pre-wrap">${esc(e.desc)}</p>` : ''}
        <div class="row"><button class="ib" data-jedit="${esc(e.id)}">Edit</button><button class="ib" data-jdel="${esc(e.id)}">Delete</button></div></div>`).join('') : `<div class="empty">No memories yet. Tap a first above when it happens.</div>`}`;
  }
  function openJournal(e, cat) {
    X.jEdit = e ? e.id : null; $('j_title').textContent = e ? 'Edit memory' : 'New memory'; $('j_err').textContent = '';
    $('j_cat').innerHTML = JC.map(([k, v]) => `<option value="${k}">${esc(v)}</option>`).join('');
    const k = e ? e.cat : cat || 'custom'; $('j_cat').value = JC.some(x => x[0] === k) ? k : 'custom';
    $('j_head').value = e ? e.title : (k !== 'custom' ? JC.find(x => x[0] === k)[1] : ''); $('j_date').value = e ? e.date : today(); $('j_desc').value = e ? e.desc || '' : '';
    $('jdlg').showModal();
  }
  $('j_cancel').addEventListener('click', () => $('jdlg').close());
  $('jform').addEventListener('submit', async ev => {
    ev.preventDefault(); const title = $('j_head').value.trim(), date = $('j_date').value;
    if (!title) { $('j_err').textContent = 'Add a title.'; return; } if (!date) { $('j_err').textContent = 'Pick a date.'; return; }
    const data = { cat: $('j_cat').value, title: title.slice(0, 120), date, desc: $('j_desc').value.trim().slice(0, 5000) };
    const ok = await LB.guard(() => (X.jEdit ? S.db.doc('journal/' + X.jEdit).set(data) : S.db.collection('journal').add(data)));
    if (ok) { $('jdlg').close(); LB.toast('Memory saved'); }
  });

  /* ---------- events ---------- */
  document.querySelector('main').addEventListener('click', e => {
    const t = e.target.closest('button,input'); if (!t) return; const d = t.dataset;
    if (d.week) { X.week = +d.week; render('stages', $('v_stages')); window.scrollTo({ top: $('v_stages').offsetTop - 60 }); return; }
    if ('settings' in d) { LB.openSettings(); return; }
    if (d.obs) { const cur = X.obs[d.obs]; if (cur && cur.status === d.v) del('obs/' + d.obs); else put('obs/' + d.obs, { status: d.v, on: today() }); return; }
    if (d.chk) { if (t.checked) put('checks/' + d.chk, { on: today() }); else del('checks/' + d.chk); return; }
    if (d.play) { const k = d.play + '_' + today(); if (X.comp[k]) del('completions/' + k); else put('completions/' + k, { id: d.play, day: today() }); return; }
    if (d.read) { if (X.read[d.read]) del('lessonsRead/' + d.read); else put('lessonsRead/' + d.read, { on: today() }); return; }
    if (d.lib) { X.lib = d.lib; render('library', $('v_library')); return; }
    if (d.sym) { X.sym[d.sym] = d.v; render('library', $('v_library')); return; }
    if ('symreset' in d) { X.sym = {}; render('library', $('v_library')); return; }
    if (d.pat) { X.pat = (X.pat + +d.pat + PATS.length) % PATS.length; render('library', $('v_library')); return; }
    if (d.jnew) { if (!S.db) { LB.toast('Open this page signed in to Claude to save memories.'); return; } openJournal(null, d.jnew); return; }
    if (d.jedit) { const j = X.journal.find(x => x.id === d.jedit); if (j) openJournal(j); return; }
    if (d.jdel) { const j = X.journal.find(x => x.id === d.jdel); if (j) LB.guard(async () => { await S.db.doc('journal/' + j.id).delete(); const { id, ...rest } = j; LB.toast('Memory deleted', () => LB.guard(() => S.db.doc('journal/' + id).set(rest))); }); }
  });

  function render(tab, el) {
    if (!el) return; if (X.err) { el.innerHTML = '<div class="empty">The stages and library content could not load. Reload the page to try again.</div>'; return; }
    if (!X.c) { el.innerHTML = '<div class="empty">Loading…</div>'; return; }
    const open = new Set([...el.querySelectorAll('details[open][data-k]')].map(d => d.dataset.k)), y = window.scrollY;
    if (tab === 'stages') renderStages(el); else if (tab === 'library') renderLibrary(el); else if (tab === 'journal') renderJournal(el);
    el.querySelectorAll('details[data-k]').forEach(d => { if (open.has(d.dataset.k)) d.open = true; });
    if (open.size) window.scrollTo({ top: y });
  }
  function weekMascot() { const a = age(); if (!X.c) return ''; const wk = X.c.curriculum[(a ? a.week : 1) - 1]; return wk && MASCOTS.includes(wk.mascot) ? wk.mascot : 'baby'; }
  window.LBX = { render, connect, weekLabel, weekMascot, info: () => ({ age: age(), c: X.c, week: X.week, lib: X.lib }) };
  if (S.db) connect(S.db);
  LB.renderAll();
})();
