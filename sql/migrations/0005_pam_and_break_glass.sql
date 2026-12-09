-- Catalog update: PAM gateway (just-in-time access) and break-glass measures.
--
-- - SEC03-BP03-K8S-001 "Implement Zero Trust PAM" is removed with all its scores. Routine
--   time-limited access through a PAM gateway moves to SEC03-BP02 (least privilege) as
--   SEC03-BP02-K8S-003 (Kubernetes) and SEC03-BP02-AWS-002 (AWS data stores and EC2).
-- - SEC03-BP03 (emergency access) holds break-glass measures for both platforms:
--   SEC03-BP03-AWS-001 is rewritten, SEC03-BP03-K8S-001 is reused for a new measure.
--
-- Safe on fresh installs (no controls yet -> nothing inserted; seed data already current)
-- and on re-run. Measures whose text was edited in the admin panel are left untouched.

-- 1. Remove the old PAM measure and its scores, only if it still has the shipped text
DELETE FROM scoring
WHERE measure_id = 'SEC03-BP03-K8S-001'
  AND EXISTS (SELECT 1 FROM action_items WHERE measure_id = 'SEC03-BP03-K8S-001' AND measure = 'MITIGATION: Implement Zero Trust PAM');
DELETE FROM measure_ttp_relationships
WHERE measure_id = 'SEC03-BP03-K8S-001'
  AND EXISTS (SELECT 1 FROM action_items WHERE measure_id = 'SEC03-BP03-K8S-001' AND measure = 'MITIGATION: Implement Zero Trust PAM');
DELETE FROM action_items
WHERE measure_id = 'SEC03-BP03-K8S-001' AND measure = 'MITIGATION: Implement Zero Trust PAM';

-- 2. New measures
INSERT INTO action_items (control_id, measure_id, measure, comment, tags)
SELECT id, 'SEC03-BP02-K8S-003', 'MITIGATION: Use a PAM gateway for cluster access', 'No standing access to production clusters. Grant time-limited, approved access through a PAM gateway (Teleport, StrongDM, HashiCorp Boundary): users sign in with SSO and MFA, the gateway connects to the cluster and records every session.', 'kubernetes'
FROM security_controls WHERE code = 'SEC03-BP02'
ON CONFLICT (measure_id) DO NOTHING;
INSERT INTO scoring (measure_id, user_id, impact, effort, before_score, maturity_score, goal_score, is_default)
SELECT 'SEC03-BP02-K8S-003', NULL, 'high', 'medium', -1, -1, -1, 1
WHERE EXISTS (SELECT 1 FROM action_items WHERE measure_id = 'SEC03-BP02-K8S-003')
  AND NOT EXISTS (SELECT 1 FROM scoring WHERE measure_id = 'SEC03-BP02-K8S-003' AND is_default = 1);

INSERT INTO action_items (control_id, measure_id, measure, comment, tags)
SELECT id, 'SEC03-BP02-AWS-002', 'MITIGATION: Use a PAM gateway for data stores and instances', 'No standing access to production data stores (RDS, Aurora, DynamoDB, Redshift, ElastiCache, OpenSearch) and EC2 instances. Grant time-limited, approved access through a PAM gateway (Teleport, StrongDM, HashiCorp Boundary): users sign in with SSO and MFA, the gateway opens the connection and records every session.', 'aws'
FROM security_controls WHERE code = 'SEC03-BP02'
ON CONFLICT (measure_id) DO NOTHING;
INSERT INTO scoring (measure_id, user_id, impact, effort, before_score, maturity_score, goal_score, is_default)
SELECT 'SEC03-BP02-AWS-002', NULL, 'high', 'medium', -1, -1, -1, 1
WHERE EXISTS (SELECT 1 FROM action_items WHERE measure_id = 'SEC03-BP02-AWS-002')
  AND NOT EXISTS (SELECT 1 FROM scoring WHERE measure_id = 'SEC03-BP02-AWS-002' AND is_default = 1);

INSERT INTO action_items (control_id, measure_id, measure, comment, tags)
SELECT id, 'SEC03-BP03-K8S-001', 'MITIGATION: Establish break-glass access to clusters', 'Keep emergency cluster access that works when the IdP or PAM gateway is down, e.g. a dedicated admin credential stored in a vault. Don''t grant it through the system:masters group: that access cannot be revoked. Alert on every use, rotate the credential afterwards and test the process on a schedule.', 'kubernetes'
FROM security_controls WHERE code = 'SEC03-BP03'
ON CONFLICT (measure_id) DO NOTHING;
INSERT INTO scoring (measure_id, user_id, impact, effort, before_score, maturity_score, goal_score, is_default)
SELECT 'SEC03-BP03-K8S-001', NULL, 'high', 'low', -1, -1, -1, 1
WHERE EXISTS (SELECT 1 FROM action_items WHERE measure_id = 'SEC03-BP03-K8S-001')
  AND NOT EXISTS (SELECT 1 FROM scoring WHERE measure_id = 'SEC03-BP03-K8S-001' AND is_default = 1);

-- 3. Rewrite the AWS emergency access measure if it still has the shipped text
UPDATE action_items
SET measure = 'MITIGATION: Establish break-glass access to AWS accounts',
    comment = 'Keep emergency access for when the IdP or IAM Identity Center is unavailable: the root user with MFA split between the Security and Infra teams, plus a break-glass IAM role in critical accounts. Alert on every use and test the process on a schedule.'
WHERE measure_id = 'SEC03-BP03-AWS-001'
  AND measure = 'MITIGATION: Establish emergency access process'
  AND comment = 'Implement emergency access for the root user. Split the root user password / MFA between the Security team and Infra / DevOps team.';
