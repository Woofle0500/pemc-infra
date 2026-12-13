variable "owner" {
  type    = string
  default = "woofle"
}

variable "environment" {
  type    = string
  default = "sandbox"
}

variable "cost_center" {
  type        = string
  default     = "sre"
  description = "the team responsible for the cost incurred by the resources provisioned; purely for internal budgeting and chargeback"
}

variable "state_bucket_arn" {
  type    = string
  default = "arn:aws:s3:::woofle-pemc-tfstate-new"
}

variable "management_account_root_arn" {
  type    = string
  default = "arn:aws:iam::156766108646:root"
}

variable "management_sso_admin_role_arn_pattern" {
  type        = string
  default     = "arn:aws:iam::156766108646:role/aws-reserved/sso.amazonaws.com/ap-south-1/AWSReservedSSO_PEMCAdmin*"
  description = "ARN pattern (wildcarded, SSO permission-set roles get a random suffix) of the management account's PEMCAdmin SSO role."
}

variable "state_bucket_kms_cmk_arn" {
  type    = string
  default = "arn:aws:kms:ap-south-1:156766108646:key/7fa401a2-db04-4abf-ac76-3ac8aa94f4c5"
}

variable "oidc_provider_tag" {
  type = map(string)
  default = {
    "pemc:environment" = "platform"
  }
}

variable "kms_key_alias" {
  type    = string
  default = "alias/woofle-pemc-s3"
}

variable "kms_key_description" {
  type    = string
  default = "CMK for sandbox account s3 buckets"
}
