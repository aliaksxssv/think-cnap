// Catalog helpers for the API.

// 4C model: every control belongs to one layer. The order here is the display order.
const LAYERS = ['cloud', 'cluster', 'container', 'code'];

// ORDER BY expression for a column that holds a layer
const layerOrder = column =>
  `CASE ${column} ${LAYERS.map((layer, i) => `WHEN '${layer}' THEN ${i}`).join(' ')} END`;

// Maturity values: -2 = not applicable, -1 = not assessed, 0..3 = level.
const NOT_ASSESSED = -1;
const NOT_APPLICABLE = -2;

const IMPACT_EFFORT = ['low', 'medium', 'high'];
const MATURITY_FIELDS = ['initial_maturity', 'present_maturity', 'desired_maturity'];
const MAX_LEVEL = 3;

// Checks the scores of one measure sent by a client. Returns { values } with the fields that were
// sent, or { error }. Empty fields count as not sent; "2" is accepted as 2.
function parseScores(input) {
  if (input === null || typeof input !== 'object' || Array.isArray(input)) return { error: 'scores must be an object' };
  const isEmpty = value => value === undefined || value === null || value === '';
  const values = {};
  for (const field of ['impact', 'effort']) {
    if (isEmpty(input[field])) continue;
    if (!IMPACT_EFFORT.includes(input[field])) return { error: `${field} must be one of: ${IMPACT_EFFORT.join(', ')}` };
    values[field] = input[field];
  }
  for (const field of MATURITY_FIELDS) {
    if (isEmpty(input[field])) continue;
    const value = typeof input[field] === 'string' && /^-?\d$/.test(input[field]) ? Number(input[field]) : input[field];
    if (!Number.isInteger(value) || value < NOT_APPLICABLE || value > MAX_LEVEL) {
      return { error: `${field} must be an integer from ${NOT_APPLICABLE} to ${MAX_LEVEL}` };
    }
    values[field] = value;
  }
  return { values };
}

// Scores of a measure that has none yet
const EMPTY_SCORES = {
  impact: 'medium',
  effort: 'medium',
  initial_maturity: NOT_ASSESSED,
  present_maturity: NOT_ASSESSED,
  desired_maturity: NOT_ASSESSED
};

// IDs of all measures. IDs sent by clients are checked against it before saving.
async function knownMeasureIds(pool) {
  const { rows } = await pool.query('SELECT measure_id FROM action_items');
  return new Set(rows.map(row => row.measure_id));
}

module.exports = { LAYERS, layerOrder, NOT_ASSESSED, NOT_APPLICABLE, knownMeasureIds, parseScores, EMPTY_SCORES };
