#!/bin/bash

# Test Monitoring Stack
echo "========================================"
echo "Testing Monitoring Stack"
echo "========================================"


# Test Prometheus
echo -e "\n1. Testing Prometheus targets..."
kubectl run curl-test-prometheus-targets --rm -i --restart=Never --image=curlimages/curl:latest -n monitoring -- curl -s http://prometheus:9090/api/v1/targets | grep -o '"health":"[^\"]*"' | head -5


echo -e "\n2. Checking Prometheus metrics..."
kubectl run curl-test-prometheus-metrics --rm -i --restart=Never --image=curlimages/curl:latest -n monitoring -- curl -s "http://prometheus:9090/api/v1/query?query=up" | grep -o '"result":\[.*\]' | head -1


# Test Grafana
echo -e "\n3. Testing Grafana health..."
kubectl run curl-test-grafana-health --rm -i --restart=Never --image=curlimages/curl:latest -n monitoring -- curl -s http://grafana:3000/api/health


# Test Alertmanager
echo -e "\n4. Testing Alertmanager status..."
kubectl run curl-test-alertmanager-status --rm -i --restart=Never --image=curlimages/curl:latest -n monitoring -- curl -s http://alertmanager:9093/api/v2/status


echo -e "\n5. Checking active alerts..."
kubectl run curl-test-prometheus-alerts --rm -i --restart=Never --image=curlimages/curl:latest -n monitoring -- curl -s http://prometheus:9090/api/v1/alerts | grep -o '"state":"[^\"]*"' | head -10

echo -e "\n========================================"
echo "Monitoring tests completed"
echo "========================================"
