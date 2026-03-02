locals {
  global = {
    tags = {
      Project    = "pkdcloud"
      Domain     = "infra"
      App        = "inspector"
      Billing    = "infra"
      Deployment = "local-machine-deployment"
    }
  }

  env = {
    pkdcloud-management-apse2 = {
      aws_region       = "ap-southeast-2"
      admin_account_id = "000000000000" # PLACEHOLDER

      inspector_members = merge(
        local.sandbox.inspector,
        local.dev.inspector,
        local.stage.inspector,
        local.prod.inspector,
        local.core.inspector
      )
    }

    pkdcloud-management-euw2 = {
      aws_region       = "eu-west-2"
      admin_account_id = "000000000000" # PLACEHOLDER

      inspector_members = merge(
        local.sandbox.inspector,
        local.dev.inspector,
        local.stage.inspector,
        local.prod.inspector,
        local.core.inspector
      )
    }
  }

  workspace = local.env[terraform.workspace]
}
