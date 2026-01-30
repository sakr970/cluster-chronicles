#!/bin/bash

# Test Backend Application
echo "========================================"
echo "Testing Backend Application"
echo "========================================"

# Check if backend pod is running
echo -e "\n1. Checking backend pod status..."
kubectl get pods -n application -l app=backend


# Test health check endpoint
echo -e "\n2. Testing /check endpoint..."
kubectl run curl-test-backend-check --rm -i --restart=Never --image=curlimages/curl:latest -n application -- curl -s http://backend:5000/check


# Test metrics endpoint
echo -e "\n3. Testing /metrics endpoint..."
kubectl run curl-test-backend-metrics --rm -i --restart=Never --image=curlimages/curl:latest -n application -- curl -s http://backend:5000/metrics | head -20


# Test metrics-old endpoint
echo -e "\n4. Testing /metrics-old endpoint..."
kubectl run curl-test-backend-metrics-old --rm -i --restart=Never --image=curlimages/curl:latest -n application -- curl -s http://backend:5000/metrics-old

echo -e "\n========================================"
echo "Backend tests completed"
echo "========================================"
