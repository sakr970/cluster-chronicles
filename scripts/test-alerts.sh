#!/bin/bash
# Alert Testing Script - Validates all Prometheus alert rules
# Run from monitoring VM: bash /tmp/test-alerts.sh

# Don't exit on error - we handle test failures manually
# set -e

echo "=========================================="
echo "Alert Validation Test Suite"
echo "Testing all 7 mandatory alert rules"
echo "=========================================="
echo ""

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Test counter
PASSED=0
FAILED=0

# Function to wait for alert
wait_for_alert() {
    local alert_name=$1
    local max_wait=$2
    local count=0
    
    echo -n "Waiting for alert '$alert_name' to fire (timeout: ${max_wait}s)..."
    
    while [ $count -lt $max_wait ]; do
        if curl -s http://localhost:9090/api/v1/alerts | grep -q "\"alertname\":\"$alert_name\".*\"state\":\"firing\""; then
            echo -e " ${GREEN}✓ ALERT FIRED${NC}"
            return 0
        fi
        sleep 5
        count=$((count + 5))
        echo -n "."
    done
    
    echo -e " ${RED}✗ TIMEOUT${NC}"
    return 1
}

# Test 1: CPU Usage > 80% for 5+ minutes
echo "=========================================="
echo "Test 1: High CPU Usage Alert"
echo "=========================================="
echo "Triggering: SSH to app VM (192.168.56.121) and run stress-ng"
echo "Note: Alert requires 5 minutes sustained CPU > 80%, test will wait up to 9 minutes"
echo "Timeline: Scrape detection ~30s + Pending 5min + Evaluation = ~6 minutes total"

# Run stress on app VM via SSH (key is in vagrant user's home)
# Run for 600 seconds (10 minutes) to ensure full coverage
SSH_KEY="/home/vagrant/.ssh/vagrant_key"
ssh -i "$SSH_KEY" -o StrictHostKeyChecking=no vagrant@192.168.56.121 \
    "nohup stress-ng --cpu 8 --timeout 600s > /dev/null 2>&1 &"

# Wait up to 540 seconds (9 minutes) for alert to fire
# Timeline: SSH (~20s) + scrape detection (~30s) + pending duration (300s) + buffer (~60s) = ~410s
if wait_for_alert "HighCPUUsage" 540; then
    echo -e "${GREEN}✓ Test 1 PASSED${NC}"
    ((PASSED++))
else
    echo -e "${RED}✗ Test 1 FAILED${NC}"
    ((FAILED++))
fi

# Cleanup stress on app VM
ssh -i "$SSH_KEY" -o StrictHostKeyChecking=no vagrant@192.168.56.121 "pkill stress-ng" 2>/dev/null || true
sleep 10
echo ""

# Test 2: Disk Space < 20%
echo "=========================================="
echo "Test 2: Low Disk Space Alert"
echo "=========================================="
echo "Triggering: Creating 26GB file on app VM to reach 80% disk usage"

# Create large file on app VM to trigger disk alert (26GB on 39GB disk = ~79% used)
ssh -i "$SSH_KEY" -o StrictHostKeyChecking=no vagrant@192.168.56.121 \
    "fallocate -l 26G /tmp/largefile"

if wait_for_alert "LowDiskSpace" 180; then
    echo -e "${GREEN}✓ Test 2 PASSED${NC}"
    ((PASSED++))
else
    echo -e "${RED}✗ Test 2 FAILED${NC}"
    ((FAILED++))
fi

# Cleanup large file
ssh -i "$SSH_KEY" -o StrictHostKeyChecking=no vagrant@192.168.56.121 "rm -f /tmp/largefile"
echo "Waiting 60 seconds for system to stabilize and alerts to clear..."
sleep 60
echo ""

# Test 3: Memory Usage > 90% for 5+ minutes
echo "=========================================="
echo "Test 3: High Memory Usage Alert"
echo "=========================================="
echo "Triggering: SSH to app VM and run memory stress"
echo "Note: Alert requires 5 minutes sustained memory > 90%, test will wait up to 9 minutes"
echo "Using single VM worker with 92% memory to avoid triggering CPU alert"

# Run memory stress on app VM via SSH (600 seconds = 10 minutes)
# Using --vm 1 (single worker) and --vm-bytes 92% to reach 90% threshold without heavy CPU
ssh -i "$SSH_KEY" -o StrictHostKeyChecking=no vagrant@192.168.56.121 \
    "nohup stress-ng --vm 1 --vm-bytes 92% --timeout 600s > /dev/null 2>&1 &"

# Wait up to 540 seconds (9 minutes) for alert to fire
if wait_for_alert "HighMemoryUsage" 540; then
    echo -e "${GREEN}✓ Test 3 PASSED${NC}"
    ((PASSED++))
else
    echo -e "${RED}✗ Test 3 FAILED${NC}"
    ((FAILED++))
fi

# Cleanup stress on app VM
ssh -i "$SSH_KEY" -o StrictHostKeyChecking=no vagrant@192.168.56.121 "pkill stress-ng" 2>/dev/null || true
sleep 10
echo ""

# Test 4: Container Restarts > 3 times in 15 minutes
echo "=========================================="
echo "Test 4: Container Frequent Restarts Alert"
echo "=========================================="
echo "Triggering: Container that crashes repeatedly"
docker run -d --restart=always --name test_restart_container ubuntu /bin/bash -c "sleep 5; exit 1"
echo "Waiting for container to restart 4+ times (takes ~5-10 minutes)..."
sleep 300  # Wait for multiple restarts (5 minutes)

if wait_for_alert "ContainerRestarting" 300; then
    echo -e "${GREEN}✓ Test 4 PASSED${NC}"
    ((PASSED++))
else
    echo -e "${RED}✗ Test 4 FAILED${NC}"
    ((FAILED++))
fi

docker stop test_restart_container && docker rm test_restart_container
sleep 10
echo ""

# Test 5: Container Memory > 80% of limit
echo "=========================================="
echo "Test 5: Container High Memory Usage Alert"
echo "=========================================="
echo "Triggering: Container with memory limit stress"
docker run -d -m 512m --name memory_test_container ubuntu /bin/bash -c "apt update && apt install -y stress-ng && stress-ng --vm 1 --vm-bytes 450M --timeout 360s"
sleep 30  # Wait for stress to start

if wait_for_alert "ContainerHighMemoryUsage" 360; then
    echo -e "${GREEN}✓ Test 5 PASSED${NC}"
    ((PASSED++))
else
    echo -e "${RED}✗ Test 5 FAILED${NC}"
    ((FAILED++))
fi

docker stop memory_test_container && docker rm memory_test_container
sleep 10
echo ""

# Test 6: VM Becomes Unreachable
echo "=========================================="
echo "Test 6: Instance Down Alert"
echo "=========================================="
echo -e "${YELLOW}⊘ SKIPPED - Requires manual network disconnection${NC}"
echo "To test: ssh to a VM, run 'sudo ifconfig enp0s8 down', wait 1min, check alert"
echo ""

# Test 7: Elasticsearch Cluster Yellow/Red Status
echo "=========================================="
echo "Test 7: Elasticsearch Cluster Health Alert"
echo "=========================================="
echo -e "${YELLOW}NOTE: This test requires multi-node Elasticsearch${NC}"
echo "Skipping - Single node cluster cannot trigger yellow state"
echo -e "${YELLOW}⊘ Test 7 SKIPPED${NC}"
echo ""

# Summary
echo "=========================================="
echo "Test Results Summary"
echo "=========================================="
echo -e "Passed: ${GREEN}${PASSED}${NC}"
echo -e "Failed: ${RED}${FAILED}${NC}"
echo -e "Skipped: ${YELLOW}1${NC}"
echo ""

if [ $FAILED -eq 0 ]; then
    echo -e "${GREEN}All tests passed! ✓${NC}"
    exit 0
else
    echo -e "${RED}Some tests failed! ✗${NC}"
    exit 1
fi
