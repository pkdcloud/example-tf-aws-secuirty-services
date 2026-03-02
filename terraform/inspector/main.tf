resource "aws_inspector2_delegated_admin_account" "this" {
  account_id = local.workspace.admin_account_id
}

resource "aws_inspector2_enabler" "this" {
  account_ids    = [local.workspace.admin_account_id]
  resource_types = ["ECR", "EC2", "LAMBDA", "LAMBDA_CODE"]
}

resource "aws_inspector2_organization_configuration" "this" {
  auto_enable {
    ec2         = true
    ecr         = true
    lambda      = true
    lambda_code = true
  }
}

resource "aws_inspector2_member_association" "member" {
  for_each   = local.workspace.inspector_members
  account_id = each.value.account_id
}
