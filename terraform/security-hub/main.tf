# main.tf

# Enables security hub for the account - required else configuring securityhub organization fails
resource "aws_securityhub_account" "this" {}

# Enables admin delegate on all org accounts
resource "aws_securityhub_organization_admin_account" "this" {
  depends_on = [aws_securityhub_account.this]

  admin_account_id = local.workspace.admin_account_id
}

#Creates configuration for Security Hub Organization
resource "aws_securityhub_organization_configuration" "this" {
  depends_on            = [aws_securityhub_organization_admin_account.this]
  auto_enable           = true
  auto_enable_standards = "DEFAULT"
}

# Add child accounts as securityhub members of the organization
resource "aws_securityhub_member" "member" {
  depends_on = [aws_securityhub_organization_admin_account.this]

  for_each   = local.workspace.security_hub_members
  account_id = each.value.account_id
  email      = each.value.email
  invite     = false

  # Open Issue: https://github.com/hashicorp/terraform-provider-aws/issues/24320
  lifecycle {
    ignore_changes = [invite, email]
  }
}
