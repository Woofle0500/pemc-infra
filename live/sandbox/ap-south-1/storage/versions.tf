terraform {
  required_version = "~> 1.15.9"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.64"
    }
  }
  backend "s3" {
    bucket       = "woofle-pemc-tfstate-new"
    key          = "live/sandbox/ap-south-1/storage/terraform.tfstate"
    region       = "ap-south-1"
    encrypt      = true
    kms_key_id   = "arn:aws:kms:ap-south-1:156766108646:key/7fa401a2-db04-4abf-ac76-3ac8aa94f4c5"
    use_lockfile = true
  }
}
