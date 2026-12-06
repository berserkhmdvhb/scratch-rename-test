variable "org" {
  type        = string
  description = "The GitHub organization this root manages."
  default     = "lodestar-platform"
}

variable "release_app_id" {
  type        = number
  sensitive   = true
  description = "Numeric ID of the release GitHub App; it may bypass the release-tags ruleset. A private input (see README.md)."
}

variable "owner_user_id" {
  type        = number
  sensitive   = true
  description = "Numeric ID of the organization owner's user; the reviewer of the protected environments. A private input (see README.md)."
}

variable "state_bucket" {
  type        = string
  description = "State bucket created by bootstrap/."
}

variable "state_prefix" {
  type        = string
  description = "Prefix (folder) of this root's state inside the state bucket."
  default     = "github"
}

variable "state_kms_key_id" {
  type        = string
  description = "Full id of the Cloud KMS key that encrypts state and plans (bootstrap/ output kms_key_id)."
}
