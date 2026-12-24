package tflint

import rego.v1

# Google deletes a Pub/Sub subscription after 31 days without a delivery or a
# pull, silently and with its backlog. The API reads a missing policy as those
# 31 days, and an empty ttl as never.

pubsub_expiry_fix := `add expiration_policy { ttl = "" } so it never expires`

# Unexpanded, so a subscription switched off with count = 0 is still checked. A
# dynamic block is then not an expiration_policy yet, so it is looked for by
# its label.
deny_pubsub_can_expire contains issue if {
	some sub in terraform.resources(
		"google_pubsub_subscription",
		{"expiration_policy": {}, "dynamic": {"__labels": ["type"]}},
		{"expand_mode": "none"},
	)
	count(object.get(sub.config, "expiration_policy", [])) == 0
	not "expiration_policy" in {d.labels[0] | some d in object.get(sub.config, "dynamic", [])}
	issue := tflint.issue(
		sprintf("Subscription is deleted after 31 idle days: %s", [pubsub_expiry_fix]),
		sub.decl_range,
	)
}

# A ttl that cannot be known before a plan is let through.
deny_pubsub_can_expire contains issue if {
	some sub in terraform.resources(
		"google_pubsub_subscription",
		{"expiration_policy": {"ttl": "string"}},
		{"expand_mode": "expand"},
	)
	some policy in sub.config.expiration_policy
	ttl := policy.config.ttl
	not ttl.unknown
	ttl.value != ""
	issue := tflint.issue(
		sprintf("Subscription is deleted when idle for its ttl: %s", [pubsub_expiry_fix]),
		ttl.range,
	)
}
