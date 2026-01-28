#!/bin/bash

# Test Monitoring Stack
echo "========================================"
echo "Testing Monitoring Stack"
echo "========================================"

# Test Prometheus
echo -e "\n1. Testing Prometheus targets..."
kubectl exec -n monitoring $(kubectl get pod -n monitoring -l app=prometheus -o jsonpath='{.items[0].metadata.name}') -- \
  curl -s http://localhost:9090/api/v1/targets | grep -o '"health":"[^"]*"' | head -5

echo -e "\n2. Checking Prometheus metrics..."
kubectl exec -n monitoring $(kubectl get pod -n monitoring -l app=prometheus -o jsonpath='{.items[0].metadata.name}') -- \
  curl -s http://localhost:9090/api/v1/query?query=up | grep -o '"result":\[.*\]' | head -1

# Test Grafana
echo -e "\n3. Testing Grafana health..."
kubectl exec -n monitoring $(kubectl get pod -n monitoring -l app=grafana -o jsonpath='{.items[0].metadata.name}') -- \
  curl -s http://localhost:3000/api/health

# Test Alertmanager
echo -e "\n4. Testing Alertmanager status..."
kubectl exec -n monitoring $(kubectl get pod -n monitoring -l app=alertmanager -o jsonpath='{.items[0].metadata.name}') -- \
  curl -s http://localhost:9093/api/v2/status

echo -e "\n5. Checking active alerts..."
kubectl exec -n monitoring $(kubectl get pod -n monitoring -l app=prometheus -o jsonpath='{.items[0].metadata.name}') -- \
  curl -s http://localhost:9090/api/v1/alerts | grep -o '"state":"[^"]*"' | head -10

echo -e "\n========================================"
echo "Monitoring tests completed"
echo "========================================"
