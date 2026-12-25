// Attack Simulation -> Techniques: MITRE ATT&CK techniques, tabs are the tactics.
// The layer belongs to the example: a technique can appear in several layers, each time with the examples of that layer.
const kb = { tactics: null, layer: null, tactic: null, query: '', open: new Set() };
const kbEsc = s => String(s).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const loadTactics = async () => { kb.tactics ||= await (await fetch('/js/mitre-attack.json')).json(); };
// Techniques itself: a card per layer with the number of techniques and their tactics
async function showTechniquesOverview() {
  let pane = document.getElementById('pane-techniques-overview');
  if (!pane) {
    pane = document.createElement('div');
    pane.id = 'pane-techniques-overview';
    pane.className = 'technique-cards';
    document.getElementById('panes').appendChild(pane);
    pane.addEventListener('click', e => { const card = e.target.closest('[data-techniques-layer]'); if (card) selectMenuItem(`attack-techniques-${card.dataset.techniquesLayer}`); });
  }
  pane.classList.remove('hidden'); pane.style.display = '';
  await loadTactics();
  pane.innerHTML = LAYERS.map(l => {
    const tactics = layerTactics(l.key), n = tactics.reduce((s, t) => s + t.techniques.length, 0);
    return `<div class="layer-box layer-card" data-techniques-layer="${l.key}">
      <button type="button" class="layer-head"><span class="layer-icon">${layerIcon(l, 20)}</span><span class="layer-name">${l.name}</span>
        <span class="layer-count"><b>${n}</b> ${n === 1 ? 'technique' : 'techniques'}</span>
        <svg class="layer-arrow" width="14" height="14" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2.5" d="M9 5l7 7-7 7"></path></svg></button>
      <div class="layer-text">${tactics.map(t => kbEsc(t.name)).join(', ')}</div>
    </div>`;
  }).join('');
}
async function showTechniques(layer) {
  let pane = document.getElementById('pane-techniques');
  if (!pane) {
    pane = document.createElement('div');
    pane.id = 'pane-techniques';
    pane.innerHTML = `
      <div class="flex items-center justify-between gap-6 mb-5">
        <div id="kb-head" style="min-width:0"></div>
        <input id="kb-search" type="search" placeholder="Search techniques and commands" aria-label="Search techniques and commands"
               class="bg-gray-800 border border-gray-700 text-white placeholder-gray-500 rounded-md px-3 py-2 text-sm focus:outline-none focus:border-cyan-400" style="width:280px;flex-shrink:0">
      </div>
      <div id="kb-list"></div>`;
    document.getElementById('panes').appendChild(pane);
    pane.querySelector('#kb-search').addEventListener('input', e => { kb.query = e.target.value.trim().toLowerCase(); renderTechniques(); });
    pane.addEventListener('click', e => {
      const copy = e.target.closest('[data-kb-copy]');
      if (copy) { copyAttackCommand(copy.closest('.kb-example').querySelector('pre').textContent); copy.textContent = 'Copied'; setTimeout(() => { copy.textContent = 'Copy'; }, 1500); return; }
      const head = e.target.closest('[data-kb-open]');
      if (head) { const id = head.dataset.kbOpen; kb.open.has(id) ? kb.open.delete(id) : kb.open.add(id); renderTechniques(); document.querySelector(`[data-kb-open="${id}"]`)?.focus(); }
    });
  }
  pane.classList.remove('hidden'); pane.style.display = '';
  kb.layer = layer; kb.query = ''; kb.open.clear(); document.getElementById('kb-search').value = '';
  await loadTactics();
  renderTechniques();
}
// Tactics and techniques that have examples in the layer
function layerTactics(layer) {
  return kb.tactics.map(t => ({
    ...t, techniques: t.techniques.map(q => ({ ...q, examples: q.examples.filter(e => e.layer === layer) })).filter(q => q.examples.length)
  })).filter(t => t.techniques.length);
}
function renderTechniques() {
  const tactics = layerTactics(kb.layer);
  if (!tactics.some(t => t.key === kb.tactic)) kb.tactic = tactics[0].key;
  const tabs = document.getElementById('techniques-tabs');
  tabs.innerHTML = tactics.map(t => `<button type="button" data-kb-tactic="${t.key}" class="whitespace-nowrap ${!kb.query && t.key === kb.tactic ? 'text-cyan-300 border-b-2 border-cyan-300' : 'nav-inactive hover:text-cyan-400'}">${kbEsc(t.name)}</button>`).join('');
  tabs.querySelectorAll('button').forEach(b => { b.onclick = () => { kb.tactic = b.dataset.kbTactic; kb.query = ''; kb.open.clear(); document.getElementById('kb-search').value = ''; renderTechniques(); }; });
  const hit = t => !kb.query || [t.name, t.id, ...t.examples.flatMap(e => [e.title, e.text, e.code])].join(' ').toLowerCase().includes(kb.query);
  // search looks through every tactic of the open layer, otherwise only the open tactic is shown
  const shown = tactics.filter(t => kb.query || t.key === kb.tactic).map(t => ({ ...t, techniques: t.techniques.filter(hit) })).filter(t => t.techniques.length);
  const link = t => `<a href="${t.url}" target="_blank" rel="noopener" class="ml-2 text-xs font-mono font-normal text-cyan-400 hover:underline whitespace-nowrap" title="Open on attack.mitre.org">${t.key} ↗</a>`;
  const current = tactics.find(t => t.key === kb.tactic);
  document.getElementById('kb-head').innerHTML = kb.query
    ? '<h2>Search results</h2><p class="text-sm text-gray-400 mt-1">All tactics</p>'
    : `<p class="text-sm text-gray-300">${kbEsc(current.text)}${link(current)}</p>`;
  document.getElementById('kb-list').innerHTML = shown.map(t => `
    <section class="mb-6">
      ${kb.query ? `<h3 class="text-sm font-semibold text-gray-300 mb-2">${kbEsc(t.name)}${link(t)}</h3>` : ''}
      <div class="space-y-2">${t.techniques.map(kbTechnique).join('')}</div>
    </section>`).join('') || '<p class="text-sm text-gray-400">Nothing found. Try another word, for example “CloudTrail” or “kubectl”.</p>';
}
function kbTechnique(t) {
  const open = kb.open.has(t.id);
  return `
    <div class="bg-gray-800 rounded-lg kb-card">
      <div class="flex items-center gap-4 px-4 py-3">
        <button type="button" class="kb-head" data-kb-open="${t.id}" aria-expanded="${open}">
          <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="#5BA8D0" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round" style="transform:rotate(${open ? 90 : 0}deg);flex-shrink:0"><path d="M9 5l7 7-7 7"/></svg>
          <span class="text-sm font-semibold text-gray-200">${kbEsc(t.name)}</span>
        </button>
        <a href="${t.url}" target="_blank" rel="noopener" class="text-xs font-mono text-cyan-400 hover:underline whitespace-nowrap" title="Open on attack.mitre.org">${t.id} ↗</a>
      </div>
      ${open ? `<div class="px-4 pb-4 space-y-3">${t.examples.map(e => `
        <div class="kb-example bg-gray-900 rounded-md border border-gray-700 px-4 py-3">
          <div class="flex items-start justify-between gap-4">
            <div><div class="text-sm font-semibold text-gray-200">${kbEsc(e.title)}</div><p class="text-sm text-gray-400 mt-1 whitespace-pre-line">${kbEsc(e.text)}</p></div>
            <button type="button" data-kb-copy class="text-xs text-gray-400 hover:text-cyan-300">Copy</button>
          </div>
          <pre class="mt-3 text-sm text-gray-200 font-mono" style="overflow:auto;max-height:320px">${kbEsc(e.code)}</pre>
        </div>`).join('')}</div>` : ''}
    </div>`;
}
