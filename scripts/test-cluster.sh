#!/bin/bash

# Complete Cluster Verification
echo "========================================"
echo "Complete Cluster Verification"
echo "========================================"

# Check all namespaces
echo -e "\n1. Checking namespaces..."
kubectl get namespaces

# Check all pods
echo -e "\n2. Checking all pods status..."
kubectl get pods --all-namespaces

# Check services
echo -e "\n3. Checking all services..."
kubectl get svc --all-namespaces

# Check deployments
echo -e "\n4. Checking deployments..."
kubectl get deployments --all-namespaces

# Check persistent volumes
echo -e "\n5. Checking persistent volumes..."
kubectl get pv

# Check persistent volume claims
echo -e "\n6. Checking PVCs..."
kubectl get pvc --all-namespaces

# Check network policies
echo -e "\n7. Checking network policies..."
kubectl get networkpolicies --all-namespaces

# Resource usage
echo -e "\n8. Checking resource usage..."
kubectl top nodes 2>/dev/null || echo "Metrics server not ready"
kubectl top pods --all-namespaces 2>/dev/null | head -20 || echo "Metrics not available yet"

# Check ingress
echo -e "\n9. Checking ingress..."
kubectl get ingress --all-namespaces

# Count running vs total pods
echo -e "\n10. Pod statistics..."
total=$(kubectl get pods --all-namespaces --no-headers | wc -l)
running=$(kubectl get pods --all-namespaces --no-headers | grep Running | wc -l)
echo "Total pods: $total"
echo "Running pods: $running"

echo -e "\n========================================"
echo "Cluster verification completed"
echo "========================================"
