#!/bin/sh
set -e

cd "/work/terraform/${TF_MODULE}"

# Build backend config flags
BACKEND_ARGS="-backend-config=bucket=${TF_BACKEND_BUCKET}"
BACKEND_ARGS="${BACKEND_ARGS} -backend-config=key=${TF_MODULE}/terraform.tfstate"
BACKEND_ARGS="${BACKEND_ARGS} -backend-config=region=${TF_BACKEND_REGION}"

if [ -n "${TF_BACKEND_DYNAMODB_TABLE}" ]; then
  BACKEND_ARGS="${BACKEND_ARGS} -backend-config=dynamodb_table=${TF_BACKEND_DYNAMODB_TABLE}"
fi

echo "==> terraform init"
terraform init ${BACKEND_ARGS}

echo "==> terraform workspace select ${TF_WORKSPACE_NAME}"
terraform workspace select "${TF_WORKSPACE_NAME}" || terraform workspace new "${TF_WORKSPACE_NAME}"

case "${TF_COMMAND}" in
  plan)
    terraform plan
    ;;
  apply)
    terraform apply -auto-approve
    ;;
  destroy)
    terraform destroy -auto-approve
    ;;
  *)
    echo "ERROR: Unknown command '${TF_COMMAND}'. Use plan, apply, or destroy."
    exit 1
    ;;
esac
