// Waits for the database on app start. The database container creates the schema and loads the
// catalog itself (scripts/init-db-postgres.sh); the app never changes the schema.
const sleep = ms => new Promise(resolve => setTimeout(resolve, ms));

async function waitForDatabase(pool, { retries = 30, delayMs = 2000 } = {}) {
  for (let attempt = 1; ; attempt++) {
    try {
      await pool.query('SELECT 1');
      break;
    } catch (error) {
      if (attempt === retries) throw error;
      console.log(`Waiting for database (${attempt}/${retries}): ${error.message}`);
      await sleep(delayMs);
    }
  }

  // The postgres image runs first-time init with TCP disabled, so once we are connected it has finished
  const { rows } = await pool.query(
    `SELECT 1 FROM information_schema.columns
     WHERE table_schema = 'public' AND table_name = 'security_controls' AND column_name = 'layer'`
  );
  if (rows.length === 0) {
    throw new Error('The database is empty or was created by a version before chart 0.4.0. See "Upgrading" in the README.');
  }
}

module.exports = { waitForDatabase };
