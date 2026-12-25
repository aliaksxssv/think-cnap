# ThinkCNAP

ThinkCNAP is a security maturity assessment and attack simulation platform for AWS and Kubernetes. Teams score security measures in four layers (Cloud, Cluster, Container, Code), compare current and desired maturity, and plan improvements. This repository is the self-hosted edition: a Helm chart that runs the app and its PostgreSQL database in your own cluster.

## Features

- **Maturity assessment** by the 4C model (Cloud, Cluster, Container, Code) across 7 security domains, with Initial / Present / Desired scoring, impact and effort, and one radar for the overall picture
- **Attack Simulation**: MITRE ATT&CK techniques by layer with example commands, Helm install guide, a `values.yaml` generator, and a Report view for results sent back by the attack simulation job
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

The database is created in its final state on the first start: the schema and the measure catalog are loaded into an empty volume. Upgrading replaces the app and keeps your data; it does not change the schema or the catalog.

**Chart 0.5.0 and later start only on a database created by chart 0.4.0 or later.** With an older database the app stops with an error and leaves the data as it is. Either install into a new volume and start over, or, to keep your scores, first upgrade to the last version with migrations. Back up the database before that:

```bash
helm upgrade my-think-cnap https://aliaksxssv.github.io/think-cnap/.cr-release-packages/think-cnap-0.4.0.tgz \
  -n think-cnap -f my-values.yaml \
  --set image.tag=main-9f5fc60 --set database.image.tag=main-9f5fc60
```

Wait until the app is running, then upgrade to the current version.

## Attack Simulation Reports

In **Attack Simulation → Deployment → Settings**, generate a `values.yaml` for the [attack-simulation](https://github.com/aliaksxssv/attack-simulation) chart. It includes your API token, shown on the same page, and `REPORT_API_URL`, which points at this instance's `/attack-simulation-report` endpoint. The URL must be reachable from the attack simulation job; when both run in the same cluster you can use the service address, e.g. `http://my-think-cnap.think-cnap.svc/attack-simulation-report`.

## Integrations API

Authenticate with the API token from **Attack Simulation → Deployment → Settings**. You can regenerate it there; the old one then stops working.

```bash
# Read maturity data, all layers (-1 = not assessed, -2 = not applicable)
curl -H "Authorization: Bearer $TOKEN" http://localhost:8080/api/integrations/get-user-maturity

# Update a single measure
curl -X POST -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
  -d '{"measure_id": "SEC01-BP01-CLOUD-001", "present_maturity": 2}' \
  http://localhost:8080/api/integrations/update-measure
```

Maturity values are integers from -2 to 3, `impact` and `effort` are `low`, `medium` or `high`. Fields you leave out keep their value.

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
- **Database Container**: PostgreSQL 16; creates the schema and loads the measure catalog on first start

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

