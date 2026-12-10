# CLAUDE.md — think-cnap (self-hosted)

Self-hosted edition of ThinkCNAP, a security maturity assessment for AWS and Kubernetes, packaged as a Helm chart that anyone can deploy in their own cluster. The SaaS edition lives in the sibling repo `../think-cnap-saas` (Cloudflare Pages + D1). Catalog changes (measures, controls, texts) go to **both** repos; user-facing docs are in `README.md`.

## Layout

```
app/server.js        Express: all API routes and static files from app/public/
app/security.js      PBKDF2 (600k), JWT HS256, email validation, first-run admin bootstrap
app/migrate.js       applies pending sql/migrations on app start (tracked in schema_migrations)
app/mailer.js        SMTP (optional; without it email verification and password reset are off)
app/public/          frontend, ported from the SaaS public/
sql/migrations/      PostgreSQL migrations, numbered 0001_...
sql/seed-data/       catalog for fresh installs
scripts/init-db-postgres.sh   DB container first start: migrations, then seeds, then sequence alignment
scripts/inject-env.sh         app entrypoint: injects GOOGLE_CLIENT_ID into HTML, starts the server
docker/Dockerfile, Dockerfile.db   app image (includes sql/migrations), PostgreSQL 16 image
charts/              Helm chart (single pod: app + database containers, PVC)
```

## How the database gets its data

- **Fresh install:** the DB container runs every migration, then the seed files. Catalog tables are still empty while migrations run, so catalog migrations insert nothing there; the seeds hold the current catalog.
- **Upgrade:** the app runs only the migrations missing from `schema_migrations`. The seeds are not re-applied.

So every catalog change needs both:
1. **A migration** for existing installs: `INSERT ... SELECT ... FROM security_controls WHERE code = ... ON CONFLICT (measure_id) DO NOTHING` plus a default `scoring` row guarded by `WHERE EXISTS ... AND NOT EXISTS`. Update or delete a measure only while its text is still the shipped default (`AND measure = '<old text>'`), so admin edits survive. It must be safe to re-run.
2. **Seed rows** in `sql/seed-data/action_items.sql` (explicit `id`, `control_id`) and `scoring_default.sql`.

A fresh install and an upgrade from `main` must end with identical catalog rows.

Schema differences from SaaS: scoring columns are `before_score` / `maturity_score` / `goal_score` (SaaS: `initial_maturity` / `present_maturity` / `desired_maturity`); `users.is_admin` is BOOLEAN; `scoring.is_default` is INTEGER 0/1.

## Auth and security

- Browser sessions are a Bearer JWT kept in localStorage. The SaaS HttpOnly cookie sessions and rate limiting are **not** ported yet.
- `JWT_SECRET` must be at least 32 characters; the app and chart refuse to start otherwise.
- No password is baked into the image. `ensureAdminUser()` creates the first admin from `ADMIN_EMAIL` / `ADMIN_PASSWORD` (Helm generates and stores the password) and rotates the legacy default `thinkcnap`.

## Release

- Push to `main` touching `app/`, `sql/`, `scripts/` or `docker/` builds images to ghcr.io with tag `latest`; the chart defaults to `latest`.
- Push to `main` touching `charts/` packages the chart to `gh-pages` (the Helm repo). Bump `charts/Chart.yaml` `version` on every chart change, and describe breaking changes in `README.md` → Upgrading.
