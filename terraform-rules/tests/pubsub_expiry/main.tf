variable "never" {
  type    = string
  default = ""
}

variable "month" {
  type    = string
  default = "2678400s"
}

variable "unset" {
  type = string
}

resource "google_pubsub_subscription" "no_policy" { # want: deny_pubsub_can_expire
  name  = "s"
  topic = "t"
}

resource "google_pubsub_subscription" "switched_off" { # want: deny_pubsub_can_expire
  count = 0
  name  = "s"
  topic = "t"
}

resource "google_pubsub_subscription" "other_dynamic" { # want: deny_pubsub_can_expire
  name  = "s"
  topic = "t"
  dynamic "retry_policy" {
    for_each = [1]
    content {
      minimum_backoff = "10s"
    }
  }
}

resource "google_pubsub_subscription" "duration" {
  name  = "s"
  topic = "t"
  expiration_policy {
    ttl = "2592000s" # want: deny_pubsub_can_expire
  }
}

resource "google_pubsub_subscription" "duration_from_variable" {
  name  = "s"
  topic = "t"
  expiration_policy {
    ttl = var.month # want: deny_pubsub_can_expire
  }
}

resource "google_pubsub_subscription" "never" {
  name  = "s"
  topic = "t"
  expiration_policy {
    ttl = ""
  }
}

resource "google_pubsub_subscription" "never_from_variable" {
  name  = "s"
  topic = "t"
  expiration_policy {
    ttl = var.never
  }
}

resource "google_pubsub_subscription" "never_dynamic" {
  name  = "s"
  topic = "t"
  dynamic "expiration_policy" {
    for_each = [""]
    content {
      ttl = expiration_policy.value
    }
  }
}

resource "google_pubsub_subscription" "unknown_until_plan" {
  name  = "s"
  topic = "t"
  expiration_policy {
    ttl = var.unset
  }
}

# Scratch queue, meant to clean itself up.
# tflint-ignore: opa_deny_pubsub_can_expire
resource "google_pubsub_subscription" "excused" {
  name  = "s"
  topic = "t"
}
