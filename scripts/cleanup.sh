#!/usr/bin/env bash
set -Eeuo pipefail

printf '%s\n' \
  "This script intentionally does not run terraform destroy or remove AWS resources." \
  "Review RDS backups, snapshots, deletion protection, state retention, and estimated termination costs." \
  "To remove infrastructure, first obtain explicit approval, inspect a terraform plan -destroy, and apply it manually."
