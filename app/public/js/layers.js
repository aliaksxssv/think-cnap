// 4C layers: shared by the desktop and mobile views
const LAYERS = [
  { key: 'cloud', name: 'Cloud', text: 'Accounts, identity, network, data, company-wide processes',
    icon: 'M3 15a4 4 0 004 4h9a5 5 0 10-.1-9.999 5.002 5.002 0 10-9.78 2.096A4.001 4.001 0 003 15z' },
  { key: 'cluster', name: 'Cluster', text: 'Kubernetes and ECS access, network, runtime protection',
    icon: 'M12 3v5m0 8v5M4.2 7.5l4.3 2.5m7 4l4.3 2.5M4.2 16.5l4.3-2.5m7-4l4.3-2.5M12 8a4 4 0 100 8 4 4 0 000-8z' },
  { key: 'container', name: 'Container', text: 'Images, registries and container privileges',
    icon: 'M21 16V8a2 2 0 00-1-1.73l-7-4a2 2 0 00-2 0l-7 4A2 2 0 003 8v8a2 2 0 001 1.73l7 4a2 2 0 002 0l7-4A2 2 0 0021 16zM3.3 7L12 12l8.7-5M12 22V12' },
  { key: 'code', name: 'Code', text: 'Application, dependencies, IaC, delivery pipeline',
    icon: 'M8 6l-6 6 6 6m8-12l6 6-6 6' }
];
const LAYER_KEYS = LAYERS.map(l => l.key);
const layerIcon = (l, size = 16) => `<svg width="${size}" height="${size}" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="${l.icon}"></path></svg>`;

// -1 = not assessed (default), -2 = not applicable, 0..3 = level.
// N/A belongs to the whole measure: choosing it in one field sets all three, choosing anything else clears it.
const MATURITY_FIELDS = ['initial_maturity', 'present_maturity', 'desired_maturity'];
// Scores kept in the browser may still use the measure IDs from before the 4C model
function renameOldMeasureIds(config, scoring) {
  const m = scoring?.measures;
  if (!m) return;
  for (const a of (config?.security_domains || []).flatMap(d => (d.security_controls || []).flatMap(c => c.action_items || []))) {
    if (!a.previous_id || !(a.previous_id in m)) continue;
    m[a.measure_id] = m[a.previous_id];
    delete m[a.previous_id];
  }
}
function applyMaturity(scores, field, value) {
  if (value === -2) MATURITY_FIELDS.forEach(f => { scores[f] = -2; });
  else { MATURITY_FIELDS.forEach(f => { if (scores[f] === -2 || scores[f] === undefined) scores[f] = -1; }); scores[field] = value; }
  return scores;
}
function measureState(s) {
  const v = MATURITY_FIELDS.map(f => Number(s?.[f] ?? -1));
  return v.includes(-2) ? 'na' : v.every(x => x >= 0) ? 'scored' : v.some(x => x >= 0) ? 'partial' : 'todo';
}
const STATE_ICONS = {
  todo: 'M12 8v4l3 2m6-2a9 9 0 11-18 0 9 9 0 0118 0z', partial: 'M12 8v4l3 2m6-2a9 9 0 11-18 0 9 9 0 0118 0z',
  scored: 'M5 13l4 4L19 7', na: 'M18.4 5.6L5.6 18.4M21 12a9 9 0 11-18 0 9 9 0 0118 0z'
};
function stateBadge(s) {
  const st = measureState(s), set = MATURITY_FIELDS.filter(f => Number(s?.[f] ?? -1) >= 0).length;
  const text = { todo: 'Not assessed', partial: `${set} of 3 levels set`, scored: 'Assessed', na: 'Not applicable' }[st];
  return `<span class="state-badge state-${st}">${layerIcon({ icon: STATE_ICONS[st] }, 12)}${text}</span>`;
}
// Progress ignores N/A measures, so a layer can reach 100%
function countStates(items, scoring) {
  const p = { scored: 0, total: 0, na: 0 };
  for (const a of items) { const st = measureState(scoring?.measures?.[a.measure_id]); if (st === 'na') p.na++; else { p.total++; if (st === 'scored') p.scored++; } }
  return p;
}
function layerProgress(config, scoring) {
  const items = (config?.security_domains || []).flatMap(d => (d.security_controls || []).flatMap(c => c.action_items || []));
  return Object.fromEntries(LAYER_KEYS.map(k => [k, countStates(items.filter(a => a.layer === k), scoring)]));
}
// Domain summary in the same colours as the badges on the measures (partly filled counts as not assessed)
const stateCounts = p => [['scored', p.scored, 'Assessed'], ['todo', p.total - p.scored, 'Not assessed'], ['na', p.na, 'Not applicable']]
  .map(([st, n, text]) => `<button type="button" data-state-filter="${st}" class="state-badge state-${st}${n ? '' : ' is-zero'}">${layerIcon({ icon: STATE_ICONS[st] }, 12)}${n} ${text}<i aria-hidden="true">×</i></button>`).join('');
const progressText = p => !p.total ? 'Not applicable' : `${p.scored} of ${p.total} measures assessed${p.na ? `, ${p.na} N/A` : ''}`;
const layerBar = p => `<span class="layer-bar"><span style="width:${p.total ? p.scored / p.total * 100 : 0}%"></span></span>`;
const layerHead = (l, p) => `
  <button type="button" class="layer-head" data-open-layer="${l.key}">
    <span class="layer-icon">${layerIcon(l, 18)}</span>
    <span class="layer-name">${l.name}</span>
    <span class="layer-count">${p.total ? `<b>${p.scored}</b> of ${p.total}` : 'N/A'}</span>
    <svg class="layer-arrow" width="14" height="14" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2.5" d="M9 5l7 7-7 7"></path></svg>
  </button>
  <div class="layer-text">${l.text}</div>
  ${layerBar(p)}`;
function layersNestedHtml(prog) {
  return LAYERS.reduceRight((inner, l, i) => `<div class="layer-box layer-l${i}" data-open-layer="${l.key}">${layerHead(l, prog[l.key])}${inner}</div>`, '');
}
const layersHtml = layersNestedHtml;
function onLayerClick(root, open) {
  root.addEventListener('click', e => { const el = e.target.closest('[data-open-layer]'); if (el) open(el.dataset.openLayer); });
}
