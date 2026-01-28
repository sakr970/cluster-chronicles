#!/bin/bash

# Create comprehensive Grafana dashboards for Kubernetes monitoring
# Usage: ./create-grafana-dashboards.sh

GRAFANA_URL="http://localhost:3000"
GRAFANA_USER="admin"
GRAFANA_PASS="123"

echo "Creating Grafana dashboards..."

# Dashboard 1: Cluster Performance Dashboard
echo "Creating Cluster Performance Dashboard..."
curl -X POST -H "Content-Type: application/json" -u ${GRAFANA_USER}:${GRAFANA_PASS} \
  ${GRAFANA_URL}/api/dashboards/db -d '{
  "dashboard": {
    "id": null,
    "uid": "cluster-performance",
    "title": "Cluster Performance Dashboard",
    "tags": ["kubernetes", "cluster"],
    "timezone": "browser",
    "schemaVersion": 16,
    "version": 0,
    "refresh": "30s",
    "panels": [
      {
        "id": 1,
        "gridPos": {"h": 8, "w": 12, "x": 0, "y": 0},
        "type": "timeseries",
        "title": "Node CPU Usage",
        "targets": [{
          "expr": "100 - (avg by (instance) (irate(node_cpu_seconds_total{mode=\"idle\"}[5m])) * 100)",
          "legendFormat": "{{instance}}"
        }],
        "fieldConfig": {
          "defaults": {
            "unit": "percent",
            "min": 0,
            "max": 100
          }
        }
      },
      {
        "id": 2,
        "gridPos": {"h": 8, "w": 12, "x": 12, "y": 0},
        "type": "timeseries",
        "title": "Node Memory Usage",
        "targets": [{
          "expr": "100 * (1 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes))",
          "legendFormat": "{{instance}}"
        }],
        "fieldConfig": {
          "defaults": {
            "unit": "percent",
            "min": 0,
            "max": 100
          }
        }
      },
      {
        "id": 3,
        "gridPos": {"h": 8, "w": 12, "x": 0, "y": 8},
        "type": "timeseries",
        "title": "Node Disk Usage",
        "targets": [{
          "expr": "100 - ((node_filesystem_avail_bytes{mountpoint=\"/\"} / node_filesystem_size_bytes{mountpoint=\"/\"}) * 100)",
          "legendFormat": "{{instance}}"
        }],
        "fieldConfig": {
          "defaults": {
            "unit": "percent",
            "min": 0,
            "max": 100
          }
        }
      },
      {
        "id": 4,
        "gridPos": {"h": 8, "w": 12, "x": 12, "y": 8},
        "type": "stat",
        "title": "Total Pods",
        "targets": [{
          "expr": "count(kube_pod_info)"
        }],
        "fieldConfig": {
          "defaults": {
            "unit": "short"
          }
        }
      },
      {
        "id": 5,
        "gridPos": {"h": 8, "w": 8, "x": 0, "y": 16},
        "type": "stat",
        "title": "Running Pods",
        "targets": [{
          "expr": "sum(kube_pod_status_phase{phase=\"Running\"})"
        }],
        "fieldConfig": {
          "defaults": {
            "unit": "short",
            "color": {"mode": "fixed", "fixedColor": "green"}
          }
        }
      },
      {
        "id": 6,
        "gridPos": {"h": 8, "w": 8, "x": 8, "y": 16},
        "type": "stat",
        "title": "Pending Pods",
        "targets": [{
          "expr": "sum(kube_pod_status_phase{phase=\"Pending\"})"
        }],
        "fieldConfig": {
          "defaults": {
            "unit": "short",
            "color": {"mode": "fixed", "fixedColor": "yellow"}
          }
        }
      },
      {
        "id": 7,
        "gridPos": {"h": 8, "w": 8, "x": 16, "y": 16},
        "type": "stat",
        "title": "Failed Pods",
        "targets": [{
          "expr": "sum(kube_pod_status_phase{phase=\"Failed\"})"
        }],
        "fieldConfig": {
          "defaults": {
            "unit": "short",
            "color": {"mode": "fixed", "fixedColor": "red"}
          }
        }
      },
      {
        "id": 8,
        "gridPos": {"h": 8, "w": 24, "x": 0, "y": 24},
        "type": "timeseries",
        "title": "Network Traffic (Receive)",
        "targets": [{
          "expr": "rate(node_network_receive_bytes_total[5m])",
          "legendFormat": "{{device}}"
        }],
        "fieldConfig": {
          "defaults": {
            "unit": "Bps"
          }
        }
      }
    ]
  },
  "overwrite": true
}'

# Dashboard 2: Pod and Container Dashboard
echo "Creating Pod and Container Dashboard..."
curl -X POST -H "Content-Type: application/json" -u ${GRAFANA_USER}:${GRAFANA_PASS} \
  ${GRAFANA_URL}/api/dashboards/db -d '{
  "dashboard": {
    "id": null,
    "uid": "pod-container-metrics",
    "title": "Pod and Container Dashboard",
    "tags": ["kubernetes", "pods", "containers"],
    "timezone": "browser",
    "schemaVersion": 16,
    "version": 0,
    "refresh": "30s",
    "panels": [
      {
        "id": 1,
        "gridPos": {"h": 8, "w": 12, "x": 0, "y": 0},
        "type": "timeseries",
        "title": "Container CPU Usage by Pod",
        "targets": [{
          "expr": "sum(rate(container_cpu_usage_seconds_total{container!=\"\"}[5m])) by (namespace, pod)",
          "legendFormat": "{{namespace}}/{{pod}}"
        }],
        "fieldConfig": {
          "defaults": {
            "unit": "short"
          }
        }
      },
      {
        "id": 2,
        "gridPos": {"h": 8, "w": 12, "x": 12, "y": 0},
        "type": "timeseries",
        "title": "Container Memory Usage by Pod",
        "targets": [{
          "expr": "sum(container_memory_working_set_bytes{container!=\"\"}) by (namespace, pod)",
          "legendFormat": "{{namespace}}/{{pod}}"
        }],
        "fieldConfig": {
          "defaults": {
            "unit": "bytes"
          }
        }
      },
      {
        "id": 3,
        "gridPos": {"h": 8, "w": 12, "x": 0, "y": 8},
        "type": "timeseries",
        "title": "Pod Restart Count",
        "targets": [{
          "expr": "sum(kube_pod_container_status_restarts_total) by (namespace, pod)",
          "legendFormat": "{{namespace}}/{{pod}}"
        }],
        "fieldConfig": {
          "defaults": {
            "unit": "short"
          }
        }
      },
      {
        "id": 4,
        "gridPos": {"h": 8, "w": 12, "x": 12, "y": 8},
        "type": "timeseries",
        "title": "Container Restart Rate",
        "targets": [{
          "expr": "rate(kube_pod_container_status_restarts_total[5m])",
          "legendFormat": "{{namespace}}/{{pod}}/{{container}}"
        }],
        "fieldConfig": {
          "defaults": {
            "unit": "short"
          }
        }
      },
      {
        "id": 5,
        "gridPos": {"h": 8, "w": 12, "x": 0, "y": 16},
        "type": "timeseries",
        "title": "Network Traffic by Pod (Receive)",
        "targets": [{
          "expr": "sum(rate(container_network_receive_bytes_total[5m])) by (namespace, pod)",
          "legendFormat": "{{namespace}}/{{pod}}"
        }],
        "fieldConfig": {
          "defaults": {
            "unit": "Bps"
          }
        }
      },
      {
        "id": 6,
        "gridPos": {"h": 8, "w": 12, "x": 12, "y": 16},
        "type": "timeseries",
        "title": "Network Traffic by Pod (Transmit)",
        "targets": [{
          "expr": "sum(rate(container_network_transmit_bytes_total[5m])) by (namespace, pod)",
          "legendFormat": "{{namespace}}/{{pod}}"
        }],
        "fieldConfig": {
          "defaults": {
            "unit": "Bps"
          }
        }
      },
      {
        "id": 7,
        "gridPos": {"h": 8, "w": 24, "x": 0, "y": 24},
        "type": "table",
        "title": "Pod Status Overview",
        "targets": [{
          "expr": "kube_pod_status_phase",
          "format": "table",
          "instant": true
        }],
        "transformations": [{
          "id": "organize",
          "options": {
            "excludeByName": {"Time": true, "__name__": true},
            "indexByName": {},
            "renameByName": {}
          }
        }]
      }
    ]
  },
  "overwrite": true
}'

# Dashboard 3: Application Performance Dashboard
echo "Creating Application Performance Dashboard..."
curl -X POST -H "Content-Type: application/json" -u ${GRAFANA_USER}:${GRAFANA_PASS} \
  ${GRAFANA_URL}/api/dashboards/db -d '{
  "dashboard": {
    "id": null,
    "uid": "application-performance",
    "title": "Application Performance Dashboard",
    "tags": ["application", "performance"],
    "timezone": "browser",
    "schemaVersion": 16,
    "version": 0,
    "refresh": "30s",
    "panels": [
      {
        "id": 1,
        "gridPos": {"h": 8, "w": 12, "x": 0, "y": 0},
        "type": "timeseries",
        "title": "Backend Memory Usage (Heap)",
        "targets": [{
          "expr": "backend_nodejs_heap_size_used_bytes",
          "legendFormat": "Heap Used"
        }],
        "fieldConfig": {
          "defaults": {
            "unit": "bytes"
          }
        }
      },
      {
        "id": 2,
        "gridPos": {"h": 8, "w": 12, "x": 12, "y": 0},
        "type": "timeseries",
        "title": "Backend Event Loop Lag",
        "targets": [{
          "expr": "backend_nodejs_eventloop_lag_mean_seconds",
          "legendFormat": "Event Loop Lag"
        }],
        "fieldConfig": {
          "defaults": {
            "unit": "s"
          }
        }
      },
      {
        "id": 3,
        "gridPos": {"h": 8, "w": 12, "x": 0, "y": 8},
        "type": "timeseries",
        "title": "Backend Active Handles",
        "targets": [{
          "expr": "backend_nodejs_active_handles_total",
          "legendFormat": "Active Handles"
        }],
        "fieldConfig": {
          "defaults": {
            "unit": "short"
          }
        }
      },
      {
        "id": 4,
        "gridPos": {"h": 8, "w": 12, "x": 12, "y": 8},
        "type": "timeseries",
        "title": "Backend Garbage Collection Duration",
        "targets": [{
          "expr": "rate(backend_nodejs_gc_duration_seconds_sum[5m])",
          "legendFormat": "GC Duration"
        }],
        "fieldConfig": {
          "defaults": {
            "unit": "s"
          }
        }
      },
      {
        "id": 5,
        "gridPos": {"h": 8, "w": 8, "x": 0, "y": 16},
        "type": "stat",
        "title": "Backend Pods Running",
        "targets": [{
          "expr": "count(kube_pod_info{namespace=\"application\", pod=~\"backend.*\"})"
        }],
        "fieldConfig": {
          "defaults": {
            "unit": "short",
            "color": {"mode": "fixed", "fixedColor": "green"}
          }
        }
      },
      {
        "id": 6,
        "gridPos": {"h": 8, "w": 8, "x": 8, "y": 16},
        "type": "stat",
        "title": "Frontend Pods Running",
        "targets": [{
          "expr": "count(kube_pod_info{namespace=\"application\", pod=~\"frontend.*\"})"
        }],
        "fieldConfig": {
          "defaults": {
            "unit": "short",
            "color": {"mode": "fixed", "fixedColor": "blue"}
          }
        }
      },
      {
        "id": 7,
        "gridPos": {"h": 8, "w": 8, "x": 16, "y": 16},
        "type": "stat",
        "title": "Application Restarts (24h)",
        "targets": [{
          "expr": "sum(increase(kube_pod_container_status_restarts_total{namespace=\"application\"}[24h]))"
        }],
        "fieldConfig": {
          "defaults": {
            "unit": "short",
            "color": {"mode": "thresholds"},
            "thresholds": {
              "mode": "absolute",
              "steps": [
                {"value": 0, "color": "green"},
                {"value": 1, "color": "yellow"},
                {"value": 5, "color": "red"}
              ]
            }
          }
        }
      },
      {
        "id": 8,
        "gridPos": {"h": 8, "w": 24, "x": 0, "y": 24},
        "type": "timeseries",
        "title": "Application CPU Usage",
        "targets": [{
          "expr": "sum(rate(container_cpu_usage_seconds_total{namespace=\"application\", container!=\"\"}[5m])) by (pod)",
          "legendFormat": "{{pod}}"
        }],
        "fieldConfig": {
          "defaults": {
            "unit": "short"
          }
        }
      }
    ]
  },
  "overwrite": true
}'

echo ""
echo "✅ All dashboards created successfully!"
echo ""
echo "Access Grafana at: http://localhost:3000"
echo "Username: admin"
echo "Password: 123"
echo ""
echo "Dashboards created:"
echo "1. Cluster Performance Dashboard"
echo "2. Pod and Container Dashboard"
echo "3. Application Performance Dashboard"
