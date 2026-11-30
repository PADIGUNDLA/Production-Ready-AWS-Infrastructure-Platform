#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENVIRONMENT="${1:-}"

if [[ "${ENVIRONMENT}" != "dev" && "${ENVIRONMENT}" != "prod" ]]; then
  printf '%s\n' "Usage: bash scripts/deploy.sh <dev|prod>"
  exit 2
fi

ENVIRONMENT_DIR="${ROOT}/environments/${ENVIRONMENT}"
BACKEND_CONFIG="${ENVIRONMENT_DIR}/backend.hcl"
VARIABLES_FILE="${ENVIRONMENT_DIR}/terraform.tfvars"

if [[ ! -f "${BACKEND_CONFIG}" || ! -f "${VARIABLES_FILE}" ]]; then
  printf '%s\n' "Create ${BACKEND_CONFIG} and ${VARIABLES_FILE} from their .example files before planning."
  exit 1
fi

command -v aws >/dev/null 2>&1 || {
  printf '%s\n' "AWS CLI is required for the identity preflight."
  exit 1
}

command -v terraform >/dev/null 2>&1 || {
  printf '%s\n' "Terraform is required."
  exit 1
}

printf '%s\n' "This command performs an AWS identity check and creates a saved Terraform plan; it never applies changes."
read -r -p "Type PLAN-${ENVIRONMENT} to continue: " confirmation
if [[ "${confirmation}" != "PLAN-${ENVIRONMENT}" ]]; then
  printf '%s\n' "Planning cancelled."
  exit 1
fi

configured_profile="$(sed -nE 's/^[[:space:]]*aws_profile[[:space:]]*=[[:space:]]*"([^"]*)".*/\1/p' "${VARIABLES_FILE}" | tail -n 1)"
profile="${configured_profile:-${AWS_PROFILE:-}}"
if [[ -n "${profile}" ]]; then
  caller_arn="$(aws sts get-caller-identity --profile "${profile}" --query Arn --output text)"
else
  caller_arn="$(aws sts get-caller-identity --query Arn --output text)"
fi

if [[ "${caller_arn}" == *:root ]]; then
  printf '%s\n' "Refusing to plan with the AWS account root principal. Configure a non-root AWS CLI profile."
  exit 1
fi

printf 'Verified AWS caller: %s\n' "${caller_arn}"
terraform -chdir="${ENVIRONMENT_DIR}" init -input=false -backend-config=backend.hcl
terraform -chdir="${ENVIRONMENT_DIR}" plan -input=false -out="${ENVIRONMENT}.tfplan"
printf '%s\n' "Review the saved plan carefully. No infrastructure changes have been applied."
