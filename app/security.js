// Password hashing, JWT and first-run admin bootstrap.
const crypto = require('crypto');
const { promisify } = require('util');

const pbkdf2 = promisify(crypto.pbkdf2);

// ---------------------------------------------------------------------------
// Passwords: PBKDF2-SHA256, stored as "pbkdf2$<iterations>$<salt b64>$<hash b64>".
// Legacy rows hold unsalted SHA-256 hex; they still verify and report needsRehash.
// ---------------------------------------------------------------------------

const PBKDF2_ITERATIONS = 600000; // OWASP recommendation for PBKDF2-HMAC-SHA256
const LEGACY_SHA256_RE = /^[0-9a-f]{64}$/;

// SHA-256 of "thinkcnap" — the password older releases seeded for admin@thinkcnap.local
const LEGACY_DEFAULT_ADMIN_HASH = 'ebf6ee48748ed047906e9d8b011a28e04cec8866aabfd9d23ce4bbb341422822';

async function hashPassword(password) {
  const salt = crypto.randomBytes(16);
  const hash = await pbkdf2(password, salt, PBKDF2_ITERATIONS, 32, 'sha256');
  return `pbkdf2$${PBKDF2_ITERATIONS}$${salt.toString('base64')}$${hash.toString('base64')}`;
}

// Returns { valid, needsRehash }.
async function verifyPassword(password, stored) {
  if (typeof password !== 'string' || !password || typeof stored !== 'string' || !stored) {
    return { valid: false, needsRehash: false };
  }

  if (stored.startsWith('pbkdf2$')) {
    const [, iterStr, saltB64, hashB64] = stored.split('$');
    const iterations = parseInt(iterStr, 10);
    if (!iterations || !saltB64 || !hashB64) return { valid: false, needsRehash: false };
    const expected = Buffer.from(hashB64, 'base64');
    const actual = await pbkdf2(password, Buffer.from(saltB64, 'base64'), iterations, expected.length, 'sha256');
    const valid = actual.length === expected.length && crypto.timingSafeEqual(actual, expected);
    return { valid, needsRehash: valid && iterations < PBKDF2_ITERATIONS };
  }

  if (LEGACY_SHA256_RE.test(stored)) {
    const actual = Buffer.from(crypto.createHash('sha256').update(password).digest('hex'));
    const valid = crypto.timingSafeEqual(actual, Buffer.from(stored));
    return { valid, needsRehash: valid };
  }

  return { valid: false, needsRehash: false };
}

// ---------------------------------------------------------------------------
// JWT (HS256)
// ---------------------------------------------------------------------------

const JWT_TTL_SECONDS = 24 * 60 * 60;

function signJWT(payload, secret) {
  const now = Math.floor(Date.now() / 1000);
  const header = Buffer.from(JSON.stringify({ alg: 'HS256', typ: 'JWT' })).toString('base64url');
  const body = Buffer.from(JSON.stringify({ ...payload, iat: now, exp: now + JWT_TTL_SECONDS })).toString('base64url');
  const signature = crypto.createHmac('sha256', secret).update(`${header}.${body}`).digest('base64url');
  return `${header}.${body}.${signature}`;
}

// Returns the payload, or null for any invalid / expired / malformed token.
function verifyJWT(token, secret) {
  if (typeof token !== 'string' || !secret) return null;
  try {
    const parts = token.split('.');
    if (parts.length !== 3) return null;
    const [encodedHeader, encodedPayload, encodedSignature] = parts;

    const header = JSON.parse(Buffer.from(encodedHeader, 'base64url').toString('utf8'));
    if (header.alg !== 'HS256') return null;

    const expected = crypto.createHmac('sha256', secret).update(`${encodedHeader}.${encodedPayload}`).digest();
    const actual = Buffer.from(encodedSignature, 'base64url');
    if (actual.length !== expected.length || !crypto.timingSafeEqual(actual, expected)) return null;

    const payload = JSON.parse(Buffer.from(encodedPayload, 'base64url').toString('utf8'));
    if (typeof payload.exp !== 'number' || payload.exp < Math.floor(Date.now() / 1000)) return null;
    return payload;
  } catch {
    return null;
  }
}

// ---------------------------------------------------------------------------
// Input validation
// ---------------------------------------------------------------------------

const EMAIL_RE = /^[A-Za-z0-9.!#$%&'*+/=?^_`{|}~-]+@[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?(?:\.[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?)+$/;

function isValidEmail(value) {
  if (typeof value !== 'string') return false;
  const email = value.trim();
  return email.length <= 254 && EMAIL_RE.test(email);
}

// ---------------------------------------------------------------------------
// First-run admin bootstrap
//
// No password is baked into the image. On start:
//   - if no admin exists, create ADMIN_EMAIL with ADMIN_PASSWORD (Helm generates
//     a random one and stores it in a Secret); without ADMIN_PASSWORD a random
//     password is generated and printed once to the log;
//   - any account still using the old well-known default password ("thinkcnap")
//     is rotated to ADMIN_PASSWORD (or a random one), so upgrades close the hole.
// ---------------------------------------------------------------------------

async function ensureAdminUser(pool, env = process.env) {
  const adminEmail = (env.ADMIN_EMAIL || 'admin@thinkcnap.local').trim();
  let password = env.ADMIN_PASSWORD || '';
  const passwordFromEnv = Boolean(password);
  const getPassword = () => {
    if (!password) password = crypto.randomBytes(18).toString('base64url');
    return password;
  };
  const announce = (action, email) => {
    if (passwordFromEnv) {
      console.log(`[admin] ${action} ${email}; password is ADMIN_PASSWORD (see the chart's NOTES for how to read it)`);
    } else {
      console.log(`[admin] ${action} ${email} with generated password: ${password}`);
      console.log('[admin] This password is shown only once. Sign in and change it.');
    }
  };

  const legacy = await pool.query('SELECT id, email FROM users WHERE password_hash = $1', [LEGACY_DEFAULT_ADMIN_HASH]);
  for (const row of legacy.rows) {
    await pool.query('UPDATE users SET password_hash = $1, updated_at = now() WHERE id = $2', [await hashPassword(getPassword()), row.id]);
    announce('Rotated the old default password for', row.email);
  }

  const admins = await pool.query('SELECT COUNT(*)::int AS n FROM users WHERE is_admin = TRUE');
  if (admins.rows[0].n > 0) return;

  const existing = await pool.query('SELECT id FROM users WHERE email = $1', [adminEmail]);
  if (existing.rows.length > 0) {
    await pool.query('UPDATE users SET is_admin = TRUE, updated_at = now() WHERE id = $1', [existing.rows[0].id]);
    console.log(`[admin] No admin found; promoted existing user ${adminEmail} to admin`);
    return;
  }

  await pool.query(
    `INSERT INTO users (email, name, password_hash, is_admin, email_verified, created_at, updated_at)
     VALUES ($1, 'admin', $2, TRUE, TRUE, now(), now())`,
    [adminEmail, await hashPassword(getPassword())]
  );
  announce('Created admin', adminEmail);
}

module.exports = { hashPassword, verifyPassword, signJWT, verifyJWT, isValidEmail, ensureAdminUser };
