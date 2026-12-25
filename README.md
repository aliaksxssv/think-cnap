# ThinkCNAP

See how mature the security of your cloud-native platform is, and decide what to improve first.

![4C Radar with present and desired maturity](images/thinkcnap_preview.png)

- **Assess** over a hundred security measures in four layers: Cloud, Cluster, Container, Code
- **Compare** where you are with where you want to be, on one radar
- **Test your detection** with real MITRE ATT&CK techniques in your own cluster
- **Automate** with an API for scripts and AI agents

**The fastest way to try it is [thinkcnap.org](https://thinkcnap.org), nothing to install.** This repository is the self-hosted edition: your data stays in your Kubernetes cluster.

## Install

You need Kubernetes, Helm 3.14 or newer and a storage class for a small volume.

```bash
helm repo add think-cnap https://aliaksxssv.github.io/think-cnap
helm install think-cnap think-cnap/think-cnap -n think-cnap --create-namespace \
  --set database.password="$(openssl rand -hex 24)" \
  --set secrets.jwtSecret="$(openssl rand -hex 32)"
```

Helm prints how to open the app and where to find the admin password. Email, Google sign-in, existing secrets and other options are described in [`charts/values.yaml`](charts/values.yaml).

## Use

1. Open a layer and set three levels for each measure: **Initial**, **Present** and **Desired**. Mark what does not apply to you.
2. Look at the **4C Radar**: the widest gap between Present and Desired shows where to start.
3. Run an **[attack simulation](https://github.com/aliaksxssv/attack-simulation)** to check that your tools notice an attack. The app prepares the settings for you.

Prefer to answer questions? [cloud-security-mindset](https://github.com/aliaksxssv/cloud-security-mindset) runs the assessment as a conversation with Claude. Set `THINKCNAP_URL` to the address of your instance.

## API

The token is in the app: **Attack Simulation → Deployment → Settings**.

```bash
curl -H "Authorization: Bearer $TOKEN" $URL/api/integrations/get-user-maturity

curl -X POST -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
  -d '{"measure_id": "SEC01-BP01-CLOUD-001", "present_maturity": 2}' \
  $URL/api/integrations/update-measure
```

Levels: 0 to 3, `-1` not assessed, `-2` not applicable. Fields you leave out keep their value.

## Upgrading

```bash
helm repo update
helm upgrade think-cnap think-cnap/think-cnap -n think-cnap --reset-then-reuse-values
```

Your data is kept. A database created before chart 0.4.0 has to go through [chart 0.4.0](https://aliaksxssv.github.io/think-cnap/.cr-release-packages/think-cnap-0.4.0.tgz) first, with `image.tag` and `database.image.tag` set to `main-9f5fc60`. Back it up before that.
