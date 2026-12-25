// Section header above the tabs: icon, name and purpose of the current menu item, progress on the right
const SECTIONS = {
  'maturity-overview': { name: '4C Radar', text: 'Overall security maturity across all four layers' },
  ...Object.fromEntries(LAYERS.map(l => [`maturity-${l.key}`, { name: `${l.name} Measures`, text: l.text, layer: l.key }])),
  'attack-deployment': { name: 'Deployment', text: 'Run attack simulations in your cluster to test detection and response' },
  'attack-techniques': { name: 'Techniques', text: 'Attack techniques by layer' },
  ...Object.fromEntries(LAYERS.map(l => [`attack-techniques-${l.key}`, { name: `${l.name} Techniques`, text: `How attackers target your ${l.key === 'container' ? 'containers' : l.key}` }]))
};
function renderSectionHead(menuId) {
  const s = SECTIONS[menuId], el = document.getElementById('section-head');
  if (!s || !el) return;
  el.dataset.menuId = menuId;
  el.closest('.content-area').dataset.section = menuId;
  const icon = document.querySelector(`[data-menu="${menuId}"] path`).getAttribute('d');
  el.innerHTML = `
    <span class="section-icon">${layerIcon({ icon }, 19.5)}</span>
    <div class="section-title">
      <h1>${s.name}</h1>
      <p>${s.text}</p>
    </div>
    <div class="section-progress"></div>`;
  // Icons have different inner margins: crop each to its drawing, so all of them look the same size
  const svg = el.querySelector('.section-icon svg'), box = svg.querySelector('path').getBBox(), size = Math.max(box.width, box.height);
  svg.setAttribute('viewBox', [box.x + box.width / 2 - size / 2, box.y + box.height / 2 - size / 2, size, size].join(' '));
  renderSectionProgress();
}
function renderSectionProgress() {
  const el = document.getElementById('section-head'), box = el?.querySelector('.section-progress'), d = window.dashboardInstance;
  if (!box || !d?.config || !el.dataset.menuId.startsWith('maturity-')) return;
  const prog = layerProgress(d.config, d.scoring), layer = SECTIONS[el.dataset.menuId].layer;
  const p = layer ? prog[layer] : Object.values(prog).reduce((s, x) => ({ scored: s.scored + x.scored, total: s.total + x.total, na: s.na + x.na }), { scored: 0, total: 0, na: 0 });
  box.innerHTML = `<div>${progressText(p)}</div>${layerBar(p)}`;
}
