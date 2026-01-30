#!/bin/bash

# Test Network Connectivity
echo "========================================"
echo "Testing Network Connectivity"
echo "========================================"

# Test DNS resolution
echo -e "\n1. Testing DNS resolution..."
kubectl run test-dns --rm -i --restart=Never --image=busybox:latest -- nslookup backend.application.svc.cluster.local

# Test backend service connectivity
echo -e "\n2. Testing backend service from test pod..."
kubectl run test-backend-conn --rm -i --restart=Never --image=curlimages/curl --timeout=30s -- curl -s http://backend.application.svc.cluster.local:5000/check


# Test frontend to backend communication
echo -e "\n3. Testing frontend to backend connectivity..."
kubectl run test-frontend-to-backend --rm -i --restart=Never --image=curlimages/curl:latest -n application -- curl -s http://backend:5000/check


# Test Prometheus scraping backend
echo -e "\n4. Testing Prometheus access to backend metrics..."
kubectl run test-prometheus-scrape-backend --rm -i --restart=Never --image=curlimages/curl:latest -n monitoring -- curl -s http://backend.application.svc.cluster.local:5000/metrics | head -5

# Test cross-namespace communication
echo -e "\n5. Testing logging to monitoring connectivity..."
kubectl run test-cross-ns --rm -i --restart=Never --image=curlimages/curl -n logging --timeout=30s -- curl -s http://prometheus.monitoring.svc.cluster.local:9090/-/healthy

echo -e "\n========================================"
echo "Network tests completed"
echo "========================================"
