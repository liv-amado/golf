// A small layer that stores the app's records in one Supabase (Postgres) table called "docs".
// It gives the app simple calls: db.doc('events/abc').set(...), .update(...), .delete(), .onSnapshot(...)
// and db.collection('players').onSnapshot(...). Screens update live when anything changes.
window.createDb = function (sb) {
  const cache = {}, loading = {}, listeners = [];
  const isObj = v => v && typeof v === 'object' && !Array.isArray(v);
  const clone = v => (v == null ? v : JSON.parse(JSON.stringify(v)));
  const deepMerge = (a, b) => {
    if (!isObj(a) || !isObj(b)) return clone(b);
    const r = { ...a };
    for (const k of Object.keys(b)) r[k] = isObj(r[k]) && isObj(b[k]) ? deepMerge(r[k], b[k]) : clone(b[k]);
    return r;
  };
  const fire = l => {
    const c = cache[l.col];
    if (!c) return;
    if (l.id == null) l.cb({ docs: Object.keys(c).map(id => ({ id, data: () => c[id] })), metadata: { fromCache: false } });
    else { const d = c[l.id]; l.cb({ id: l.id, exists: d !== undefined, data: () => d }); }
  };
  const emit = col => listeners.filter(l => l.col === col).forEach(fire);
  const put = (col, id, data) => { (cache[col] = cache[col] || {})[id] = data; emit(col); };
  async function load(col) {
    const out = {};
    for (let from = 0; ; from += 1000) {
      const { data, error } = await sb.from('docs').select('id,data').eq('col', col).range(from, from + 999);
      if (error) throw error;
      data.forEach(r => (out[r.id] = r.data));
      if (data.length < 1000) break;
    }
    cache[col] = out; emit(col);
  }
  function ensure(col, onErr) {
    if (!loading[col]) loading[col] = load(col);
    loading[col].catch(e => { loading[col] = null; onErr && onErr(e); });
  }
  function reloadAll() { Object.keys(loading).forEach(col => { loading[col] = load(col); loading[col].catch(e => console.error(e)); }); }

  sb.channel('docs-live')
    .on('postgres_changes', { event: '*', schema: 'public', table: 'docs' }, p => {
      if (p.eventType === 'DELETE') { const o = p.old || {}; if (o.col && cache[o.col]) { delete cache[o.col][o.id]; emit(o.col); } else reloadAll(); return; }
      const r = p.new; if (r && r.col && cache[r.col]) put(r.col, r.id, r.data);
    })
    .subscribe();
  // Catch anything live updates missed, e.g. after a phone wakes up.
  document.addEventListener('visibilitychange', () => { if (!document.hidden) reloadAll(); });
  setInterval(() => { if (!document.hidden) reloadAll(); }, 60000);

  const check = ({ error }) => { if (error) throw error; };
  return {
    doc(path) {
      const [col, id] = path.split('/');
      return {
        async set(data) { check(await sb.from('docs').upsert({ col, id, data, updated_at: new Date().toISOString() })); put(col, id, clone(data)); },
        async update(patch) { const { data, error } = await sb.rpc('doc_merge', { p_col: col, p_id: id, p_patch: patch }); if (error) throw error; put(col, id, data); },
        async delete() { check(await sb.from('docs').delete().eq('col', col).eq('id', id)); if (cache[col]) { delete cache[col][id]; emit(col); } },
        onSnapshot(cb, onErr) { const l = { col, id, cb }; listeners.push(l); ensure(col, onErr); fire(l); return () => listeners.splice(listeners.indexOf(l), 1); }
      };
    },
    collection(col) {
      return { onSnapshot(cb, onErr) { const l = { col, id: null, cb }; listeners.push(l); ensure(col, onErr); fire(l); return () => listeners.splice(listeners.indexOf(l), 1); } };
    },
    async rsvp(eventId, playerId, status) { const { data, error } = await sb.rpc('rsvp', { p_event: eventId, p_player: playerId, p_status: status }); if (error) throw error; put('players', playerId, data); },
    deepMerge
  };
};
