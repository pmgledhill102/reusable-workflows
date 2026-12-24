variable "unset" {
  type = string
}

# A comment cannot follow a heredoc's opening line, so it sits here.
locals {
  heredoc = <<-EOT
    severity>=ERROR
    resource.type="cloud_function"
  EOT
}

resource "google_logging_metric" "quoted" {
  name   = "m"
  filter = "resource.type=\"cloud_function\" AND severity>=ERROR" # want: deny_log_metric_function_type
}

resource "google_logging_metric" "spaced" {
  name   = "m"
  filter = "severity>=ERROR AND resource.type = cloud_function" # want: deny_log_metric_function_type
}

resource "google_logging_metric" "heredoc" {
  name   = "m"
  filter = local.heredoc # want: deny_log_metric_function_type
}

resource "google_logging_metric" "current" {
  name   = "m"
  filter = "resource.type=\"cloud_run_revision\" AND resource.labels.service_name=\"cloud_function\""
}

resource "google_logging_metric" "both_generations" {
  name   = "m"
  filter = "resource.type=\"cloud_function\" OR resource.type=\"cloud_run_revision\""
}

resource "google_logging_metric" "excluded" {
  name   = "m"
  filter = "resource.type!=\"cloud_function\""
}

resource "google_logging_metric" "unknown_until_plan" {
  name   = "m"
  filter = var.unset
}

# Cloud Monitoring still names a function's own metrics this way.
resource "google_monitoring_alert_policy" "execution_metric" {
  display_name = "a"
  severity     = "ERROR"
  conditions {
    display_name = "c"
    condition_threshold {
      filter = "resource.type=\"cloud_function\" AND metric.type=\"cloudfunctions.googleapis.com/function/execution_count\""
    }
  }
}
