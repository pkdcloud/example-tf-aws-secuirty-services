locals {
  global = {
    tags = {
      Project    = "pkdcloud"
      Domain     = "infra"
      App        = "guard-duty"
      Billing    = "infra"
      Deployment = "local-machine-deployment"
    }
  }

  env = {
    pkdcloud-management-apse2 = {
      aws_region       = "ap-southeast-2"
      admin_account_id = "000000000000" # PLACEHOLDER

      # Datadog forwarder resources
      datadog_forwarder_function_name = "datadog-forwarder"

      # Org wide Protection Plans [NEW, ALL, NONE]
      ebs_malware_protection_config = "ALL"
      s3_data_events_config         = "ALL"
      rds_login_events_config       = "ALL"
      lambda_network_logs_config    = "ALL"
      eks_runtime_monitoring_config = "ALL"
      runtime_monitoring_config     = "ALL"

      # Org wide datasources [ true, false ]
      enable_s3_logs_datasource                        = true
      enable_kubernetes_audit_logs_datasource          = true
      enable_malware_protection_ebs_volumes_datasource = true

      ebs_malware_protection_exclusion_tags = {
        Key   = "GuardDutyMalwareScan"
        Value = "disabled"
      }

      guard_duty = merge(
        local.sandbox.guard_duty,
        local.dev.guard_duty,
        local.stage.guard_duty,
        local.prod.guard_duty,
        local.core.guard_duty
      )
    }

    pkdcloud-management-euw2 = {
      aws_region       = "eu-west-2"
      admin_account_id = "000000000000" # PLACEHOLDER

      # Datadog forwarder resources
      datadog_forwarder_function_name = "datadog-forwarder"

      # Org wide Protection Plans [NEW, ALL, NONE]
      ebs_malware_protection_config = "ALL"
      s3_data_events_config         = "ALL"
      rds_login_events_config       = "ALL"
      lambda_network_logs_config    = "ALL"
      eks_runtime_monitoring_config = "ALL"
      runtime_monitoring_config     = "ALL"

      # Org wide datasources [ true, false ]
      enable_s3_logs_datasource                        = true
      enable_kubernetes_audit_logs_datasource          = true
      enable_malware_protection_ebs_volumes_datasource = true

      ebs_malware_protection_exclusion_tags = {
        Key   = "GuardDutyMalwareScan"
        Value = "disabled"
      }

      guard_duty = merge(
        local.sandbox.guard_duty,
        local.dev.guard_duty,
        local.stage.guard_duty,
        local.prod.guard_duty,
        local.core.guard_duty
      )
    }
  }

  workspace = local.env[terraform.workspace]
}
