-- Catalog update: encryption of Kubernetes Secrets in etcd with an external key
-- (Data Protection -> SEC08-BP02 Enforce encryption at rest), separate from node volume
-- encryption (SEC08-BP02-K8S-001).
-- Safe on fresh installs (no controls yet -> nothing inserted; seed data already current) and on re-run.

INSERT INTO action_items (control_id, measure_id, measure, comment, tags)
SELECT id, 'SEC08-BP02-K8S-002', 'MITIGATION: Encrypt Kubernetes Secrets with an external key', 'Kubernetes Secrets are encrypted before they are written to etcd, so etcd data, its disks and backups do not expose them. The API server uses envelope encryption with a key kept in an external key management service (such as AWS KMS or HashiCorp Vault), never on the control-plane nodes. On managed clusters this is a cluster setting (for example, EKS secrets encryption with a customer-managed KMS key); on self-managed clusters it is the API server encryption configuration with a KMS provider plugin.', 'kubernetes'
FROM security_controls WHERE code = 'SEC08-BP02'
ON CONFLICT (measure_id) DO NOTHING;
INSERT INTO scoring (measure_id, user_id, impact, effort, before_score, maturity_score, goal_score, is_default)
SELECT 'SEC08-BP02-K8S-002', NULL, 'high', 'medium', -1, -1, -1, 1
WHERE EXISTS (SELECT 1 FROM action_items WHERE measure_id = 'SEC08-BP02-K8S-002')
  AND NOT EXISTS (SELECT 1 FROM scoring WHERE measure_id = 'SEC08-BP02-K8S-002' AND is_default = 1);
