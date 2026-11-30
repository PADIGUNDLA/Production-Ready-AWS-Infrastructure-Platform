#!/usr/bin/env bash
set -Eeuo pipefail

if [[ "$(uname -s)" != "Linux" ]]; then
  printf '%s\n' "This installer supports Debian/Ubuntu Linux. On Windows, use WSL or install Terraform, AWS CLI, Git, and Bash using their official installers."
  exit 1
fi

if ! command -v apt-get >/dev/null 2>&1; then
  printf '%s\n' "Unsupported Linux distribution: apt-get is required. Install Terraform, AWS CLI, Git, and Bash using your distribution's package manager."
  exit 1
fi

if ! command -v sudo >/dev/null 2>&1 && [[ "${EUID}" -ne 0 ]]; then
  printf '%s\n' "Run this script as root or install sudo first."
  exit 1
fi

if [[ "${EUID}" -eq 0 ]]; then
  SUDO=""
else
  SUDO="sudo"
fi

${SUDO} apt-get update
${SUDO} apt-get install -y ca-certificates curl gnupg lsb-release python3 unzip git bash

${SUDO} install -d -m 0755 /usr/share/keyrings
curl -fsSL https://apt.releases.hashicorp.com/gpg |
  ${SUDO} gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
${SUDO} chmod 0644 /usr/share/keyrings/hashicorp-archive-keyring.gpg
printf '%s\n' \
  "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(. /etc/os-release && printf '%s' "${VERSION_CODENAME}") main" |
  ${SUDO} tee /etc/apt/sources.list.d/hashicorp.list >/dev/null
${SUDO} apt-get update
${SUDO} apt-get install -y terraform

architecture="$(dpkg --print-architecture)"
case "${architecture}" in
  amd64) aws_architecture="x86_64" ;;
  arm64) aws_architecture="aarch64" ;;
  *)
    printf 'Unsupported AWS CLI architecture: %s\n' "${architecture}"
    exit 1
    ;;
esac

temporary_directory="$(mktemp -d)"
trap 'rm -rf "${temporary_directory}"' EXIT
curl -fsSL "https://awscli.amazonaws.com/awscli-exe-linux-${aws_architecture}.zip" \
  -o "${temporary_directory}/awscliv2.zip"
unzip -q "${temporary_directory}/awscliv2.zip" -d "${temporary_directory}"
${SUDO} "${temporary_directory}/aws/install" --update

terraform version
aws --version
git --version
bash --version
