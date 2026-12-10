-- Catalog update: EDR on employee endpoints (Detection -> SEC04-BP03 Correlate and enrich security alerts).
-- Endpoints that reach the cloud widen the attack surface; ZTNA (SEC05-BP02-AWS-002) uses the EDR
-- status as a device posture check.
-- Safe on fresh installs (no controls yet -> nothing inserted; seed data already current) and on re-run.

INSERT INTO action_items (control_id, measure_id, measure, comment, tags)
SELECT id, 'SEC04-BP03-AWS-002', 'MITIGATION: Deploy EDR on employee endpoints', 'Employee endpoints used to access cloud consoles, CLIs and the PAM gateway are part of the attack surface. Deploy EDR (CrowdStrike, Microsoft Defender for Endpoint, SentinelOne) in blocking mode on every corporate laptop and desktop, and forward its alerts to the SIEM. ZTNA uses the EDR status as a device posture check.', 'aws'
FROM security_controls WHERE code = 'SEC04-BP03'
ON CONFLICT (measure_id) DO NOTHING;
INSERT INTO scoring (measure_id, user_id, impact, effort, before_score, maturity_score, goal_score, is_default)
SELECT 'SEC04-BP03-AWS-002', NULL, 'high', 'medium', -1, -1, -1, 1
WHERE EXISTS (SELECT 1 FROM action_items WHERE measure_id = 'SEC04-BP03-AWS-002')
  AND NOT EXISTS (SELECT 1 FROM scoring WHERE measure_id = 'SEC04-BP03-AWS-002' AND is_default = 1);
