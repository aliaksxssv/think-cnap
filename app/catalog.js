// Catalog helpers for the API.

// 4C model: every control belongs to one layer. The order here is the display order.
const LAYERS = ['cloud', 'cluster', 'container', 'code'];

// ORDER BY expression for a column that holds a layer
const layerOrder = column =>
  `CASE ${column} ${LAYERS.map((layer, i) => `WHEN '${layer}' THEN ${i}`).join(' ')} END`;

// Maturity values: -2 = not applicable, -1 = not assessed, 0..3 = level.
const NOT_ASSESSED = -1;
const NOT_APPLICABLE = -2;

// Returns a function that turns a measure ID sent by a client into the current one, or null if
// there is no such measure. IDs from before the 4C model (SEC04-BP01-K8S-001) are still sent by
// integrations and open tabs; measure_id_aliases maps them.
async function measureIdResolver(pool) {
  const [items, aliases] = await Promise.all([
    pool.query('SELECT measure_id FROM action_items'),
    pool.query('SELECT old_id, new_id FROM measure_id_aliases')
  ]);
  const current = new Set(items.rows.map(row => row.measure_id));
  const renamed = new Map(aliases.rows.map(row => [row.old_id, row.new_id]));
  return id => {
    if (current.has(id)) return id;
    const newId = renamed.get(id);
    return newId && current.has(newId) ? newId : null;
  };
}

module.exports = { LAYERS, layerOrder, NOT_ASSESSED, NOT_APPLICABLE, measureIdResolver };
