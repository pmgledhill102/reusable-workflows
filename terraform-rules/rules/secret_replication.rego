package tflint

import rego.v1

# Automatic replication creates the secret in "global". An organisation policy
# that limits resource locations refuses that, but only at apply: the plan
# passes.
deny_secret_auto_replication contains issue if {
	some secret in terraform.resources(
		"google_secret_manager_secret",
		{"replication": {"auto": {}}},
		{"expand_mode": "none"},
	)
	some replication in secret.config.replication
	some auto in replication.config.auto
	issue := tflint.issue(
		concat("", [
			"Secret is created in global, which a resource location policy refuses at apply: ",
			"use user_managed { replicas { location = <region> } }",
		]),
		auto.decl_range,
	)
}
