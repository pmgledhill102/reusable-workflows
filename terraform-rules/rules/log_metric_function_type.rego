package tflint

import rego.v1

# Current (2nd gen) Cloud Functions write their logs as cloud_run_revision, not
# cloud_function, so a metric that filters on the old name stays empty and an
# alert on it can never fire. Only log filters are checked: Cloud Monitoring
# still uses cloud_function for a function's own execution metrics.
deny_log_metric_function_type contains issue if {
	some metric in terraform.resources(
		"google_logging_metric",
		{"filter": "string"},
		{"expand_mode": "none"},
	)
	filter := metric.config.filter
	not filter.unknown
	regex.match(`resource\.type\s*=\s*"?cloud_function\b`, filter.value)
	not contains(filter.value, "cloud_run_revision")
	issue := tflint.issue(
		concat("", [
			"Filter never matches a 2nd gen function: use resource.type=\"cloud_run_revision\" ",
			"and resource.labels.service_name for the function's name",
		]),
		filter.range,
	)
}
