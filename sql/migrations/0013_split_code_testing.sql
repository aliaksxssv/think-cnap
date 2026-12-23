-- Application Security -> SEC11-BP02 Automate testing: the measure "Integrate security scanners into
-- CI pipeline" becomes three measures: SCA, SAST and DAST. SEC11-BP02-CODE-001 is now SCA; user
-- scores of the old measure are copied to SAST and DAST, because it covered all three.
-- Skipped if the old measure was edited or deleted, or if one of the new IDs is taken.

CREATE TEMP TABLE split_measure ON COMMIT DROP AS
SELECT control_id, tags FROM action_items
WHERE measure_id = 'SEC11-BP02-CODE-001' AND measure = 'MITIGATION: Integrate security scanners into CI pipeline'
  AND comment = 'Implement SAST, DAST, SCA into CI pipeline. Block risky changes.'
  AND NOT EXISTS (SELECT 1 FROM action_items WHERE measure_id IN ('SEC11-BP02-CODE-002', 'SEC11-BP02-CODE-003'));

INSERT INTO action_items (control_id, measure_id, measure, comment, tags)
SELECT control_id, 'SEC11-BP02-CODE-002', 'DETECTION: Scan source code for security flaws (SAST)', 'Automatically analyze your own code for security flaws such as injection, broken access control and unsafe use of cryptography. The scan can run on the repository, on pull requests or in the CI pipeline. Start with the most critical services, tune the rules to reduce false positives, then block new high-severity findings before merge.

Consider GitHub CodeQL, Semgrep or Brakeman (Ruby on Rails).', tags
FROM split_measure;

INSERT INTO scoring (measure_id, user_id, impact, effort, before_score, maturity_score, goal_score, is_default)
SELECT 'SEC11-BP02-CODE-002', NULL, 'high', 'medium', -1, -1, -1, 1 FROM split_measure
UNION ALL
SELECT 'SEC11-BP02-CODE-002', s.user_id, s.impact, s.effort, s.before_score, s.maturity_score, s.goal_score, 0
FROM scoring s, split_measure WHERE s.measure_id = 'SEC11-BP02-CODE-001' AND s.is_default = 0;

INSERT INTO action_items (control_id, measure_id, measure, comment, tags)
SELECT control_id, 'SEC11-BP02-CODE-003', 'DETECTION: Test running applications for security flaws (DAST)', 'Regularly test running web applications and APIs from the outside, the way an attacker would, to find flaws that code analysis misses, such as authentication errors, unsafe configuration and exposed endpoints. Run the tests on a non-production environment, on a schedule or before release. Include pages and APIs behind login, start with the most critical user journeys and assign an owner to every finding.

Consider ZAP, Nuclei or Burp Suite.', tags
FROM split_measure;

INSERT INTO scoring (measure_id, user_id, impact, effort, before_score, maturity_score, goal_score, is_default)
SELECT 'SEC11-BP02-CODE-003', NULL, 'medium', 'high', -1, -1, -1, 1 FROM split_measure
UNION ALL
SELECT 'SEC11-BP02-CODE-003', s.user_id, s.impact, s.effort, s.before_score, s.maturity_score, s.goal_score, 0
FROM scoring s, split_measure WHERE s.measure_id = 'SEC11-BP02-CODE-001' AND s.is_default = 0;

UPDATE scoring SET impact = 'high', effort = 'low'
WHERE measure_id = 'SEC11-BP02-CODE-001' AND is_default = 1 AND EXISTS (SELECT 1 FROM split_measure);
UPDATE action_items SET measure = 'DETECTION: Scan third-party dependencies for known vulnerabilities (SCA)', comment = 'Continuously check open-source and third-party libraries in all active repositories for known vulnerabilities and malicious packages. The scan can run on the repository, on pull requests or in the CI pipeline. Cover both direct and transitive dependencies, assign an owner to every finding and set deadlines for fixes by severity.

Consider GitHub Dependabot, OSV-Scanner or Trivy.'
WHERE measure_id = 'SEC11-BP02-CODE-001' AND EXISTS (SELECT 1 FROM split_measure);
