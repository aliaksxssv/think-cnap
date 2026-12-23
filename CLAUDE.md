# CLAUDE.md — think-cnap (self-hosted)

Self-hosted edition of ThinkCNAP, a security maturity assessment by the 4C layers (Cloud, Cluster, Container, Code), packaged as a Helm chart that anyone can deploy in their own cluster. The SaaS edition lives in the sibling repo `../think-cnap-saas` (Cloudflare Pages + D1). Catalog changes (measures, controls, texts) go to **both** repos; user-facing docs are in `README.md`.

## Layout

```
app/server.js        Express: all API routes and static files from app/public/
app/catalog.js       layers, their order, known measure IDs, score validation
app/security.js      PBKDF2 (600k), JWT HS256, email validation, first-run admin bootstrap
app/database.js      waits for the database on app start, checks that its schema is current
app/mailer.js        SMTP (optional; without it email verification and password reset are off)
app/public/          frontend, ported from the SaaS public/
sql/schema.sql       PostgreSQL schema
sql/seed-data/       measure catalog and default scores
scripts/init-db-postgres.sh   DB container first start: schema, then seeds
scripts/inject-env.sh         app entrypoint: injects GOOGLE_CLIENT_ID into HTML, starts the server
docker/Dockerfile, Dockerfile.db   app image, PostgreSQL 16 image with schema and seeds
charts/              Helm chart (single pod: app + database containers, PVC)
```

## How the database gets its data

There are no migrations. On an empty volume the DB container runs `sql/schema.sql` and `sql/seed-data/*.sql` in one transaction. The app never changes the schema: `app/database.js` only waits for the database and refuses one from before chart 0.4.0.

- **Schema change:** edit `sql/schema.sql`. Databases that already exist do not get it, so describe what to do in `README.md` → Upgrading.
- **Catalog change:** edit `sql/seed-data/action_items.sql` (explicit `id`, `control_id`) and `scoring_default.sql`, or export all seed files from the SaaS catalog with `../think-cnap-saas/scripts/get-seed-data.sh sql/seed-data`. Existing installs change measures in the admin area.

A control belongs to a layer (`security_controls.layer`), and its code repeats across layers: look it up by (`code`, `layer`). Measure IDs from clients are checked with `knownMeasureIds()`, their scores with `parseScores()`; one invalid value rejects the whole save with 400. Request bodies are limited to 256 KB, reports to 512 KB. Maturity values: 0-3, -1 = not assessed, -2 = not applicable. The Knowledge Base page (MITRE ATT&CK techniques) reads `app/public/js/mitre-attack.json`.

Schema differences from SaaS: scoring columns are `before_score` / `maturity_score` / `goal_score` (SaaS: `initial_maturity` / `present_maturity` / `desired_maturity`); `users.is_admin` is BOOLEAN; `scoring.is_default` is INTEGER 0/1.

## Auth and security

- Browser sessions are a Bearer JWT kept in localStorage. The SaaS HttpOnly cookie sessions and rate limiting are **not** ported yet.
- `JWT_SECRET` must be at least 32 characters; the app and chart refuse to start otherwise.
- No password is baked into the image. `ensureAdminUser()` creates the first admin from `ADMIN_EMAIL` / `ADMIN_PASSWORD` (Helm generates and stores the password) and rotates the legacy default `thinkcnap`.

## Release

- Push to `main` touching `app/`, `sql/`, `scripts/` or `docker/` builds images to ghcr.io with tag `latest`; the chart defaults to `latest`.
- Push to `main` touching `charts/` packages the chart to `gh-pages` (the Helm repo). Bump `charts/Chart.yaml` `version` on every chart change, and describe breaking changes in `README.md` → Upgrading.
