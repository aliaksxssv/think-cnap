// Click a counter under the domain tabs to see only those measures. Click again to see all.
// The filter stays on when switching domains and layers, so one can walk through everything not assessed.
let stateFilter = null;
const FILTER_TEXT = { scored: 'assessed', todo: 'not assessed', na: 'not applicable' };
const FILTER_EMPTY = { scored: 'Nothing is assessed in this domain yet.', todo: 'Nothing left to assess in this domain.', na: 'No measures are marked as not applicable in this domain.' };
// Partly filled measures belong to "not assessed", as in the counter
const filterGroup = st => st === 'partial' ? 'todo' : st;
function applyStateFilter(root = document) {
  root.querySelectorAll('.domain-measures').forEach(list => {
    let shown = 0;
    list.querySelectorAll('[data-control]').forEach(control => {
      let n = 0;
      control.querySelectorAll('[data-measure-card]').forEach(card => {
        const on = !stateFilter || filterGroup(card.dataset.state) === stateFilter;
        card.hidden = !on; if (on) n++;
      });
      control.hidden = !n; shown += n;
    });
    const empty = list.querySelector('.filter-empty');
    empty.hidden = shown > 0;
    empty.querySelector('span').textContent = FILTER_EMPTY[stateFilter] || '';
  });
  markStateFilter(root);
}
// A measure that no longer matches the filter leaves the list, but not at once: the new badge is
// visible for a moment, and another change on the same card restarts the wait.
let settleTimer;
function settleStateFilter() {
  clearTimeout(settleTimer);
  document.querySelectorAll('.is-leaving').forEach(card => card.classList.remove('is-leaving'));
  if (!stateFilter) return;
  settleTimer = setTimeout(() => {
    document.querySelectorAll('[data-measure-card]').forEach(card => card.classList.toggle('is-leaving', filterGroup(card.dataset.state) !== stateFilter));
    settleTimer = setTimeout(() => {
      document.querySelectorAll('.is-leaving').forEach(card => card.classList.remove('is-leaving'));
      applyStateFilter();
    }, 250);
  }, 700);
}
function markStateFilter(root = document) {
  root.querySelectorAll('.domain-progress').forEach(box => {
    box.classList.toggle('is-filtered', !!stateFilter);
    box.querySelectorAll('[data-state-filter]').forEach(b => {
      const on = b.dataset.stateFilter === stateFilter;
      b.setAttribute('aria-pressed', on);
      b.title = on ? 'Show all measures' : `Show only ${FILTER_TEXT[b.dataset.stateFilter]} measures`;
    });
  });
}
document.addEventListener('click', e => {
  const b = e.target.closest('[data-state-filter]');
  if (b) stateFilter = stateFilter === b.dataset.stateFilter ? null : b.dataset.stateFilter;
  else if (e.target.closest('[data-filter-clear]')) stateFilter = null;
  else return;
  applyStateFilter();
});
