-- Catalog update: runtime monitoring and protection for EC2 instances
-- (Detection -> SEC04-BP03 Correlate and enrich security alerts), the server-side pair of
-- SEC04-BP03-AWS-002 (EDR on endpoints that access the cloud).
-- Safe on fresh installs (no controls yet -> nothing inserted; seed data already current) and on re-run.

INSERT INTO action_items (control_id, measure_id, measure, comment, tags)
SELECT id, 'SEC04-BP03-AWS-003', 'MITIGATION: Monitor and protect EC2 instances at runtime', 'Deploy a runtime security agent on EC2 instances: GuardDuty Runtime Monitoring, Wiz Sensor, or an EDR (CrowdStrike, Microsoft Defender for Servers, SentinelOne). In detection mode it alerts on reverse shells, crypto miners and credential theft; in prevention mode it also stops them. Forward its alerts to the SIEM.', 'aws'
FROM security_controls WHERE code = 'SEC04-BP03'
ON CONFLICT (measure_id) DO NOTHING;
INSERT INTO scoring (measure_id, user_id, impact, effort, before_score, maturity_score, goal_score, is_default)
SELECT 'SEC04-BP03-AWS-003', NULL, 'high', 'medium', -1, -1, -1, 1
WHERE EXISTS (SELECT 1 FROM action_items WHERE measure_id = 'SEC04-BP03-AWS-003')
  AND NOT EXISTS (SELECT 1 FROM scoring WHERE measure_id = 'SEC04-BP03-AWS-003' AND is_default = 1);
