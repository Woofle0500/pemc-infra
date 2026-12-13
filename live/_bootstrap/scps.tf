// Service control policies for the sandbox OU.

data "aws_organizations_organization" "this" {}

locals {
  // Taken from AWS Control Tower's "Deny access to AWS based on the requested
  // AWS Region" control, which is AWS's published list of global services:
  // https://docs.aws.amazon.com/controltower/latest/controlreference/primary-region-deny-policy.html
  // Their requests are served from us-east-1, so without this list the region
  // lock would deny them. Copied as is; when AWS adds a service, update from
  // that page instead of editing by hand.
  global_service_actions = [
    "a4b:*",
    "access-analyzer:*",
    "account:*",
    "acm:*",
    "activate:*",
    "artifact:*",
    "aws-marketplace-management:*",
    "aws-marketplace:*",
    "aws-portal:*",
    "billing:*",
    "billingconductor:*",
    "budgets:*",
    "ce:*",
    "chatbot:*",
    "chime:*",
    "cloudfront:*",
    "cloudtrail:LookupEvents",
    "compute-optimizer:*",
    "config:*",
    "consoleapp:*",
    "consolidatedbilling:*",
    "cur:*",
    "datapipeline:GetAccountLimits",
    "devicefarm:*",
    "directconnect:*",
    "ec2:DescribeRegions",
    "ec2:DescribeTransitGateways",
    "ec2:DescribeVpnGateways",
    "ecr-public:*",
    "fms:*",
    "freetier:*",
    "globalaccelerator:*",
    "health:*",
    "iam:*",
    "importexport:*",
    "invoicing:*",
    "iq:*",
    "kms:*",
    "license-manager:ListReceivedLicenses",
    "lightsail:Get*",
    "mobileanalytics:*",
    "networkmanager:*",
    "notifications-contacts:*",
    "notifications:*",
    "organizations:*",
    "payments:*",
    "pricing:*",
    "quicksight:DescribeAccountSubscription",
    "resource-explorer-2:*",
    "route53-recovery-cluster:*",
    "route53-recovery-control-config:*",
    "route53-recovery-readiness:*",
    "route53:*",
    "route53domains:*",
    "s3:CreateMultiRegionAccessPoint",
    "s3:DeleteMultiRegionAccessPoint",
    "s3:DescribeMultiRegionAccessPointOperation",
    "s3:GetAccountPublicAccessBlock",
    "s3:GetBucketLocation",
    "s3:GetBucketPolicyStatus",
    "s3:GetBucketPublicAccessBlock",
    "s3:GetMultiRegionAccessPoint",
    "s3:GetMultiRegionAccessPointPolicy",
    "s3:GetMultiRegionAccessPointPolicyStatus",
    "s3:GetStorageLensConfiguration",
    "s3:GetStorageLensDashboard",
    "s3:ListAllMyBuckets",
    "s3:ListMultiRegionAccessPoints",
    "s3:ListStorageLensConfigurations",
    "s3:PutAccountPublicAccessBlock",
    "s3:PutMultiRegionAccessPointPolicy",
    "savingsplans:*",
    "shield:*",
    "sso:*",
    "sts:*",
    "support:*",
    "supportapp:*",
    "supportplans:*",
    "sustainability:*",
    "tag:GetResources",
    "tax:*",
    "trustedadvisor:*",
    "vendor-insights:ListEntitledSecurityProfiles",
    "waf-regional:*",
    "waf:*",
    "wafv2:*",
  ]
}

// SCP 1: nothing outside the allowed region, except global services.
data "aws_iam_policy_document" "region_lock" {
  statement {
    sid         = "DenyOutsideAllowedRegion"
    effect      = "Deny"
    not_actions = local.global_service_actions
    resources   = ["*"]
    condition {
      test     = "StringNotEquals"
      variable = "aws:RequestedRegion"
      values   = [var.allowed_region]
    }
  }
}

// SCP 2: the identity that lets us and the ci pipeline in can only be changed by the admin SSO role. This is the second stop if a permissions boundary has a mistake: an SCP can't be edited from inside the member account.
data "aws_iam_policy_document" "protect_identity" {
  statement {
    sid    = "DenyChangesToProtectedRoles"
    effect = "Deny"
    actions = [
      "iam:AttachRolePolicy",
      "iam:DeleteRole",
      "iam:DeleteRolePermissionsBoundary",
      "iam:DeleteRolePolicy",
      "iam:DetachRolePolicy",
      "iam:PutRolePermissionsBoundary",
      "iam:PutRolePolicy",
      "iam:TagRole",
      "iam:UntagRole",
      "iam:UpdateAssumeRolePolicy",
      "iam:UpdateRole",
      "iam:UpdateRoleDescription",
    ]
    resources = [
      "arn:aws:iam::*:role/pemc-plan",
      "arn:aws:iam::*:role/pemc-apply",
      "arn:aws:iam::*:role/OrganizationAccountAccessRole",
    ]
    condition {
      test     = "ArnNotLike"
      variable = "aws:PrincipalArn"
      values   = [var.admin_sso_role_arn_pattern]
    }
  }

  statement {
    sid    = "DenyChangesToBoundaryPolicies"
    effect = "Deny"
    actions = [
      "iam:CreatePolicyVersion",
      "iam:DeletePolicy",
      "iam:DeletePolicyVersion",
      "iam:SetDefaultPolicyVersion",
      "iam:TagPolicy",
      "iam:UntagPolicy",
    ]
    resources = [
      "arn:aws:iam::*:policy/pemc-plan-boundary",
      "arn:aws:iam::*:policy/pemc-apply-boundary",
    ]
    condition {
      test     = "ArnNotLike"
      variable = "aws:PrincipalArn"
      values   = [var.admin_sso_role_arn_pattern]
    }
  }

  statement {
    sid    = "DenyChangesToGithubOidcProvider"
    effect = "Deny"
    actions = [
      "iam:AddClientIDToOpenIDConnectProvider",
      "iam:DeleteOpenIDConnectProvider",
      "iam:RemoveClientIDFromOpenIDConnectProvider",
      "iam:TagOpenIDConnectProvider",
      "iam:UntagOpenIDConnectProvider",
      "iam:UpdateOpenIDConnectProviderThumbprint",
    ]
    resources = ["arn:aws:iam::*:oidc-provider/token.actions.githubusercontent.com"]
    condition {
      test     = "ArnNotLike"
      variable = "aws:PrincipalArn"
      values   = [var.admin_sso_role_arn_pattern]
    }
  }
}

// SCP 3: cost and baseline guardrails.
data "aws_iam_policy_document" "cost_and_baseline" {
  statement {
    sid       = "DenyNatGatewayCreation"
    effect    = "Deny"
    actions   = ["ec2:CreateNatGateway"]
    resources = ["*"]
  }

  // RunInstances is authorised aginast not only ec2, but also volume, network interface, AMi etc. they dont have the InstanceType key, a non-present key is evaluated to true during StringNotEquals, which would deny every RunInstance call, hence we are scoping it.
  statement {
    sid       = "DenyInstanceTypesOutsideAllowList"
    effect    = "Deny"
    actions   = ["ec2:RunInstances"]
    resources = ["arn:aws:ec2:*:*:instance/*"]
    condition {
      test     = "StringNotEquals"
      variable = "ec2:InstanceType"
      values   = var.allowed_instance_types
    }
  }

  // DisableEbsEncryptionByDefault and PutAccountPublicAccessBlock keep the
  // account settings in live/sandbox/_bootstrap (aws_ebs_encryption_by_default,
  // aws_s3_account_public_access_block) from being switched off.
  // LeaveOrganization is there because an account outside the organization
  // has no SCPs at all.
  statement {
    sid    = "DenyBaselineTampering"
    effect = "Deny"
    actions = [
      "ec2:DisableEbsEncryptionByDefault",
      "s3:PutAccountPublicAccessBlock",
      "organizations:LeaveOrganization",
    ]
    resources = ["*"]
  }
}

locals {
  scps = {
    "pemc-region-lock" = {
      description = "Deny every action outside ${var.allowed_region}, except global services."
      content     = data.aws_iam_policy_document.region_lock.json
    }
    "pemc-protect-identity" = {
      description = "Only the admin SSO role may change pemc-plan, pemc-apply, their boundaries, OrganizationAccountAccessRole and the GitHub OIDC provider."
      content     = data.aws_iam_policy_document.protect_identity.json
    }
    "pemc-cost-and-baseline" = {
      description = "Deny NAT gateways, instance types outside the allow list, and switching off the account's encryption and public access settings or leaving the organization."
      content     = data.aws_iam_policy_document.cost_and_baseline.json
    }
  }
}

resource "aws_organizations_policy" "scp" {
  for_each    = local.scps
  name        = each.key
  description = each.value.description
  type        = "SERVICE_CONTROL_POLICY"
  content     = each.value.content

  lifecycle {
    precondition {
      condition     = contains(data.aws_organizations_organization.this.enabled_policy_types, "SERVICE_CONTROL_POLICY")
      error_message = "SERVICE_CONTROL_POLICY is not enabled on the organization. Enable it under AWS Organizations > Policies first."
    }
  }
}

resource "aws_organizations_policy_attachment" "sandbox" {
  for_each  = aws_organizations_policy.scp
  policy_id = each.value.id
  target_id = var.sandbox_ou_id
}
