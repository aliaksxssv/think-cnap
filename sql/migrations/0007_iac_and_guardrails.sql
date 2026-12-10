-- Catalog update: proactive IaC checks and permission guardrails.
--
-- - Detection -> SEC04-BP04: SEC04-BP04-AWS-002 "Implement AWS Security Policies" and
--   SEC04-BP04-AWS-003 "Implement IaC Security Scanner" are removed with their scores and
--   replaced by SEC04-BP04-AWS-004 "Catch IaC misconfigurations before deployment".
-- - IAM -> SEC03-BP05: SCP / RCP / Declarative Policies move into SEC03-BP05-AWS-001.
--
-- Safe on fresh installs (no controls yet -> nothing inserted; seed data already current)
-- and on re-run. Measures whose title or text was edited in the admin panel are left untouched.

-- 1. Remove the two old measures and their scores, only if they still have the shipped title
DELETE FROM scoring WHERE measure_id = 'SEC04-BP04-AWS-002' AND EXISTS (SELECT 1 FROM action_items WHERE measure_id = 'SEC04-BP04-AWS-002' AND measure = 'MITIGATION: Implement AWS Security Policies');
DELETE FROM measure_ttp_relationships WHERE measure_id = 'SEC04-BP04-AWS-002' AND EXISTS (SELECT 1 FROM action_items WHERE measure_id = 'SEC04-BP04-AWS-002' AND measure = 'MITIGATION: Implement AWS Security Policies');
DELETE FROM action_items WHERE measure_id = 'SEC04-BP04-AWS-002' AND measure = 'MITIGATION: Implement AWS Security Policies';
DELETE FROM scoring WHERE measure_id = 'SEC04-BP04-AWS-003' AND EXISTS (SELECT 1 FROM action_items WHERE measure_id = 'SEC04-BP04-AWS-003' AND measure = 'MITIGATION: Implement IaC Security Scanner');
DELETE FROM measure_ttp_relationships WHERE measure_id = 'SEC04-BP04-AWS-003' AND EXISTS (SELECT 1 FROM action_items WHERE measure_id = 'SEC04-BP04-AWS-003' AND measure = 'MITIGATION: Implement IaC Security Scanner');
DELETE FROM action_items WHERE measure_id = 'SEC04-BP04-AWS-003' AND measure = 'MITIGATION: Implement IaC Security Scanner';

-- 2. New proactive IaC measure
INSERT INTO action_items (control_id, measure_id, measure, comment, tags)
SELECT id, 'SEC04-BP04-AWS-004', 'MITIGATION: Catch IaC misconfigurations before deployment', 'Check Terraform and other IaC for security misconfigurations before it is applied: in the IDE while writing code (Wiz Code, Snyk, Checkov extensions), in pull request checks, and in the CI pipeline in blocking mode (Trivy, Checkov, KICS). Scan the Terraform plan to cover modules.', 'aws'
FROM security_controls WHERE code = 'SEC04-BP04'
ON CONFLICT (measure_id) DO NOTHING;
INSERT INTO scoring (measure_id, user_id, impact, effort, before_score, maturity_score, goal_score, is_default)
SELECT 'SEC04-BP04-AWS-004', NULL, 'high', 'medium', -1, -1, -1, 1
WHERE EXISTS (SELECT 1 FROM action_items WHERE measure_id = 'SEC04-BP04-AWS-004')
  AND NOT EXISTS (SELECT 1 FROM scoring WHERE measure_id = 'SEC04-BP04-AWS-004' AND is_default = 1);

-- 3. Organization-wide permission guardrails, if the text is still the shipped default
UPDATE action_items
SET comment = 'Use Service Control Policies and Resource Control Policies to set the maximum permissions across the AWS Organization, and IAM permissions boundaries for individual roles. Declarative Policies enforce baseline service settings, such as IMDSv2.'
WHERE measure_id = 'SEC03-BP05-AWS-001' AND comment = 'Implement AWS IAM permissions boundaries to set the maximum permissions that an identity-based policy can grant to an IAM entity.';
