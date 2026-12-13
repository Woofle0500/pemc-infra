variable "owner" {
  type    = string
  default = "woofle"
}

variable "environment" {
  type    = string
  default = "platform"
}

variable "cost_center" {
  type        = string
  default     = "sre"
  description = "the team responsible for the cost incurred by the resources provisioned; purely for internal budgeting and chargeback"
}

variable "state_bucket_name" {
  type    = string
  default = "woofle-pemc-tfstate-new"
}

variable "management_cmk_alias" {
  type        = string
  default     = "alias/woofle-pemc-tfstate"
  description = "Alias for the CMK dedicated to the state bucket."
}

variable "tf_run_bucket_name" {
  type        = string
  default     = "woofle-pemc-tf-run-new"
  description = "Bucket holding per-run Terraform artifacts (plan outputs written by pemc-management-plan, apply outputs written by pemc-management-apply)."
}

variable "tf_run_cmk_alias" {
  type        = string
  default     = "alias/woofle-pemc-tf-run"
  description = "Alias for the CMK dedicated to the tf run bucket."
}

variable "sandbox_ou_id" {
  type        = string
  default     = "ou-1dzi-ipkeqwbv"
  description = "ID of the sandbox OU (ou-xxxx-xxxxxxxx) the SCPs are attached to."
  validation {
    condition     = can(regex("^ou-[0-9a-z]{4,32}-[0-9a-z]{8,32}$", var.sandbox_ou_id))
    error_message = "sandbox_ou_id must be an OU id like ou-ab12-cd34ef56."
  }
}

variable "allowed_region" {
  type        = string
  default     = "ap-south-1"
  description = "The only region the sandbox OU may use, apart from global services."
}

variable "admin_sso_role_arn_pattern" {
  type        = string
  default     = "arn:aws:iam::*:role/aws-reserved/sso.amazonaws.com/*/AWSReservedSSO_PEMCAdmin_*"
  description = "The only caller allowed to change the pipeline's identity (pemc-plan, pemc-apply, their boundaries, OrganizationAccountAccessRole and the GitHub OIDC provider). SSO permission-set roles get a random suffix, hence the wildcards."
}

variable "allowed_instance_types" {
  type        = list(string)
  default     = ["t3.micro", "t3.small", "t4g.micro"]
  description = "EC2 instance types that ec2:RunInstances may launch in the sandbox OU."
}
