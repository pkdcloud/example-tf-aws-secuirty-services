# pkdcloud - AWS Security Services

Terraform modules for deploying AWS security services across an AWS Organization or a single account.

- **GuardDuty** - threat detection with org-wide protection plans, EBS malware scanning, and Datadog forwarding
- **Inspector** - vulnerability scanning for EC2, ECR, and Lambda across member accounts
- **Security Hub** - centralised security findings with Datadog forwarding

Each module uses Terraform workspaces to target different regions from the same codebase.

## Prerequisites

- Docker and Docker Compose
- AWS credentials (either `~/.aws` profiles or environment variables)
- An S3 bucket for Terraform state (and optionally a DynamoDB table for locking)

## Quick Start

```sh
# Build the container (Terraform 1.7 + AWS CLI)
docker compose build

# Plan a module
make plan \
  TERRAFORM_MODULE=guard-duty \
  TERRAFORM_WORKSPACE=pkdcloud-management-apse2 \
  TF_BACKEND_BUCKET=my-tf-state

# Apply
make apply \
  TERRAFORM_MODULE=guard-duty \
  TERRAFORM_WORKSPACE=pkdcloud-management-apse2 \
  TF_BACKEND_BUCKET=my-tf-state
```

## Repository Structure

```
.
├── Dockerfile                  # hashicorp/terraform:1.7 + aws-cli
├── Makefile                    # plan / apply / destroy targets
├── docker-compose.yml          # mounts workspace + ~/.aws credentials
├── scripts/
│   └── entrypoint.sh           # init, workspace select, command runner
└── terraform/
    ├── guard-duty/             # 9 files -org admin, features, members, EBS malware CLI workaround
    ├── inspector/              # 8 files -delegated admin, enabler, org config, members
    └── security-hub/           # 9 files -account, org admin, org config, members
```

Each module contains:

| File | Purpose |
|------|---------|
| `terraform.tf` | Provider versions and S3 backend |
| `locals.tf` | Workspace config, tags, feature flags |
| `main.tf` | Core resources |
| `eventbridge.tf` | Findings forwarded to Datadog (guard-duty and security-hub only) |
| `env_sandbox.tf` | Sandbox member accounts (1 placeholder entry) |
| `env_dev.tf` | Dev member accounts (2 placeholder entries) |
| `env_stage.tf` | Staging member accounts (2 placeholder entries) |
| `env_prod.tf` | Production member accounts (2 placeholder entries) |
| `env_core.tf` | Core/infrastructure member accounts (2 placeholder entries) |

## Make Targets

| Target | Description |
|--------|-------------|
| `make help` | Show usage and parameters |
| `make plan` | Run `terraform plan` |
| `make apply` | Run `terraform apply -auto-approve` |
| `make destroy` | Run `terraform destroy -auto-approve` |

### Required Parameters

| Parameter | Description |
|-----------|-------------|
| `TERRAFORM_MODULE` | Module to deploy: `guard-duty`, `inspector`, or `security-hub` |
| `TERRAFORM_WORKSPACE` | Workspace name -must match a key in the module's `locals.tf` |
| `TF_BACKEND_BUCKET` | S3 bucket for Terraform state |

### Optional Parameters

| Parameter | Default | Description |
|-----------|---------|-------------|
| `TF_BACKEND_REGION` | `ap-southeast-2` | Region of the state bucket |
| `TF_BACKEND_DYNAMODB_TABLE` | _(none)_ | DynamoDB table for state locking |

## Configuration

All account-specific values are marked with `# PLACEHOLDER` comments. Before deploying, update:

1. **`locals.tf`** in each module -set `admin_account_id` to your management account ID
2. **`env_*.tf`** files -replace member account IDs, emails, and map keys with your real accounts
3. **Workspace keys** in `locals.tf` -rename if your naming convention differs

### Workspace Naming

Workspaces follow the pattern `{project}-management-{region_short}`:

| Workspace | Region |
|-----------|--------|
| `pkdcloud-management-apse2` | ap-southeast-2 |
| `pkdcloud-management-euw2` | eu-west-2 |

Add or remove workspace entries in `locals.tf` to match your target regions.

## Example: Centralised Multi-Account Deployment

This is the intended use case -a management account that administers security services across an entire AWS Organization.

### 1. Configure your accounts

Suppose your org management account is `111111111111` and you have three member accounts. Edit each module's files:

**`terraform/guard-duty/locals.tf`** (and similarly for inspector and security-hub):
```hcl
pkdcloud-management-apse2 = {
  aws_region       = "ap-southeast-2"
  admin_account_id = "111111111111"  # your management account
  # ... rest of config
}
```

**`terraform/guard-duty/env_prod.tf`**:
```hcl
locals {
  prod = {
    guard_duty = {
      myapp-api-prod = {
        account_id = "222222222222"
        email      = "aws+api-prod@mycompany.com"
      }
      myapp-web-prod = {
        account_id = "333333333333"
        email      = "aws+web-prod@mycompany.com"
      }
      myapp-data-prod = {
        account_id = "444444444444"
        email      = "aws+data-prod@mycompany.com"
      }
    }
  }
}
```

### 2. Set up state backend

```sh
# Create an S3 bucket and (optionally) a DynamoDB table for state locking
aws s3 mb s3://mycompany-tf-state --region ap-southeast-2
```

### 3. Deploy each module

Authenticate as your management account, then deploy all three modules in order:

```sh
# GuardDuty -ap-southeast-2
make plan \
  TERRAFORM_MODULE=guard-duty \
  TERRAFORM_WORKSPACE=pkdcloud-management-apse2 \
  TF_BACKEND_BUCKET=mycompany-tf-state

make apply \
  TERRAFORM_MODULE=guard-duty \
  TERRAFORM_WORKSPACE=pkdcloud-management-apse2 \
  TF_BACKEND_BUCKET=mycompany-tf-state

# Inspector -ap-southeast-2
make apply \
  TERRAFORM_MODULE=inspector \
  TERRAFORM_WORKSPACE=pkdcloud-management-apse2 \
  TF_BACKEND_BUCKET=mycompany-tf-state

# Security Hub -ap-southeast-2
make apply \
  TERRAFORM_MODULE=security-hub \
  TERRAFORM_WORKSPACE=pkdcloud-management-apse2 \
  TF_BACKEND_BUCKET=mycompany-tf-state
```

To cover a second region, repeat with the `euw2` workspace:

```sh
make apply \
  TERRAFORM_MODULE=guard-duty \
  TERRAFORM_WORKSPACE=pkdcloud-management-euw2 \
  TF_BACKEND_BUCKET=mycompany-tf-state
```

### 4. Adding a new member account

Add an entry to the relevant `env_*.tf` file in each module, then re-run `make apply`. The member will be enrolled automatically.

## Example: Single Account Deployment

For a standalone AWS account (no organization), the approach is simpler. You only need GuardDuty and Security Hub enabled on the account itself -no member accounts, no delegated admin.

### 1. Strip org resources

Create a simplified `main.tf` for each service. For example, **`terraform/guard-duty/main.tf`** becomes:

```hcl
# Enable GuardDuty on this account
resource "aws_guardduty_detector" "this" {
  enable = true

  datasources {
    s3_logs {
      enable = true
    }
    kubernetes {
      audit_logs {
        enable = true
      }
    }
    malware_protection {
      scan_ec2_instance_with_findings {
        ebs_volumes {
          enable = true
        }
      }
    }
  }
}
```

**`terraform/security-hub/main.tf`** becomes:

```hcl
resource "aws_securityhub_account" "this" {
  enable_default_standards = true
}
```

**`terraform/inspector/main.tf`** becomes:

```hcl
resource "aws_inspector2_enabler" "this" {
  account_ids    = [local.workspace.admin_account_id]
  resource_types = ["ECR", "EC2", "LAMBDA", "LAMBDA_CODE"]
}
```

### 2. Simplify locals

Remove the member account merges and org-specific fields from `locals.tf`. You can also remove all the `env_*.tf` files since there are no member accounts:

```hcl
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
    pkdcloud-personal-apse2 = {
      aws_region       = "ap-southeast-2"
      admin_account_id = "111111111111"
    }
  }

  workspace = local.env[terraform.workspace]
}
```

### 3. Deploy

```sh
make apply \
  TERRAFORM_MODULE=guard-duty \
  TERRAFORM_WORKSPACE=pkdcloud-personal-apse2 \
  TF_BACKEND_BUCKET=my-personal-tf-state
```

## AWS Credentials

The container mounts `~/.aws` read-only and passes through credential environment variables. Use whichever method suits your setup:

```sh
# Option A: Named profile (via ~/.aws/credentials or SSO)
export AWS_PROFILE=management-admin
make plan TERRAFORM_MODULE=guard-duty ...

# Option B: Environment variables (e.g. from aws-vault or similar)
export AWS_ACCESS_KEY_ID=AKIA...
export AWS_SECRET_ACCESS_KEY=...
export AWS_SESSION_TOKEN=...
make plan TERRAFORM_MODULE=guard-duty ...
```

## Notes

- **GuardDuty EBS malware scanning** uses a `null_resource` with `local-exec` to call `aws guardduty update-malware-scan-settings` -this is a workaround for a [Terraform provider limitation](https://github.com/hashicorp/terraform-provider-aws/issues/33979). This is why the Docker image includes `aws-cli`.
- **Runtime Monitoring** is commented out in `guard-duty/main.tf` due to a [provider bug](https://github.com/hashicorp/terraform-provider-aws/issues/36695).
- **EventBridge rules** in guard-duty and security-hub forward findings to a Datadog forwarder Lambda. If you don't use Datadog, remove `eventbridge.tf` and the `datadog_forwarder_function_name` from `locals.tf`.
- State is stored per-module at `{TF_MODULE}/terraform.tfstate` within your S3 bucket, with workspace isolation.
