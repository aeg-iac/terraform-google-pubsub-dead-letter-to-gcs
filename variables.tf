
variable "topic_name" {
  description = "Name of topic to handle Pub/Sub dead-letters"
  type        = string
}

variable "topic_labels" {
  description = "Labels of topic to handle Pub/Sub dead-letters"
  type        = map(string)
  default     = {}
}

variable "gcs_bucket_name" {
  description = "GCS bucket name to store Pub/Sub dead-letters"
  type        = string
}

variable "gcs_bucket_location" {
  description = "GCS bucket location to store Pub/Sub dead-letters"
  type        = string
  default     = "us"
}

variable "gcs_bucket_labels" {
  description = "GCS bucket labels to store Pub/Sub dead-letters"
  type        = map(string)
  default     = {}
}

variable "service_account_id" {
  description = "Service account ID to handle Pub/Sub dead-letters by Cloud Function"
  type        = string
}

variable "service_account_name" {
  description = "Service account name to handle Pub/Sub dead-letters by Cloud Function"
  type        = string
  default     = "Pub/Sub Dead Letter Handler"
}

variable "cloud_function_name" {
  description = "Cloud function name to handle Pub/Sub dead-letters"
  type        = string
}

variable "cloud_function_location" {
  description = "Cloud function location to handle Pub/Sub dead-letters"
  type        = string
}

variable "cloud_function_source_gcs_bucket_name" {
  description = "Cloud function need a GCS bucket to store source code for build"
  type        = string
}
