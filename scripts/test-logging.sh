#!/bin/bash

# Test Logging Stack
echo "========================================"
echo "Testing Logging Stack (EFK)"
echo "========================================"

# Test Elasticsearch cluster health
echo -e "\n1. Checking Elasticsearch cluster health..."
kubectl exec -n logging elasticsearch-0 -- curl -s http://localhost:9200/_cluster/health?pretty

# Check Elasticsearch nodes
echo -e "\n2. Listing Elasticsearch nodes..."
kubectl exec -n logging elasticsearch-0 -- curl -s http://localhost:9200/_cat/nodes?v

# Check indices
echo -e "\n3. Listing Elasticsearch indices..."
kubectl exec -n logging elasticsearch-0 -- curl -s http://localhost:9200/_cat/indices?v

# Test Kibana
echo -e "\n4. Testing Kibana health..."
kubectl exec -n logging $(kubectl get pod -n logging -l app=kibana -o jsonpath='{.items[0].metadata.name}') -- \
  curl -s http://localhost:5601/api/status | grep -o '"level":"[^"]*"'

# Check Fluent Bit pods
echo -e "\n5. Checking Fluent Bit DaemonSet..."
kubectl get pods -n logging -l app=fluent-bit

# Test log collection
echo -e "\n6. Checking recent logs in Elasticsearch..."
kubectl exec -n logging elasticsearch-0 -- \
  curl -s "http://localhost:9200/_search?size=5&pretty" | grep -A 2 '"_source"' | head -20

echo -e "\n========================================"
echo "Logging tests completed"
echo "========================================"
