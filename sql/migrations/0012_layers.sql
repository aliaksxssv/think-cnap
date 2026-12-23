-- 4C model: every control belongs to a layer (cloud, cluster, container, code) and measure IDs carry it
-- (SEC04-BP01-K8S-001 -> SEC04-BP01-CLUSTER-001). A Well-Architected control whose measures span
-- several layers gets one row per layer, so look controls up by (code, layer).
-- User scores follow their measures. Measures and controls added in the admin area are kept: a
-- Kubernetes measure goes to the cluster layer, everything else stays where it is.
-- Texts change only while they are still the shipped default, so admin edits survive.
-- Safe on fresh installs (empty catalog -> only the schema and the ID list; seed data already current) and on re-run.

ALTER TABLE security_controls ADD COLUMN IF NOT EXISTS layer TEXT NOT NULL DEFAULT 'cloud'
  CHECK (layer IN ('cloud', 'cluster', 'container', 'code'));

-- Scores follow a renamed measure
ALTER TABLE scoring DROP CONSTRAINT IF EXISTS scoring_measure_id_fkey;
ALTER TABLE scoring ADD CONSTRAINT scoring_measure_id_fkey
  FOREIGN KEY (measure_id) REFERENCES action_items(measure_id) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE measure_ttp_relationships DROP CONSTRAINT IF EXISTS measure_ttp_relationships_measure_id_fkey;
ALTER TABLE measure_ttp_relationships ADD CONSTRAINT measure_ttp_relationships_measure_id_fkey
  FOREIGN KEY (measure_id) REFERENCES action_items(measure_id) ON DELETE CASCADE ON UPDATE CASCADE;

-- Old measure IDs are still accepted from integrations and browsers
CREATE TABLE IF NOT EXISTS measure_id_aliases (
  old_id TEXT PRIMARY KEY,
  new_id TEXT NOT NULL UNIQUE,
  layer TEXT NOT NULL
);
INSERT INTO measure_id_aliases (old_id, new_id, layer) VALUES
  ('SEC01-BP01-AWS-001', 'SEC01-BP01-CLOUD-001', 'cloud'),
  ('SEC01-BP01-K8S-001', 'SEC01-BP01-CLUSTER-001', 'cluster'),
  ('SEC01-BP01-K8S-002', 'SEC01-BP01-CONTAINER-002', 'container'),
  ('SEC01-BP01-K8S-003', 'SEC01-BP01-CLUSTER-003', 'cluster'),
  ('SEC01-BP01-K8S-004', 'SEC01-BP01-CONTAINER-004', 'container'),
  ('SEC01-BP02-AWS-001', 'SEC01-BP02-CLOUD-001', 'cloud'),
  ('SEC01-BP02-AWS-002', 'SEC01-BP02-CLOUD-002', 'cloud'),
  ('SEC01-BP02-K8S-001', 'SEC01-BP02-CLUSTER-001', 'cluster'),
  ('SEC01-BP03-AWS-001', 'SEC01-BP03-CLOUD-001', 'cloud'),
  ('SEC01-BP04-AWS-001', 'SEC01-BP04-CLOUD-001', 'cloud'),
  ('SEC01-BP04-AWS-002', 'SEC01-BP04-CLOUD-002', 'cloud'),
  ('SEC01-BP04-K8S-001', 'SEC01-BP04-CLUSTER-001', 'cluster'),
  ('SEC01-BP05-AWS-001', 'SEC01-BP05-CLOUD-001', 'cloud'),
  ('SEC01-BP05-K8S-001', 'SEC01-BP05-CLUSTER-001', 'cluster'),
  ('SEC01-BP06-AWS-001', 'SEC01-BP06-CLOUD-001', 'cloud'),
  ('SEC01-BP06-K8S-001', 'SEC01-BP06-CLUSTER-001', 'cluster'),
  ('SEC01-BP07-AWS-001', 'SEC01-BP07-CODE-001', 'code'),
  ('SEC01-BP08-AWS-001', 'SEC01-BP08-CLOUD-001', 'cloud'),
  ('SEC01-BP08-K8S-001', 'SEC01-BP08-CLUSTER-001', 'cluster'),
  ('SEC02-BP01-AWS-001', 'SEC02-BP01-CLOUD-001', 'cloud'),
  ('SEC02-BP02-AWS-001', 'SEC02-BP02-CLOUD-001', 'cloud'),
  ('SEC02-BP03-AWS-001', 'SEC02-BP03-CLOUD-001', 'cloud'),
  ('SEC02-BP03-AWS-002', 'SEC02-BP03-CODE-002', 'code'),
  ('SEC02-BP03-K8S-001', 'SEC02-BP03-CONTAINER-001', 'container'),
  ('SEC02-BP04-AWS-001', 'SEC02-BP04-CLOUD-001', 'cloud'),
  ('SEC02-BP05-AWS-001', 'SEC02-BP05-CLOUD-001', 'cloud'),
  ('SEC02-BP05-AWS-002', 'SEC02-BP05-CLOUD-002', 'cloud'),
  ('SEC02-BP06-AWS-001', 'SEC02-BP06-CLOUD-001', 'cloud'),
  ('SEC03-BP01-AWS-001', 'SEC03-BP01-CLOUD-001', 'cloud'),
  ('SEC03-BP01-K8S-001', 'SEC03-BP01-CLUSTER-001', 'cluster'),
  ('SEC03-BP02-AWS-001', 'SEC03-BP02-CLOUD-001', 'cloud'),
  ('SEC03-BP02-AWS-002', 'SEC03-BP02-CLOUD-002', 'cloud'),
  ('SEC03-BP02-K8S-001', 'SEC03-BP02-CODE-001', 'code'),
  ('SEC03-BP02-K8S-002', 'SEC03-BP02-CLUSTER-002', 'cluster'),
  ('SEC03-BP02-K8S-003', 'SEC03-BP02-CLUSTER-003', 'cluster'),
  ('SEC03-BP03-AWS-001', 'SEC03-BP03-CLOUD-001', 'cloud'),
  ('SEC03-BP03-K8S-001', 'SEC03-BP03-CLUSTER-001', 'cluster'),
  ('SEC03-BP04-AWS-001', 'SEC03-BP04-CLOUD-001', 'cloud'),
  ('SEC03-BP04-K8S-001', 'SEC03-BP04-CONTAINER-001', 'container'),
  ('SEC03-BP05-AWS-001', 'SEC03-BP05-CLOUD-001', 'cloud'),
  ('SEC03-BP06-AWS-001', 'SEC03-BP06-CLOUD-001', 'cloud'),
  ('SEC03-BP07-AWS-001', 'SEC03-BP07-CLOUD-001', 'cloud'),
  ('SEC03-BP08-AWS-001', 'SEC03-BP08-CLOUD-001', 'cloud'),
  ('SEC03-BP09-AWS-001', 'SEC03-BP09-CLOUD-001', 'cloud'),
  ('SEC04-BP01-AWS-001', 'SEC04-BP01-CLOUD-001', 'cloud'),
  ('SEC04-BP01-AWS-002', 'SEC04-BP01-CLOUD-002', 'cloud'),
  ('SEC04-BP01-K8S-001', 'SEC04-BP01-CLUSTER-001', 'cluster'),
  ('SEC04-BP02-AWS-001', 'SEC04-BP02-CLOUD-001', 'cloud'),
  ('SEC04-BP02-K8S-001', 'SEC04-BP02-CLUSTER-001', 'cluster'),
  ('SEC04-BP03-AWS-001', 'SEC04-BP03-CLOUD-001', 'cloud'),
  ('SEC04-BP03-AWS-002', 'SEC04-BP03-CLOUD-002', 'cloud'),
  ('SEC04-BP03-AWS-003', 'SEC04-BP03-CLOUD-003', 'cloud'),
  ('SEC04-BP03-K8S-001', 'SEC04-BP03-CLUSTER-001', 'cluster'),
  ('SEC04-BP03-K8S-002', 'SEC04-BP03-CLUSTER-002', 'cluster'),
  ('SEC04-BP04-AWS-001', 'SEC04-BP04-CLOUD-001', 'cloud'),
  ('SEC04-BP04-AWS-004', 'SEC04-BP04-CODE-004', 'code'),
  ('SEC04-BP04-K8S-001', 'SEC04-BP04-CLUSTER-001', 'cluster'),
  ('SEC04-BP04-K8S-002', 'SEC04-BP04-CLUSTER-002', 'cluster'),
  ('SEC05-BP01-AWS-001', 'SEC05-BP01-CLOUD-001', 'cloud'),
  ('SEC05-BP02-AWS-001', 'SEC05-BP02-CLOUD-001', 'cloud'),
  ('SEC05-BP02-AWS-002', 'SEC05-BP02-CLOUD-002', 'cloud'),
  ('SEC05-BP02-K8S-001', 'SEC05-BP02-CLUSTER-001', 'cluster'),
  ('SEC05-BP03-AWS-001', 'SEC05-BP03-CLOUD-001', 'cloud'),
  ('SEC05-BP03-AWS-002', 'SEC05-BP03-CLOUD-002', 'cloud'),
  ('SEC05-BP04-AWS-001', 'SEC05-BP04-CLOUD-001', 'cloud'),
  ('SEC06-BP01-AWS-001', 'SEC06-BP01-CLOUD-001', 'cloud'),
  ('SEC06-BP01-K8S-002', 'SEC06-BP01-CONTAINER-002', 'container'),
  ('SEC06-BP02-AWS-001', 'SEC06-BP02-CLOUD-001', 'cloud'),
  ('SEC06-BP02-K8S-002', 'SEC06-BP02-CONTAINER-002', 'container'),
  ('SEC06-BP03-AWS-001', 'SEC06-BP03-CLOUD-001', 'cloud'),
  ('SEC06-BP03-AWS-002', 'SEC06-BP03-CLOUD-002', 'cloud'),
  ('SEC06-BP04-AWS-001', 'SEC06-BP04-CLOUD-001', 'cloud'),
  ('SEC06-BP04-K8S-002', 'SEC06-BP04-CONTAINER-002', 'container'),
  ('SEC06-BP05-AWS-001', 'SEC06-BP05-CLOUD-001', 'cloud'),
  ('SEC07-BP01-AWS-001', 'SEC07-BP01-CLOUD-001', 'cloud'),
  ('SEC07-BP02-AWS-001', 'SEC07-BP02-CLOUD-001', 'cloud'),
  ('SEC07-BP03-AWS-001', 'SEC07-BP03-CLOUD-001', 'cloud'),
  ('SEC07-BP03-K8S-001', 'SEC07-BP03-CLUSTER-001', 'cluster'),
  ('SEC07-BP04-AWS-001', 'SEC07-BP04-CLOUD-001', 'cloud'),
  ('SEC08-BP01-AWS-001', 'SEC08-BP01-CLOUD-001', 'cloud'),
  ('SEC08-BP02-AWS-001', 'SEC08-BP02-CLOUD-001', 'cloud'),
  ('SEC08-BP02-K8S-001', 'SEC08-BP02-CLUSTER-001', 'cluster'),
  ('SEC08-BP02-K8S-002', 'SEC08-BP02-CLUSTER-002', 'cluster'),
  ('SEC08-BP03-AWS-001', 'SEC08-BP03-CLOUD-001', 'cloud'),
  ('SEC08-BP04-AWS-001', 'SEC08-BP04-CLOUD-001', 'cloud'),
  ('SEC09-BP01-AWS-001', 'SEC09-BP01-CLOUD-001', 'cloud'),
  ('SEC09-BP02-AWS-001', 'SEC09-BP02-CLOUD-001', 'cloud'),
  ('SEC09-BP02-K8S-001', 'SEC09-BP02-CLUSTER-001', 'cluster'),
  ('SEC09-BP03-AWS-001', 'SEC09-BP03-CLOUD-001', 'cloud'),
  ('SEC09-BP03-K8S-001', 'SEC09-BP03-CLUSTER-001', 'cluster'),
  ('SEC10-BP01-AWS-001', 'SEC10-BP01-CLOUD-001', 'cloud'),
  ('SEC10-BP02-AWS-001', 'SEC10-BP02-CLOUD-001', 'cloud'),
  ('SEC10-BP03-AWS-001', 'SEC10-BP03-CLOUD-001', 'cloud'),
  ('SEC10-BP04-AWS-001', 'SEC10-BP04-CLOUD-001', 'cloud'),
  ('SEC10-BP04-K8S-001', 'SEC10-BP04-CLUSTER-001', 'cluster'),
  ('SEC10-BP05-AWS-001', 'SEC10-BP05-CLOUD-001', 'cloud'),
  ('SEC10-BP05-K8S-001', 'SEC10-BP05-CLUSTER-001', 'cluster'),
  ('SEC10-BP06-AWS-001', 'SEC10-BP06-CLOUD-001', 'cloud'),
  ('SEC10-BP06-AWS-002', 'SEC10-BP06-CLOUD-002', 'cloud'),
  ('SEC10-BP06-AWS-003', 'SEC10-BP06-CLOUD-003', 'cloud'),
  ('SEC10-BP07-AWS-001', 'SEC10-BP07-CLOUD-001', 'cloud'),
  ('SEC10-BP07-K8S-001', 'SEC10-BP07-CLUSTER-001', 'cluster'),
  ('SEC10-BP08-AWS-001', 'SEC10-BP08-CLOUD-001', 'cloud'),
  ('SEC11-BP01-AWS-001', 'SEC11-BP01-CODE-001', 'code'),
  ('SEC11-BP02-AWS-001', 'SEC11-BP02-CODE-001', 'code'),
  ('SEC11-BP03-AWS-001', 'SEC11-BP03-CODE-001', 'code'),
  ('SEC11-BP03-AWS-002', 'SEC11-BP03-CODE-002', 'code'),
  ('SEC11-BP04-AWS-001', 'SEC11-BP04-CODE-001', 'code'),
  ('SEC11-BP05-AWS-001', 'SEC11-BP05-CODE-001', 'code'),
  ('SEC11-BP06-AWS-001', 'SEC11-BP06-CODE-001', 'code'),
  ('SEC11-BP07-AWS-001', 'SEC11-BP07-CODE-001', 'code'),
  ('SEC11-BP08-AWS-001', 'SEC11-BP08-CODE-001', 'code')
ON CONFLICT (old_id) DO NOTHING;

-- Security Foundations -> SEC01-BP07: the Kubernetes threat modeling measure merges into the other one
-- while it has the shipped text. A score given only to the Kubernetes measure is carried over.
CREATE TEMP TABLE merged_measure ON COMMIT DROP AS
SELECT measure_id FROM action_items
WHERE measure_id = 'SEC01-BP07-K8S-001' AND measure = 'MITIGATION: Threat model the cluster attack surface' AND comment = 'Apply the threat modelling process to the cluster itself, not only to the workloads on it. The system under review is the API server, the kubelet, the container runtime, the image supply chain, and the identity binding between a workload and the cloud account behind it.

Walk a concrete chain rather than brainstorming: code execution in a pod, escalation via a permissive ServiceAccount or hostPath mount, lateral movement across the pod network, escape to the node, then cloud credentials from node metadata. The MITRE ATT&CK Containers matrix works as the catalog for the "what can go wrong" step.'
  AND EXISTS (SELECT 1 FROM action_items WHERE measure_id = 'SEC01-BP07-AWS-001');
DELETE FROM scoring a USING scoring k, merged_measure g
WHERE a.measure_id = 'SEC01-BP07-AWS-001' AND k.measure_id = g.measure_id
  AND a.is_default = 0 AND k.is_default = 0 AND a.user_id = k.user_id
  AND GREATEST(a.before_score, a.maturity_score, a.goal_score) < 0
  AND GREATEST(k.before_score, k.maturity_score, k.goal_score) >= 0;
UPDATE scoring k SET measure_id = 'SEC01-BP07-AWS-001'
FROM merged_measure g
WHERE k.measure_id = g.measure_id AND k.is_default = 0
  AND GREATEST(k.before_score, k.maturity_score, k.goal_score) >= 0
  AND NOT EXISTS (SELECT 1 FROM scoring a WHERE a.measure_id = 'SEC01-BP07-AWS-001' AND a.is_default = 0 AND a.user_id = k.user_id);
DELETE FROM action_items WHERE measure_id IN (SELECT measure_id FROM merged_measure);

-- Existing controls that are not about the cloud account
UPDATE security_controls SET layer = 'code'
WHERE layer = 'cloud' AND code IN ('SEC01-BP07', 'SEC11-BP01', 'SEC11-BP02', 'SEC11-BP03', 'SEC11-BP04', 'SEC11-BP05', 'SEC11-BP06', 'SEC11-BP07', 'SEC11-BP08');
-- Controls added in the admin area that hold only Kubernetes measures
UPDATE security_controls c SET layer = 'cluster'
WHERE c.layer = 'cloud'
  AND NOT EXISTS (SELECT 1 FROM measure_id_aliases m WHERE left(m.old_id, 10) = c.code)
  AND EXISTS (SELECT 1 FROM action_items a WHERE a.control_id = c.id)
  AND NOT EXISTS (SELECT 1 FROM action_items a WHERE a.control_id = c.id AND a.tags IS DISTINCT FROM 'kubernetes');

-- Measures whose layer differs from the layer of their control
CREATE TEMP TABLE measures_to_move ON COMMIT DROP AS
SELECT * FROM (
  SELECT a.id, c.domain_id, c.code, c.text, c.layer AS control_layer,
         COALESCE(m.layer, CASE WHEN a.tags = 'kubernetes' AND c.layer = 'cloud' THEN 'cluster' ELSE c.layer END) AS layer
  FROM action_items a
  JOIN security_controls c ON c.id = a.control_id
  LEFT JOIN measure_id_aliases m ON a.measure_id IN (m.old_id, m.new_id)
) x WHERE layer <> control_layer;

-- Their controls: the name of the Well-Architected control in the new layer, or the original name
INSERT INTO security_controls (domain_id, code, text, layer)
SELECT DISTINCT ON (t.code, t.layer) t.domain_id, t.code, COALESCE(n.text, t.text), t.layer
FROM measures_to_move t
LEFT JOIN (VALUES
  ('SEC01-BP01', 'cluster', 'Separate workloads using clusters and namespaces'),
  ('SEC01-BP02', 'cluster', 'Secure cluster administrator access'),
  ('SEC01-BP04', 'cluster', 'Stay up to date with Kubernetes vulnerabilities and releases'),
  ('SEC01-BP05', 'cluster', 'Reduce cluster management scope'),
  ('SEC01-BP06', 'cluster', 'Automate deployment of cluster security controls'),
  ('SEC01-BP08', 'cluster', 'Evaluate new Kubernetes security features regularly'),
  ('SEC03-BP01', 'cluster', 'Define cluster access requirements'),
  ('SEC03-BP02', 'cluster', 'Grant least privilege access to clusters and workloads'),
  ('SEC03-BP03', 'cluster', 'Establish emergency access to clusters'),
  ('SEC04-BP01', 'cluster', 'Configure cluster logging'),
  ('SEC04-BP02', 'cluster', 'Capture cluster logs in standardized locations'),
  ('SEC04-BP03', 'cluster', 'Detect and correlate cluster security alerts'),
  ('SEC04-BP04', 'cluster', 'Initiate remediation for non-compliant cluster resources'),
  ('SEC05-BP02', 'cluster', 'Control traffic flow between pods'),
  ('SEC07-BP03', 'cluster', 'Automate identification of sensitive data in clusters'),
  ('SEC08-BP02', 'cluster', 'Enforce encryption at rest in clusters'),
  ('SEC09-BP02', 'cluster', 'Enforce encryption in transit between nodes'),
  ('SEC09-BP03', 'cluster', 'Authenticate communications between services'),
  ('SEC10-BP04', 'cluster', 'Develop and test incident response playbooks for clusters'),
  ('SEC10-BP05', 'cluster', 'Pre-provision access to clusters'),
  ('SEC10-BP07', 'cluster', 'Run attack simulations in clusters'),
  ('SEC01-BP01', 'container', 'Separate registries and isolate containers'),
  ('SEC02-BP03', 'container', 'Keep secrets out of container images'),
  ('SEC03-BP04', 'container', 'Reduce container privileges'),
  ('SEC06-BP01', 'container', 'Perform vulnerability management for images'),
  ('SEC06-BP02', 'container', 'Build containers from hardened images'),
  ('SEC06-BP04', 'container', 'Validate image integrity'),
  ('SEC02-BP03', 'code', 'Keep secrets out of source code'),
  ('SEC03-BP02', 'code', 'Grant least privilege access to the delivery pipeline'),
  ('SEC04-BP04', 'code', 'Check infrastructure code before deployment')
) AS n (code, layer, text) ON n.code = t.code AND n.layer = t.layer
WHERE NOT EXISTS (SELECT 1 FROM security_controls c WHERE c.code = t.code AND c.layer = t.layer)
ORDER BY t.code, t.layer, t.id;

UPDATE action_items a
SET control_id = (SELECT MIN(c.id) FROM security_controls c WHERE c.code = t.code AND c.layer = t.layer)
FROM measures_to_move t WHERE a.id = t.id;

-- New IDs; scores follow through ON UPDATE CASCADE
UPDATE action_items a SET measure_id = m.new_id
FROM measure_id_aliases m
WHERE a.measure_id = m.old_id AND NOT EXISTS (SELECT 1 FROM action_items x WHERE x.measure_id = m.new_id);

-- Security Foundations -> SEC01-BP07: one threat modeling measure for the application and its infrastructure
UPDATE action_items SET comment = 'Do AWS Workshop "Threat modeling for builders". It relies on "4Q" framework:
- What are we working on? (Define the system)
- What can go wrong? (Identify threats)
- What are we going to do about it? (Determine mitigations)
- Did we do a good job? (Validate and review)

Threat Modeling will allow to identify and mitigate potential security risks on early stage.

Cover the infrastructure as well as the application: the cloud account, the cluster and the image supply chain.'
WHERE measure_id = 'SEC01-BP07-CODE-001' AND measure = 'MITIGATION: Implement threat modeling sessions' AND comment = 'Do AWS Workshop "Threat modeling for builders". It relies on "4Q" framework:
- What are we working on? (Define the system)
- What can go wrong? (Identify threats)
- What are we going to do about it? (Determine mitigations)
- Did we do a good job? (Validate and review)

Threat Modeling will allow to identify and mitigate potential security risks on early stage.';

-- Data Protection -> SEC09-BP02 Enforce encryption in transit
UPDATE action_items SET measure = 'MITIGATION: Encrypt traffic between cluster nodes', comment = 'Pod traffic that crosses nodes is encrypted at the network layer, without application changes: WireGuard or IPsec in Cilium or Calico. On AWS, supported Nitro instance types encrypt traffic between instances automatically.'
WHERE measure_id = 'SEC09-BP02-CLUSTER-001' AND measure = 'MITIGATION: Enforce pod-level network traffic encryption' AND comment = 'Deploy Istio or Cilium to secure communications between the pods.';

-- Data Protection -> SEC09-BP03 Authenticate network communications
UPDATE action_items SET measure = 'MITIGATION: Configure mutual TLS (mTLS) between services', comment = 'Services verify each other''s identity with short-lived certificates before exchanging data. Use a service mesh such as Istio or Linkerd in strict mode, so that unencrypted connections are rejected.'
WHERE measure_id = 'SEC09-BP03-CLUSTER-001' AND measure = 'MITIGATION: Configure mutual TLS (mTLS) communication between pods ' AND comment = 'Deploy Istio or Cilium to secure communications between the pods.';

-- Detection -> SEC04-BP03: EC2 runtime protection does not cover cluster nodes
UPDATE action_items SET comment = 'Deploy a runtime security agent on EC2 instances that are not cluster nodes; those are covered in the Cluster layer: GuardDuty Runtime Monitoring, Wiz Sensor, or an EDR (CrowdStrike, Microsoft Defender for Servers, SentinelOne). In detection mode it alerts on reverse shells, crypto miners and credential theft; in prevention mode it also stops them. Forward its alerts to the SIEM.'
WHERE measure_id = 'SEC04-BP03-CLOUD-003' AND measure = 'MITIGATION: Monitor and protect EC2 instances at runtime' AND comment = 'Deploy a runtime security agent on EC2 instances: GuardDuty Runtime Monitoring, Wiz Sensor, or an EDR (CrowdStrike, Microsoft Defender for Servers, SentinelOne). In detection mode it alerts on reverse shells, crypto miners and credential theft; in prevention mode it also stops them. Forward its alerts to the SIEM.';

-- Typo
UPDATE action_items SET measure = 'MITIGATION: Integrate security scanners into CI pipeline'
WHERE measure_id = 'SEC11-BP02-CODE-001' AND measure = 'MITIGATION: Integrate security scanners into CI pipilene' AND comment = 'Implement SAST, DAST, SCA into CI pipeline. Block risky changes.';
