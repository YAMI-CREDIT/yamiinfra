variable "northflank_account_id" {
  description = "AWS account ID that hosts the Northflank BYOC role used to assume the Rekognition role"
  type        = string
}

variable "northflank_external_id" {
  description = "Shared external ID required by the Northflank BYOC trust policy"
  type        = string
  sensitive   = true
}

variable "role_name" {
  description = "Name of the IAM role the backend assumes to call Rekognition CompareFaces"
  type        = string
  default     = "northflank-workload-role"
}
