# ThinkCNAP

ThinkCNAP is a security maturity assessment and attack simulation platform for AWS and Kubernetes. Teams score security measures in four layers (Cloud, Cluster, Container, Code), compare current and desired maturity, and plan improvements. This repository is the self-hosted edition: a Helm chart that runs the app and its PostgreSQL database in your own cluster.

## Features

- **Maturity assessment** by the 4C model (Cloud, Cluster, Container, Code) across 7 security domains, with Initial / Present / Desired scoring, impact and effort, and one radar for the overall picture
- **Attack Simulation**: selected MITRE ATT&CK techniques with example commands, Helm install guide, a `values.yaml` generator, and a Report view for results sent back by the attack simulation job
- **Integrations API**: per-user API token for reading and updating maturity data from scripts and agents
- **Mobile app**: phones and tablets get a mobile-optimized PWA automatically
- **Anonymous mode**: try the assessment without an account (scores stay in the browser)
- **Admin area** for managing users, domains, controls and measures

## Application Preview

![ThinkCNAP application screenshot](images/thinkcnap_preview.png)

## SaaS Version

Looking for a hosted option? The SaaS version is available at https://thinkcnap.org.

## Prerequisites

- Kubernetes cluster (1.19+)
- Helm 3.0+
- `kubectl` configured
- Persistent volume support

## Installation

### 1. Set Required Values

Create a `my-values.yaml` file with required configuration:

```yaml
# Database password (REQUIRED)
database:
  password: "your-secure-password-here"

secrets:
  # JWT secret for signing auth tokens (REQUIRED, at least 32 characters)
  # Generate with: openssl rand -base64 48
  jwtSecret: "<output of openssl rand -base64 48>"
  # Google OAuth Client ID (optional; empty disables Google Sign-In)
  googleClientId: ""

# Initial admin account (optional; the password is generated when empty)
admin:
  email: "admin@thinkcnap.local"
  password: ""
```

#### Optional: email (verification and password reset)

Without SMTP, users can sign in right after sign-up and the "Forgot Password?" link is hidden; admins can still reset passwords. To enable email verification and self-service password reset:

```yaml
appUrl: "https://thinkcnap.example.com"   # used to build links in emails
smtp:
  host: "smtp.example.com"
  port: 587
  secure: false
  user: "thinkcnap"
  from: "ThinkCNAP <noreply@example.com>"
secrets:
  smtpPassword: "your-smtp-password"
```

### 2. Install the Chart

**From Helm repository:**
```bash
helm repo add think-cnap https://aliaksxssv.github.io/think-cnap
helm repo update
helm install my-think-cnap think-cnap/think-cnap \
  --namespace think-cnap \
  --create-namespace \
  -f my-values.yaml
```

### 3. Access the Application

```bash
kubectl port-forward svc/my-think-cnap 8080:80 -n think-cnap
# Open http://localhost:8080
```

## Upgrading

```bash
helm repo update
helm upgrade my-think-cnap think-cnap/think-cnap -n think-cnap -f my-values.yaml
```

Database migrations run automatically when the app container starts, so existing installs receive new tables and catalog updates (new measures, updated texts) without losing data. Catalog texts you edited in the admin area are not overwritten.

### Upgrading to chart 0.4.0

- **Measures are grouped into four layers**: Cloud, Cluster, Container and Code instead of AWS and Kubernetes. Migration `0012_layers.sql` moves the catalog and keeps all user scores. Your own Kubernetes measures go to the Cluster layer; change the layer of a control in the admin area if needed.
- **Measure IDs change**, for example `SEC04-BP01-K8S-001` becomes `SEC04-BP01-CLUSTER-001`. The Integrations API still accepts the old IDs but returns the new ones.
- **One measure is removed**: `SEC01-BP07-K8S-001` merges into the other threat modeling measure, together with its score. It stays if you edited its text.
- **Code testing is split into three measures**: "Integrate security scanners into CI pipeline" (`SEC11-BP02-AWS-001`) becomes SCA, SAST and DAST (`SEC11-BP02-CODE-001` to `-003`). Its scores are copied to all three; review them after upgrading. If you edited the measure, it stays as it is.
- "N/A" from earlier versions now reads as "Not assessed". "Not applicable" is a separate state.
- MITRE ATT&CK techniques are shown on a page under Attack Simulation. Links between measures and techniques, and editing techniques in the admin area, are gone. The old tables stay in the database, but the app no longer reads them.
- Back up the database before upgrading; the previous version does not know the new measure IDs.

### Upgrading to chart 0.3.0

- **`secrets.jwtSecret` must be at least 32 characters.** The chart and the app refuse to start with a shorter one. Generate a new value with `openssl rand -base64 48`; all users are signed out once.
- **The well-known default admin password (`thinkcnap`) is rotated.** On first start after the upgrade, any account still using it gets the new admin password (see [Admin Account](#admin-account)).
- **AI measures are removed.** Migration `0004_remove_ai.sql` deletes AI measures together with their scores; the assessment now covers AWS and Kubernetes.
- Passwords are now stored with salted PBKDF2. Existing passwords keep working and are upgraded on each user's next sign-in.
- Email verification links no longer sign the user in; they confirm the address and the user signs in with their password.

## Attack Simulation Reports

In **Attack Simulation → Settings**, generate a `values.yaml` for the [attack-simulation](https://github.com/aliaksxssv/attack-simulation) chart. It includes your API token (from **Integrations → API Token**) and `REPORT_API_URL`, which points at this instance's `/attack-simulation-report` endpoint. The URL must be reachable from the attack simulation job; when both run in the same cluster you can use the service address, e.g. `http://my-think-cnap.think-cnap.svc/attack-simulation-report`.

## Integrations API

Authenticate with the API token from **Integrations → API Token**:

```bash
# Read maturity data, all layers (-1 = not assessed, -2 = not applicable)
curl -H "Authorization: Bearer $TOKEN" http://localhost:8080/api/integrations/get-user-maturity

# Update a single measure
curl -X POST -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
  -d '{"measure_id": "SEC01-BP01-CLOUD-001", "present_maturity": 2}' \
  http://localhost:8080/api/integrations/update-measure
```

`/api/integrations/get-user-aws-maturity` keeps working for existing scripts: it returns the Cloud and Code layers and reports not applicable as -1.

## Admin Account

On first start the app creates an admin account (`admin.email`, default `admin@thinkcnap.local`). No password is built into the image:

- If `admin.password` is set, it is used.
- Otherwise the chart generates a random password and stores it in the release Secret (kept across upgrades). Read it with:

  ```bash
  kubectl get secret my-think-cnap-secrets -n think-cnap -o jsonpath='{.data.adminPassword}' | base64 -d; echo
  ```

- With `secrets.existingSecret`, add an `adminPassword` key to that Secret. Without it, the app generates a password and prints it once to its log (`kubectl logs <pod> -c app | grep '\[admin\]'`).

The account is created only when no admin exists, so changing the value later does not change an existing password. Change it in the app after signing in.

## Architecture

Single pod with two containers:
- **App Container**: Web application (port 8080)
- **Database Container**: PostgreSQL 16 with automatic migrations and seed data

Shared persistent volume (500Mi default) for database storage.

## Troubleshooting

**Pod Stuck in Pending:**
```bash
kubectl describe pvc -n think-cnap
kubectl get storageclass
```

**Database Not Initialized:**
```bash
kubectl logs <pod-name> -c database -n think-cnap
```

**Application Not Reachable:**
```bash
kubectl get svc -n think-cnap
kubectl port-forward svc/my-think-cnap 8080:80 -n think-cnap
```

**Access Database:**
```bash
POD=$(kubectl get pod -l app.kubernetes.io/name=think-cnap -n think-cnap -o jsonpath='{.items[0].metadata.name}')
kubectl exec -it $POD -c database -n think-cnap -- psql -U thinkcnap -d thinkcnap
```

