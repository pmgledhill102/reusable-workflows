# Terraform rules

Small checks for mistakes that a linter does not know about: the ones that
have caused a problem here, or that would fail silently. They run in CI and in
pre-commit, from this one folder, with
[TFLint](https://github.com/terraform-linters/tflint) and its
[OPA plugin](https://github.com/terraform-linters/tflint-ruleset-opa).

| Rule | Effect | What it catches |
| --- | --- | --- |
| `deny_pubsub_can_expire` | blocks | A Pub/Sub subscription without `expiration_policy { ttl = "" }`. Google deletes it after 31 idle days, silently |
| `deny_cloud_run_idle_cpu_billed` | blocks | A Cloud Run service whose `resources` block does not set `cpu_idle = true`. It is billed for CPU all day, not only while it handles requests |
| `deny_log_metric_function_type` | blocks | A log metric that filters on `resource.type="cloud_function"`. 2nd gen functions log as `cloud_run_revision`, so the metric stays empty and its alerts never fire |
| `deny_secret_auto_replication` | blocks | A secret with `replication { auto {} }`. A policy that limits resource locations refuses it, after the plan has passed |
| `warn_alert_without_severity` | warns | An alert policy without a `severity`. Its email says "No severity", so an urgent alert looks routine |

## Scope

**These rules are for managed projects only**: the repositories whose
Terraform runs something that has to keep working. Each one opts in by calling
the action.

**Sandboxes are exempt on purpose.** They are for experiments, and nothing
here should get in the way of one. So do not add the check to a sandbox
repository, and do not enforce a rule from this folder as a Google Cloud
organisation policy, which would reach every project, sandboxes included.

## Use it

In CI, as a step after the checkout and
[`setup-tflint`](https://github.com/terraform-linters/setup-tflint):

```yaml
- uses: OWNER/reusable-workflows/terraform-rules@COMMIT_SHA # vX.Y.Z
```

In `.pre-commit-config.yaml`, where `tflint` is already installed:

```yaml
- repo: https://github.com/OWNER/reusable-workflows
  rev: vX.Y.Z
  hooks:
    - id: terraform-rules
```

It checks every Terraform directory in the repository. The repository's own
`.tflint.hcl` is not read and does not need to change.

## Excuse one resource

Put a `tflint-ignore` comment naming the rule on the line above, and the
reason above that. The name takes an `opa_` prefix, as in the output:

```hcl
# Scratch queue, meant to clean itself up.
# tflint-ignore: opa_deny_pubsub_can_expire
resource "google_pubsub_subscription" "scratch" {
```

## Add a rule

A rule belongs here when all three are true:

1. It has caused a real problem, or would fail silently.
2. One resource's Terraform is enough to decide it.
3. The message can say exactly what to change.

Then:

1. Add `rules/<subject>.rego`. Name the rule `deny_...` to block or `warn_...`
   to print a warning and pass.
2. Add `tests/<subject>/main.tf` with resources that pass and resources that
   fail. Put `# want: <rule>` on each line that should be flagged.
3. Run `sh terraform-rules/test.sh`.
4. Add a row to the table above.
5. Commit it as `feat: ...`, and after the merge, merge the release pull
   request ([Releases](../README.md#releases)). Dependabot then offers the new
   version to each repository as a pull request, and a repository that breaks
   the new rule sees it there and not on unrelated work.

## What it cannot see

- A setting inside a `dynamic` block, for most rules. It passes.
- A resource made outside Terraform, such as by `gcloud` in a script.
- A value that is known only at plan time. It passes.
- A value passed into a module from its caller. Each directory is checked by
  itself, with the defaults of its own variables.
