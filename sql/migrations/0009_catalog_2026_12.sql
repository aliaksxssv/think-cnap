-- Catalog update 2026-12: clearer names and scope for six measures, new measure SEC08-BP02-K8S-001
-- (encrypt cluster node volumes), and catch-up with the SaaS catalog: SEC01-BP04-AWS-002 and
-- SEC05-BP02-AWS-002 (ZTNA) added, SEC05-BP02-AWS-001 / SEC05-BP03-AWS-001 / SEC05-BP03-AWS-002 renamed.
-- Texts are changed only while they are still the shipped default, so admin edits survive.
-- Safe on fresh installs (no controls yet -> nothing inserted; seed data already current) and on re-run.

UPDATE action_items SET measure = 'MITIGATION: Bootstrap every cluster with a security baseline', comment = 'Every cluster, including newly created ones, automatically gets a standard set of security tooling: a runtime security agent, an admission controller and a Kubernetes security posture (KSPM) scanner. The tooling is rolled out centrally, without manual steps, for example by enabling it at the account level (such as GuardDuty runtime monitoring), as managed cluster add-ons, or through GitOps. The admission rules themselves stay in the separate admission controller measure (SEC04-BP04-K8S-002).'
WHERE measure_id = 'SEC01-BP06-K8S-001' AND measure = 'MITIGATION: Enforce standard controls as policy-as-code admission rules' AND comment = 'The Kubernetes equivalent of auto-enable is admission control. A policy evaluated on every apply covers workloads that do not exist yet, which is the only way coverage stays at 100% as teams add namespaces and deployments.

Use Kyverno, OPA Gatekeeper or the built-in ValidatingAdmissionPolicy to enforce the baseline: no privileged containers or host namespaces, resource limits present, images from allowlisted registries. Ship the policies themselves through GitOps so the control set is reviewable and reproducible rather than applied by hand.

Start every policy in Audit, measure the violation rate, then switch to Enforce. A policy that blocks deployments the day it ships gets an exclusion carved around it and is never tightened again.';

UPDATE action_items SET measure = 'DETECTION: Configure Kubernetes API audit logging'
WHERE measure_id = 'SEC04-BP01-K8S-001' AND measure = 'DETECTION: Configure Kubernetes audit logging';

UPDATE action_items SET measure = 'DETECTION: Ensure 24/7 triage and response to security alerts', comment = 'Security alerts are triaged and responded to around the clock. This can be done by an in-house SOC team, an external managed detection and response (MDR) provider, or AI agents that investigate alerts on their own and escalate complex cases to people. There are clear roles and a defined escalation path to humans.'
WHERE measure_id = 'SEC10-BP01-AWS-001' AND measure = 'DETECTION: Build the Security Operations Center' AND comment = 'Define team responsibilities and scope.';

UPDATE action_items SET measure = 'DETECTION: Scan clusters for sensitive data', comment = 'Sensitive data is detected automatically in three places: on the cluster nodes'' file systems (including mounted volumes and hostPath mounts), inside containers and their logs, and in network traffic between pods.'
WHERE measure_id = 'SEC07-BP03-K8S-001' AND measure = 'DETECTION: Inspect containers and pod-level network traffic for sensitive data' AND comment = 'Consider DSPM solution (e.g., soveren.io) to scan Kubernetes workloads for PII and PCI data.

Consider read-only file system for containers to reduce the risk of data exposure.';

UPDATE action_items SET measure = 'DETECTION: Discover sensitive data across all data stores', comment = 'Sensitive data is discovered and classified automatically in all data stores, not only object storage: S3 buckets, databases, EC2 volumes and snapshots, and analytics stores. Examples of tooling: Amazon Macie for S3; data security posture management (DSPM) platforms such as Wiz DSPM for databases, volumes and snapshots.'
WHERE measure_id = 'SEC07-BP03-AWS-001' AND measure = 'DETECTION: Automate data identification and classification in AWS' AND comment = 'Consider AWS Macie to detect resources with sensitive data.';

UPDATE action_items SET measure = 'MITIGATION: Allow only required traffic between network layers', comment = 'Use Security Groups and network ACLs to allow only required traffic between tiers. Deploy AWS Network Firewall to inspect and filter traffic at the VPC boundary.'
WHERE measure_id = 'SEC05-BP02-AWS-001' AND measure = 'MITIGATION: Control traffic flow within your network layers' AND comment = 'Deploy AWS Network Firewall, configure AWS Security Groups.';

UPDATE action_items SET measure = 'DETECTION: Implement Network Intrusion Detection System (IDS)'
WHERE measure_id = 'SEC05-BP03-AWS-001' AND measure = 'DETECTION: Implement Network Intrusion Detection System';

UPDATE action_items SET measure = 'MITIGATION: Implement Web Application Firewall (WAF)'
WHERE measure_id = 'SEC05-BP03-AWS-002' AND measure = 'MITIGATION: Implement Web Application Firewall';

INSERT INTO action_items (control_id, measure_id, measure, comment, tags)
SELECT id, 'SEC01-BP04-AWS-002', 'MITIGATION: Raise staff security awareness', 'Run simulated phishing campaigns and hold regular security awareness training.', 'aws'
FROM security_controls WHERE code = 'SEC01-BP04'
ON CONFLICT (measure_id) DO NOTHING;
INSERT INTO scoring (measure_id, user_id, impact, effort, before_score, maturity_score, goal_score, is_default)
SELECT 'SEC01-BP04-AWS-002', NULL, 'medium', 'low', -1, -1, -1, 1
WHERE EXISTS (SELECT 1 FROM action_items WHERE measure_id = 'SEC01-BP04-AWS-002')
  AND NOT EXISTS (SELECT 1 FROM scoring WHERE measure_id = 'SEC01-BP04-AWS-002' AND is_default = 1);

INSERT INTO action_items (control_id, measure_id, measure, comment, tags)
SELECT id, 'SEC05-BP02-AWS-002', 'MITIGATION: Implement Zero Trust Network Access (ZTNA)', 'Remote access to internal systems is granted per application, based on the user''s identity and the state of their device, instead of opening the whole network. A classic VPN implements this measure only partially, because once connected the user can reach the whole network. The measure is fully implemented with ZTNA.', 'aws'
FROM security_controls WHERE code = 'SEC05-BP02'
ON CONFLICT (measure_id) DO NOTHING;
INSERT INTO scoring (measure_id, user_id, impact, effort, before_score, maturity_score, goal_score, is_default)
SELECT 'SEC05-BP02-AWS-002', NULL, 'high', 'medium', -1, -1, -1, 1
WHERE EXISTS (SELECT 1 FROM action_items WHERE measure_id = 'SEC05-BP02-AWS-002')
  AND NOT EXISTS (SELECT 1 FROM scoring WHERE measure_id = 'SEC05-BP02-AWS-002' AND is_default = 1);

INSERT INTO action_items (control_id, measure_id, measure, comment, tags)
SELECT id, 'SEC08-BP02-K8S-001', 'MITIGATION: Encrypt cluster node volumes', 'All cluster node disks are encrypted at rest, both root and data volumes, including persistent volumes used by pods. Keys are kept in a managed key store, not on the node itself. The mechanism depends on the platform: the cloud provider''s disk encryption, LUKS or dm-crypt on self-managed servers, or encryption in the CSI storage driver. Encryption is on by default for new nodes and volumes.', 'kubernetes'
FROM security_controls WHERE code = 'SEC08-BP02'
ON CONFLICT (measure_id) DO NOTHING;
INSERT INTO scoring (measure_id, user_id, impact, effort, before_score, maturity_score, goal_score, is_default)
SELECT 'SEC08-BP02-K8S-001', NULL, 'high', 'medium', -1, -1, -1, 1
WHERE EXISTS (SELECT 1 FROM action_items WHERE measure_id = 'SEC08-BP02-K8S-001')
  AND NOT EXISTS (SELECT 1 FROM scoring WHERE measure_id = 'SEC08-BP02-K8S-001' AND is_default = 1);
