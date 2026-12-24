variable "unset" {
  type = string
}

resource "google_monitoring_alert_policy" "none" { # want: warn_alert_without_severity
  display_name = "a"
}

resource "google_monitoring_alert_policy" "critical" {
  display_name = "a"
  severity     = "CRITICAL"
}

resource "google_monitoring_alert_policy" "unknown_until_plan" {
  display_name = "a"
  severity     = var.unset
}
