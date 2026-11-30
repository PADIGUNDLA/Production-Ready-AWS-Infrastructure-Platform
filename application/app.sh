#!/bin/bash
set -Eeuo pipefail

dnf install -y nginx
systemctl enable --now nginx

TOKEN="$(curl --fail --silent --show-error --request PUT \
  --header "X-aws-ec2-metadata-token-ttl-seconds: 21600" \
  http://169.254.169.254/latest/api/token)"
INSTANCE_ID="$(curl --fail --silent --show-error \
  --header "X-aws-ec2-metadata-token: $${TOKEN}" \
  http://169.254.169.254/latest/meta-data/instance-id)"

cat > /tmp/index.html.template <<'HTML'
${index_html}
HTML
sed \
  -e 's|@PROJECT_NAME@|${project_name}|g' \
  -e 's|@ENVIRONMENT@|${environment}|g' \
  -e "s|@INSTANCE_ID@|$${INSTANCE_ID}|g" \
  /tmp/index.html.template > /usr/share/nginx/html/index.html
