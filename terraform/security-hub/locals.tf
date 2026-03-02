# locals.tf

locals {
  global = {
    tags = {
      Project    = "pkdcloud"
      Domain     = "infra"
      App        = "security-hub"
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

      security_hub_members = merge(
        local.sandbox.security_hub,
        local.dev.security_hub,
        local.stage.security_hub,
        local.prod.security_hub,
        local.core.security_hub
      )
    }

    pkdcloud-management-euw2 = {
      aws_region       = "eu-west-2"
      admin_account_id = "000000000000" # PLACEHOLDER

      # Datadog forwarder resources
      datadog_forwarder_function_name = "datadog-forwarder"

      security_hub_members = merge(
        local.sandbox.security_hub,
        local.dev.security_hub,
        local.stage.security_hub,
        local.prod.security_hub,
        local.core.security_hub
      )
    }
  }

  workspace = local.env[terraform.workspace]
}
