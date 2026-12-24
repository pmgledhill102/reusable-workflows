resource "google_secret_manager_secret" "auto" {
  secret_id = "s"
  replication {
    auto {} # want: deny_secret_auto_replication
  }
}

resource "google_secret_manager_secret" "auto_with_key" {
  secret_id = "s"
  replication {
    auto { # want: deny_secret_auto_replication
      customer_managed_encryption {
        kms_key_name = "k"
      }
    }
  }
}

resource "google_secret_manager_secret" "regional" {
  secret_id = "s"
  replication {
    user_managed {
      replicas {
        location = "europe-west2"
      }
    }
  }
}
