-- Remove the AI maturity platform: only AWS and Kubernetes remain.
-- Deletes AI measures together with their default scoring, user scores and MITRE links.
-- Idempotent: applied by the db init script on fresh installs and by the app on upgrade.

DELETE FROM scoring
WHERE measure_id IN (SELECT measure_id FROM action_items WHERE tags = 'ai');

DELETE FROM measure_ttp_relationships
WHERE measure_id IN (SELECT measure_id FROM action_items WHERE tags = 'ai');

DELETE FROM action_items WHERE tags = 'ai';
