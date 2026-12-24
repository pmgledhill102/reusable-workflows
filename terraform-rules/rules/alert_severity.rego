package tflint

import rego.v1

# The subject of an alert email reads "No severity" when none is set, so an
# urgent alert looks like a routine one.
warn_alert_without_severity contains issue if {
	some policy in terraform.resources(
		"google_monitoring_alert_policy",
		{"severity": "string"},
		{"expand_mode": "none"},
	)
	not policy.config.severity
	issue := tflint.issue(
		"Alert email will say \"No severity\": set severity to CRITICAL, ERROR or WARNING",
		policy.decl_range,
	)
}
