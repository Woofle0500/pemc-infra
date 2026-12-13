// Account-wide settings that the cost-and-baseline SCP (live/_bootstrap/scps.tf) stops anyone from switching off.

// Every new EBS volume in this region is encrypted, whatever the caller asks for. The setting is per region, and the region-lock SCP leaves only one.
resource "aws_ebs_encryption_by_default" "this" {
  enabled = true
}

// Account-level S3 public access block. Overrides any bucket-level setting.
resource "aws_s3_account_public_access_block" "this" {
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}
