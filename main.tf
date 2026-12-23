
terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 7.0"
    }
  }
}

resource "google_pubsub_topic" "main" {
  name   = var.topic_name
  labels = var.topic_labels
}

resource "google_storage_bucket" "main" {
  name                        = var.gcs_bucket_name
  location                    = var.gcs_bucket_location
  labels                      = var.gcs_bucket_labels
  public_access_prevention    = "enforced"
  storage_class               = "STANDARD"
  uniform_bucket_level_access = true

  versioning {
    enabled = true
  }

  lifecycle_rule {
    action {
      type = "Delete"
    }
    condition {
      age                        = 0
      days_since_custom_time     = 0
      days_since_noncurrent_time = 0
      matches_prefix             = []
      matches_storage_class      = []
      matches_suffix             = []
      num_newer_versions         = 2
      with_state                 = "ARCHIVED"
    }
  }
  lifecycle_rule {
    action {
      type = "Delete"
    }
    condition {
      age                        = 0
      days_since_custom_time     = 0
      days_since_noncurrent_time = 180
      matches_prefix             = []
      matches_storage_class      = []
      matches_suffix             = []
      num_newer_versions         = 0
      with_state                 = "ANY"
    }
  }
}

resource "google_service_account" "cf-function" {
  account_id   = var.service_account_id
  display_name = var.service_account_name
}

resource "google_storage_bucket_object" "cf-source" {
  name   = "${var.cloud_function_name}/cf-source-by-tf-${data.archive_file.cf-source.output_sha256}.zip"
  bucket = data.google_storage_bucket.cloud-function-build-bucket.name
  source = data.archive_file.cf-source.output_path
}

resource "google_cloudfunctions2_function" "main" {
  name        = var.cloud_function_name
  description = "Dead-letter handler for topic ${var.topic_name}"
  location    = var.cloud_function_location

  build_config {
    runtime     = "python310"
    entry_point = "main"

    source {
      storage_source {
        bucket = google_storage_bucket_object.cf-source.bucket
        object = google_storage_bucket_object.cf-source.name
      }
    }
  }

  service_config {
    service_account_email          = google_service_account.cf-function.email
    all_traffic_on_latest_revision = true
    ingress_settings               = "ALLOW_ALL"

    max_instance_count               = 2
    max_instance_request_concurrency = 100

    available_cpu    = 1
    available_memory = "2Gi"

    timeout_seconds = 30

    environment_variables = {
      GCS_BUCKET = var.gcs_bucket_name
    }
  }

  event_trigger {
    event_type            = "google.cloud.pubsub.topic.v1.messagePublished"
    retry_policy          = "RETRY_POLICY_RETRY"
    pubsub_topic          = google_pubsub_topic.main.id
    service_account_email = google_service_account.cf-function.email
    trigger_region        = var.cloud_function_location
  }
}

resource "google_pubsub_topic_iam_member" "main" {
  project = google_pubsub_topic.main.project
  topic   = google_pubsub_topic.main.name
  role    = "roles/pubsub.publisher"
  member  = "serviceAccount:service-${data.google_project.main.number}@gcp-sa-pubsub.iam.gserviceaccount.com"
}

resource "google_storage_bucket_iam_member" "main_create" {
  bucket = google_storage_bucket.main.name
  role   = "roles/storage.objectCreator"
  member = google_service_account.cf-function.member
}

resource "google_storage_bucket_iam_member" "main_viewer" {
  bucket = google_storage_bucket.main.name
  role   = "roles/storage.objectViewer"
  member = google_service_account.cf-function.member
}

resource "google_cloud_run_service_iam_member" "cf-function" {
  location = google_cloudfunctions2_function.main.location
  project  = google_cloudfunctions2_function.main.project
  service  = google_cloudfunctions2_function.main.name
  role     = "roles/run.invoker"
  member   = google_service_account.cf-function.member
}
