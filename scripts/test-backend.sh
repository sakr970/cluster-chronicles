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
kubectl exec -n application -it $(kubectl get pod -n application -l app=backend -o jsonpath='{.items[0].metadata.name}') -- curl -s http://localhost:5000/check

# Test metrics endpoint
echo -e "\n3. Testing /metrics endpoint..."
kubectl exec -n application -it $(kubectl get pod -n application -l app=backend -o jsonpath='{.items[0].metadata.name}') -- curl -s http://localhost:5000/metrics | head -20

# Test metrics-old endpoint
echo -e "\n4. Testing /metrics-old endpoint..."
kubectl exec -n application -it $(kubectl get pod -n application -l app=backend -o jsonpath='{.items[0].metadata.name}') -- curl -s http://localhost:5000/metrics-old

echo -e "\n========================================"
echo "Backend tests completed"
echo "========================================"
