#!/usr/bin/env bash
set -euo pipefail

# Simple rollback script for cluster-chronicles
# Usage: ./scripts/rollback.sh <version>
# Example: ./scripts/rollback.sh abc1234

VERSION="${1:-latest}"
REGISTRY="192.168.56.126:5000"
BACKEND_IMAGE="${REGISTRY}/diagnostic_backend:${VERSION}"
FRONTEND_IMAGE="${REGISTRY}/diagnostic_frontend:${VERSION}"

APP_SERVER="192.168.56.121"
WEB1_SERVER="192.168.56.122"
WEB2_SERVER="192.168.56.123"
SSH_KEY="${SSH_KEY:-$HOME/.vagrant.d/insecure_private_key}"
SSH_USER="${SSH_USER:-vagrant}"

echo "Rolling back to version: ${VERSION}"
echo "Using SSH key: ${SSH_KEY}"
echo "Using SSH user: ${SSH_USER}"

# Rollback backend
echo "Rolling back backend on ${APP_SERVER}..."
ssh -i "${SSH_KEY}" -o StrictHostKeyChecking=no ${SSH_USER}@${APP_SERVER} "
    sudo docker pull ${BACKEND_IMAGE}
    sudo docker stop diagnostic_backend || true
    sudo docker rm diagnostic_backend || true
    sudo docker run -d --name diagnostic_backend --restart always \
        -p 5000:5000 -e NODE_ENV=production ${BACKEND_IMAGE}
    sleep 3
    curl -f http://localhost:5000/metrics
"

# Rollback frontend on web1
echo "Rolling back frontend on ${WEB1_SERVER}..."
ssh -i "${SSH_KEY}" -o StrictHostKeyChecking=no ${SSH_USER}@${WEB1_SERVER} "
    sudo docker pull ${FRONTEND_IMAGE}
    sudo docker stop diagnostic_frontend || true
    sudo docker rm diagnostic_frontend || true
    sudo docker run -d --name diagnostic_frontend --restart always \
        -p 3000:3000 -e BACKEND_URL=http://${APP_SERVER}:5000/metrics-old ${FRONTEND_IMAGE}
    sleep 3
    curl -f http://localhost:3000/
"

# Rollback frontend on web2
echo "Rolling back frontend on ${WEB2_SERVER}..."
ssh -i "${SSH_KEY}" -o StrictHostKeyChecking=no ${SSH_USER}@${WEB2_SERVER} "
    sudo docker pull ${FRONTEND_IMAGE}
    sudo docker stop diagnostic_frontend || true
    sudo docker rm diagnostic_frontend || true
    sudo docker run -d --name diagnostic_frontend --restart always \
        -p 3000:3000 -e BACKEND_URL=http://${APP_SERVER}:5000/metrics-old ${FRONTEND_IMAGE}
    sleep 3
    curl -f http://localhost:3000/
"

echo "Rollback to version ${VERSION} completed successfully!"
