-- Catalog update: Kubernetes runtime monitoring moves from logging (SEC04-BP01) to
-- Detection -> SEC04-BP03 Correlate and enrich security alerts, next to the EC2 runtime measure.
-- SEC04-BP01-K8S-002 becomes SEC04-BP03-K8S-002 (user scores follow), now covering Kubernetes
-- and Amazon ECS clusters. SEC04-BP03-K8S-001 keeps only audit-log threat detection.
-- Texts change only while they are still the shipped default, so admin edits survive.
-- Safe on fresh installs (empty catalog -> nothing to do; seed data already current) and on re-run.

-- Move: create the measure under its new ID, repoint scores and TTP links, drop the old row
INSERT INTO action_items (control_id, measure_id, measure, comment, mitre, tags)
SELECT c.id, 'SEC04-BP03-K8S-002', 'MITIGATION: Monitor and protect cluster workloads at runtime', 'Deploy a runtime security agent on every node of Kubernetes and Amazon ECS clusters, including ECS on Fargate, where the agent runs as a sidecar: GuardDuty Runtime Monitoring, Falco or Tetragon, Wiz Sensor, or an EDR with container support. In detection mode it alerts on reverse shells, crypto miners and container escapes; in prevention mode it also stops them.', a.mitre, a.tags
FROM action_items a JOIN security_controls c ON c.code = 'SEC04-BP03'
WHERE a.measure_id = 'SEC04-BP01-K8S-002' AND a.measure = 'DETECTION: Deploy runtime monitoring components' AND a.comment = 'Deploy an eBPF-based sensor on each Kubernetes node to collect low-level telemetry such as process execution, network connections, and filesystem operations.'
ON CONFLICT (measure_id) DO NOTHING;
UPDATE scoring SET measure_id = 'SEC04-BP03-K8S-002'
WHERE measure_id = 'SEC04-BP01-K8S-002' AND EXISTS (SELECT 1 FROM action_items WHERE measure_id = 'SEC04-BP03-K8S-002');
UPDATE measure_ttp_relationships SET measure_id = 'SEC04-BP03-K8S-002'
WHERE measure_id = 'SEC04-BP01-K8S-002' AND EXISTS (SELECT 1 FROM action_items WHERE measure_id = 'SEC04-BP03-K8S-002');
DELETE FROM action_items
WHERE measure_id = 'SEC04-BP01-K8S-002' AND measure = 'DETECTION: Deploy runtime monitoring components' AND comment = 'Deploy an eBPF-based sensor on each Kubernetes node to collect low-level telemetry such as process execution, network connections, and filesystem operations.' AND EXISTS (SELECT 1 FROM action_items WHERE measure_id = 'SEC04-BP03-K8S-002');

UPDATE action_items SET comment = 'For Amazon EKS, enable GuardDuty EKS Protection: it detects threats by analyzing EKS audit logs. For self-managed clusters, apply custom correlation rules to the audit logs or use a third-party detection engine.'
WHERE measure_id = 'SEC04-BP03-K8S-001' AND comment = 'For Amazon Elastic Kubernetes Service, enable AWS GuardDuty "EKS Protection". It detects potential threats by analyzing EKS audit logs using machine learning and anomaly detection. To observe and analyze operating system-level, networking, and file events use AWS GuardDuty "Runtime Monitoring".

For self-managed Kubernetes cluster, apply custom correlation rules or rely on third-party engines.';
