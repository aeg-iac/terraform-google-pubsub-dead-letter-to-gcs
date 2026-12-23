# terraform-google-pubsub-dead-letter-to-gcs

Terraform module that creates a Pub/Sub topic for dead-letter messages and a Cloud Function (2nd gen) that stores each dead-lettered message as a JSON object in a GCS bucket.

## Resources

- `data.google_project.main`
- `data.google_storage_bucket.cloud-function-build-bucket`
- `data.archive_file.cf-source` (Will create a zip file locally at `(root)/.terraform/tmp/cf-source-*.zip`)
- `resource.google_pubsub_topic.main`
- `resource.google_storage_bucket.main`
- `resource.google_service_account.cf-function`
- `resource.google_storage_bucket_object.cf-source` (Cloud function source code to build)
- `resource.google_cloudfunctions2_function.main`
- `resource.google_storage_bucket_iam_member.main` (Grant create object permission to GCS bucket to service account)
- `resource.google_cloud_run_service_iam_member.cf-function` (Grant invoke cloud run permission to Pub/Sub subscriber)
- `variable.topic_name`
- `variable.topic_labels` (optional)
- `variable.gcs_bucket_name`
- `variable.gcs_bucket_location` (optional)
- `variable.gcs_bucket_labels` (optional)
- `variable.service_account_id`
- `variable.service_account_name` (optional)
- `variable.cloud_function_name`
- `variable.cloud_function_location`
- `variable.cloud_function_source_gcs_bucket_name`
- `output.topic_id`

## How to use

```tf
terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 7.0"
    }
  }
}

provider "google" {
  project = "YOUR_GCP_PROJECT"
}

resource "google_storage_bucket" "cloud-function-source-us-central1" {
  name                        = "gcf-v2-sources-us-central1"
  project                     = "YOUR_GCP_PROJECT"
  storage_class               = "STANDARD"
  public_access_prevention    = "enforced"
  location                    = "US"
  force_destroy               = false
  uniform_bucket_level_access = true

  labels = {
    "team" = "my-team"
  }
}

module "pubsub-dead-letter-to-gcs" {
  source              = "git::https://github.com/aeg-iac/terraform-google-pubsub-dead-letter-to-gcs.git?ref=v1.0.0"
  topic_name          = "my-dead-letter"
  gcs_bucket_name     = "myteam-dead-letter"
  gcs_bucket_location = "US"
  service_account_id  = "cloud-function-dead-letter-handler"
  cloud_function_name = "pubsub-deadletter-handler"
  cloud_function_location = "us-central1"

  cloud_function_source_gcs_bucket_name = "gcf-v2-sources-us-central1"
}
```
