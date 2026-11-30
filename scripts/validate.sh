#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

command -v terraform >/dev/null 2>&1 || {
  printf '%s\n' "terraform is required; see docs/deployment-guide.md."
  exit 1
}

terraform -chdir="${ROOT}" fmt -check -recursive

PYTHON_BIN="${PYTHON:-}"
if [[ -z "${PYTHON_BIN}" ]]; then
  for candidate in python3 python; do
    if command -v "${candidate}" >/dev/null 2>&1; then
      PYTHON_BIN="${candidate}"
      break
    fi
  done
fi

if [[ -z "${PYTHON_BIN}" ]]; then
  printf '%s\n' "Python 3 is required to run infrastructure invariant tests."
  exit 1
fi

"${PYTHON_BIN}" "${ROOT}/tests/test_infrastructure.py"

for environment in dev prod; do
  environment_dir="${ROOT}/environments/${environment}"
  terraform -chdir="${environment_dir}" init -backend=false -input=false -no-color
  terraform -chdir="${environment_dir}" validate -no-color
done

if command -v tflint >/dev/null 2>&1; then
  (
    cd "${ROOT}"
    tflint --init
    tflint --recursive
  )
else
  printf '%s\n' "TFLint is not installed; install it to run the optional TFLint checks."
fi

if command -v checkov >/dev/null 2>&1; then
  checkov --directory "${ROOT}" --framework terraform
else
  printf '%s\n' "Checkov is not installed; install it to run the optional Checkov checks."
fi
