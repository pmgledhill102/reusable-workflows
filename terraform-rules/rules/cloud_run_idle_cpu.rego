package tflint

import rego.v1

# With a resources block and no cpu_idle, the provider sends "CPU always
# allocated", so an instance is billed for its whole life and not only while it
# handles requests. Without a resources block the service keeps the cheap
# default, so that is not flagged.

cloud_run_idle_cpu_fix := "set cpu_idle = true in resources"

# Unexpanded, so a service switched off with count = 0 is still checked. An
# omitted cpu_idle is flagged at its block, a false one at its own line.
deny_cloud_run_idle_cpu_billed contains issue if {
	some resources in cloud_run_resources
	not resources.config.cpu_idle
	issue := tflint.issue(
		sprintf("Service is billed for CPU while idle: %s", [cloud_run_idle_cpu_fix]),
		resources.decl_range,
	)
}

deny_cloud_run_idle_cpu_billed contains issue if {
	some resources in cloud_run_resources
	cpu_idle := resources.config.cpu_idle
	not cpu_idle.unknown
	cpu_idle.value != true
	issue := tflint.issue(
		sprintf("Service is billed for CPU while idle: %s", [cloud_run_idle_cpu_fix]),
		cpu_idle.range,
	)
}

cloud_run_resources contains resources if {
	some service in terraform.resources(
		"google_cloud_run_v2_service",
		{"template": {"containers": {"resources": {"cpu_idle": "bool"}}}},
		{"expand_mode": "none"},
	)
	some template in service.config.template
	some container in template.config.containers
	some resources in container.config.resources
}
