#!/bin/bash
# Script to create Kubernetes secrets from .env file
# Usage: ./create-secrets.sh

set -e

# Load .env file
if [ ! -f .env ]; then
    echo "Error: .env file not found. Copy .env.example to .env and update the values."
    exit 1
fi

source .env

echo "Creating Kubernetes secrets from .env file..."

# Create Jenkins secret
kubectl create secret generic jenkins-env \
    --from-literal=JENKINS_ADMIN_ID="${JENKINS_ADMIN_ID}" \
    --from-literal=JENKINS_ADMIN_PASSWORD="${JENKINS_ADMIN_PASSWORD}" \
    --from-literal=GITEA_REPO_EMAIL="${GITEA_REPO_EMAIL}" \
    --from-literal=GITEA_TOKEN="${GITEA_TOKEN}" \
    --from-literal=SMTP_EMAIL="${SMTP_EMAIL}" \
    --from-literal=SMTP_PASSWORD="${SMTP_PASSWORD}" \
    -n ci-cd \
    --dry-run=client -o yaml | kubectl apply -f -

echo "✓ Jenkins secrets created/updated in ci-cd namespace"

# Create Grafana secret
kubectl create secret generic grafana-admin \
    --from-literal=admin-user="${GRAFANA_ADMIN_USER}" \
    --from-literal=admin-password="${GRAFANA_ADMIN_PASSWORD}" \
    -n monitoring \
    --dry-run=client -o yaml | kubectl apply -f -

echo "✓ Grafana secrets created/updated in monitoring namespace"

echo ""
echo "All secrets created successfully!"
echo "You can now deploy your applications."
