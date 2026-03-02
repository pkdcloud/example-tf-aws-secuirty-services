.PHONY: help plan apply destroy

TERRAFORM_MODULE      ?=
TERRAFORM_WORKSPACE   ?=
TF_BACKEND_BUCKET     ?=
TF_BACKEND_REGION     ?= ap-southeast-2
TF_BACKEND_DYNAMODB_TABLE ?=

define check_required
	@if [ -z "$(TERRAFORM_MODULE)" ];    then echo "ERROR: TERRAFORM_MODULE is required";    exit 1; fi
	@if [ -z "$(TERRAFORM_WORKSPACE)" ]; then echo "ERROR: TERRAFORM_WORKSPACE is required"; exit 1; fi
	@if [ -z "$(TF_BACKEND_BUCKET)" ];   then echo "ERROR: TF_BACKEND_BUCKET is required";   exit 1; fi
endef

help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | \
		awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-12s\033[0m %s\n", $$1, $$2}'
	@echo ""
	@echo "Required parameters:"
	@echo "  TERRAFORM_MODULE       Module to run (guard-duty, inspector, security-hub)"
	@echo "  TERRAFORM_WORKSPACE    Workspace name (e.g. pkdcloud-management-apse2)"
	@echo "  TF_BACKEND_BUCKET      S3 bucket for Terraform state"
	@echo ""
	@echo "Optional parameters:"
	@echo "  TF_BACKEND_REGION      Backend region (default: ap-southeast-2)"
	@echo "  TF_BACKEND_DYNAMODB_TABLE  DynamoDB table for state locking"
	@echo ""
	@echo "Example:"
	@echo "  make plan TERRAFORM_MODULE=guard-duty TERRAFORM_WORKSPACE=pkdcloud-management-apse2 TF_BACKEND_BUCKET=my-tf-state"

plan: ## Run terraform plan
	$(call check_required)
	docker compose run --rm \
		-e TF_MODULE=$(TERRAFORM_MODULE) \
		-e TF_WORKSPACE_NAME=$(TERRAFORM_WORKSPACE) \
		-e TF_COMMAND=plan \
		-e TF_BACKEND_BUCKET=$(TF_BACKEND_BUCKET) \
		-e TF_BACKEND_REGION=$(TF_BACKEND_REGION) \
		-e TF_BACKEND_DYNAMODB_TABLE=$(TF_BACKEND_DYNAMODB_TABLE) \
		terraform

apply: ## Run terraform apply
	$(call check_required)
	docker compose run --rm \
		-e TF_MODULE=$(TERRAFORM_MODULE) \
		-e TF_WORKSPACE_NAME=$(TERRAFORM_WORKSPACE) \
		-e TF_COMMAND=apply \
		-e TF_BACKEND_BUCKET=$(TF_BACKEND_BUCKET) \
		-e TF_BACKEND_REGION=$(TF_BACKEND_REGION) \
		-e TF_BACKEND_DYNAMODB_TABLE=$(TF_BACKEND_DYNAMODB_TABLE) \
		terraform

destroy: ## Run terraform destroy
	$(call check_required)
	docker compose run --rm \
		-e TF_MODULE=$(TERRAFORM_MODULE) \
		-e TF_WORKSPACE_NAME=$(TERRAFORM_WORKSPACE) \
		-e TF_COMMAND=destroy \
		-e TF_BACKEND_BUCKET=$(TF_BACKEND_BUCKET) \
		-e TF_BACKEND_REGION=$(TF_BACKEND_REGION) \
		-e TF_BACKEND_DYNAMODB_TABLE=$(TF_BACKEND_DYNAMODB_TABLE) \
		terraform
