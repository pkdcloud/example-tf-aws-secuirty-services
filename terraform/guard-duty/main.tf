data "aws_guardduty_detector" "details" {}

resource "aws_guardduty_organization_admin_account" "this" {
  admin_account_id = local.workspace.admin_account_id
}

resource "aws_guardduty_organization_configuration" "this" {
  auto_enable_organization_members = "ALL" # [ALL, NEW, NONE]

  detector_id = data.aws_guardduty_detector.details.id

  datasources {
    s3_logs {
      auto_enable = local.workspace.enable_s3_logs_datasource
    }
    kubernetes {
      audit_logs {
        enable = local.workspace.enable_kubernetes_audit_logs_datasource
      }
    }
    malware_protection {
      scan_ec2_instance_with_findings {
        ebs_volumes {
          auto_enable = local.workspace.enable_malware_protection_ebs_volumes_datasource
        }
      }
    }
  }

  depends_on = [aws_guardduty_organization_admin_account.this]
}

resource "aws_guardduty_organization_configuration_feature" "ebs_malware_protection" {
  detector_id = data.aws_guardduty_detector.details.id
  name        = "EBS_MALWARE_PROTECTION"
  auto_enable = local.workspace.ebs_malware_protection_config
  depends_on = [
    aws_guardduty_organization_admin_account.this,
    data.aws_guardduty_detector.details
  ]
}

resource "aws_guardduty_organization_configuration_feature" "s3_data_events" {
  detector_id = data.aws_guardduty_detector.details.id
  name        = "S3_DATA_EVENTS"
  auto_enable = local.workspace.s3_data_events_config
  depends_on = [
    aws_guardduty_organization_admin_account.this,
    data.aws_guardduty_detector.details
  ]
}

resource "aws_guardduty_organization_configuration_feature" "rds_login_events" {
  detector_id = data.aws_guardduty_detector.details.id
  name        = "RDS_LOGIN_EVENTS"
  auto_enable = local.workspace.rds_login_events_config
  depends_on = [
    aws_guardduty_organization_admin_account.this,
    data.aws_guardduty_detector.details
  ]
}

resource "aws_guardduty_organization_configuration_feature" "lambda_network_logs" {
  detector_id = data.aws_guardduty_detector.details.id
  name        = "LAMBDA_NETWORK_LOGS"
  auto_enable = local.workspace.lambda_network_logs_config
  depends_on = [
    aws_guardduty_organization_admin_account.this,
    data.aws_guardduty_detector.details
  ]
}

resource "aws_guardduty_organization_configuration_feature" "eks_runtime_monitoring" {
  detector_id = data.aws_guardduty_detector.details.id
  name        = "EKS_RUNTIME_MONITORING"
  auto_enable = local.workspace.eks_runtime_monitoring_config

  depends_on = [
    aws_guardduty_organization_admin_account.this,
    data.aws_guardduty_detector.details
  ]

  additional_configuration {
    name        = "EKS_ADDON_MANAGEMENT"
    auto_enable = local.workspace.eks_runtime_monitoring_config
  }
}

# Current Issue: https://github.com/hashicorp/terraform-provider-aws/issues/36695
# Will be clickops into place until fix arrives for status flag which is not implemented.

# resource "aws_guardduty_organization_configuration_feature" "runtime_monitoring" {
#   detector_id = data.aws_guardduty_detector.details.id
#   name        = "RUNTIME_MONITORING"
#   auto_enable = local.workspace.runtime_monitoring_config
#   depends_on = [
#     aws_guardduty_organization_admin_account.this,
#     data.aws_guardduty_detector.details
#   ]

#   additional_configuration {
#     name        = "EC2_AGENT_MANAGEMENT"
#     auto_enable = "NONE"
#   }

#   additional_configuration {
#     name        = "ECS_FARGATE_AGENT_MANAGEMENT"
#     auto_enable = "NONE"
#   }

#   additional_configuration {
#     name        = "EKS_ADDON_MANAGEMENT"
#     auto_enable = "NONE"
#   }
# }

resource "aws_guardduty_member" "member" {
  for_each                   = local.workspace.guard_duty
  account_id                 = each.value.account_id
  detector_id                = data.aws_guardduty_detector.details.id
  email                      = each.value.email
  invite                     = false
  disable_email_notification = true

  # There is an existing issue for this https://github.com/hashicorp/terraform-provider-aws/issues/8206
  lifecycle {
    ignore_changes = [invite, email, disable_email_notification]
  }

  depends_on = [
    aws_guardduty_organization_admin_account.this,
    data.aws_guardduty_detector.details
  ]
}

# Current Issue : https://github.com/hashicorp/terraform-provider-aws/issues/33979
resource "null_resource" "enable_ebs_malware_scanning" {
  triggers = {
    GuardDutyMalwareConfig = jsonencode(local.workspace.ebs_malware_protection_exclusion_tags)
  }

  provisioner "local-exec" {
    command = <<EOT
    aws guardduty update-malware-scan-settings \
      --detector-id ${data.aws_guardduty_detector.details.id} \
      --scan-resource-criteria '{"Exclude": {"EC2_INSTANCE_TAG" : {"MapEquals": [{ "Key": "${local.workspace.ebs_malware_protection_exclusion_tags.Key}", "Value": "${local.workspace.ebs_malware_protection_exclusion_tags.Value}" }]}}}' \
      --ebs-snapshot-preservation "RETENTION_WITH_FINDING" \
      --region ${local.workspace.aws_region}
    EOT
  }
}
