// Catalog helpers for the API.

// 4C model: every control belongs to one layer. The order here is the display order.
const LAYERS = ['cloud', 'cluster', 'container', 'code'];

// ORDER BY expression for a column that holds a layer
const layerOrder = column =>
  `CASE ${column} ${LAYERS.map((layer, i) => `WHEN '${layer}' THEN ${i}`).join(' ')} END`;

// Maturity values: -2 = not applicable, -1 = not assessed, 0..3 = level.
const NOT_ASSESSED = -1;
const NOT_APPLICABLE = -2;

// IDs of all measures. IDs sent by clients are checked against it before saving.
async function knownMeasureIds(pool) {
  const { rows } = await pool.query('SELECT measure_id FROM action_items');
  return new Set(rows.map(row => row.measure_id));
}

module.exports = { LAYERS, layerOrder, NOT_ASSESSED, NOT_APPLICABLE, knownMeasureIds };
