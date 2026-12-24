variable "always_on" {
  type    = bool
  default = false
}

variable "unset" {
  type = bool
}

resource "google_cloud_run_v2_service" "omitted" {
  name = "s"
  template {
    containers {
      image = "i"
      resources { # want: deny_cloud_run_idle_cpu_billed
        limits = { cpu = "1" }
      }
    }
  }
}

resource "google_cloud_run_v2_service" "switched_off" {
  count = 0
  name  = "s"
  template {
    containers {
      image = "i"
      resources { # want: deny_cloud_run_idle_cpu_billed
        limits = { cpu = "1" }
      }
    }
  }
}

resource "google_cloud_run_v2_service" "false" {
  name = "s"
  template {
    containers {
      image = "i"
      resources {
        cpu_idle = false # want: deny_cloud_run_idle_cpu_billed
      }
    }
  }
}

resource "google_cloud_run_v2_service" "false_from_variable" {
  name = "s"
  template {
    containers {
      image = "i"
      resources {
        cpu_idle = var.always_on # want: deny_cloud_run_idle_cpu_billed
      }
    }
  }
}

resource "google_cloud_run_v2_service" "second_container" {
  name = "s"
  template {
    containers {
      image = "i"
      resources {
        cpu_idle = true
      }
    }
    containers {
      image = "sidecar"
      resources { # want: deny_cloud_run_idle_cpu_billed
        limits = { cpu = "1" }
      }
    }
  }
}

resource "google_cloud_run_v2_service" "true" {
  name = "s"
  template {
    containers {
      image = "i"
      resources {
        cpu_idle = true
      }
    }
  }
}

resource "google_cloud_run_v2_service" "no_resources" {
  name = "s"
  template {
    containers {
      image = "i"
    }
  }
}

resource "google_cloud_run_v2_service" "unknown_until_plan" {
  name = "s"
  template {
    containers {
      image = "i"
      resources {
        cpu_idle = var.unset
      }
    }
  }
}

resource "google_cloud_run_v2_service" "unknown_from_for_each" {
  for_each = { a = true }
  name     = each.key
  template {
    containers {
      image = "i"
      resources {
        cpu_idle = each.value
      }
    }
  }
}

resource "google_cloud_run_v2_service" "excused" {
  name = "s"
  template {
    containers {
      image = "i"
      resources {
        # Works in the background between requests.
        # tflint-ignore: opa_deny_cloud_run_idle_cpu_billed
        cpu_idle = false
      }
    }
  }
}
