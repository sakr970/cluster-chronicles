# Cluster Chronicles - Kubernetes Monitoring & Logging Infrastructure

Complete production-ready Kubernetes cluster with **Application**, **CI/CD**, **Monitoring**, and **Logging** stacks. Automated deployment from zero to 100 with a single script.

## Architecture

### Kubernetes Cluster (Minikube)
- **Driver:** Docker
- **Resources:** 6 CPUs, 6GB RAM, 40GB disk
- **Namespaces:** application, ci-cd, monitoring, logging
- **Pods:** 15 total across all namespaces

### Components Overview

| Namespace | Components | Replicas |
|-----------|-----------|----------|
| **application** | Backend, Frontend (2 replicas) | 3 pods |
| **ci-cd** | Jenkins, Docker Registry | 2 pods |
| **monitoring** | Prometheus, Grafana, Alertmanager, Node Exporter | 4 pods |
| **logging** | Elasticsearch (3-node), Fluent Bit, Kibana | 6 pods |

## Quick Start

### Prerequisites

```bash
# Required tools
docker      # Container runtime
kubectl     # Kubernetes CLI
minikube    # Local Kubernetes cluster
```

### Environment Configuration

Before running the setup, configure your environment variables:

```bash
# Copy the example configuration
cp .env.example .env

# Edit the .env file with your preferred credentials
nano .env
```

**Key Configuration Variables:**

| Variable | Default | Description | Used By |
|----------|---------|-------------|----------|
| `JENKINS_ADMIN_ID` | admin | Jenkins admin username | Jenkins |
| `JENKINS_ADMIN_PASSWORD` | 123 | Jenkins admin password | Jenkins |
| `GITEA_REPO_NAME` | cluster-chronicles | Gitea repository name | Jenkins (Git credentials) |
| `GITEA_REPO_EMAIL` | your-email@gmail.com | Gitea repository username | Jenkins (Git credentials) |
| `GITEA_TOKEN` | xxxxxxxxxxx | Gitea access token | Jenkins (Git credentials) |
| `SMTP_EMAIL` | your-email@gmail.com | Email address for notifications | Jenkins, Alertmanager |
| `SMTP_PASSWORD` | your-app-password | SMTP password (Gmail: App Password) | Jenkins, Alertmanager |
| `GRAFANA_ADMIN_USER` | admin | Grafana admin username | Grafana |
| `GRAFANA_ADMIN_PASSWORD` | 123 | Grafana admin password | Grafana |

**Note:** The setup script will check if `.env` file exist.

### Automated Setup (Recommended)

Run the complete setup script that handles everything:

```bash
chmod +x setup-cluster.sh
./setup-cluster.sh
```

**What it does:**
1. Removes existing Minikube cluster (with confirmation)
2. Starts fresh cluster with optimal configuration
3. Creates Kubernetes secrets from `.env` file
4. Deploys all components in correct order
5. Verifies deployment and tests connectivity
6. Displays all access URLs

**Duration:** 10-15 minutes

### Manual Setup

If you prefer step-by-step deployment:

```bash
# 1. Start Minikube
minikube start --cpus=6 --memory=6144 --disk-size=40g

# 2. Enable addons
minikube addons enable ingress
minikube addons enable metrics-server

# 3. Deploy components
kubectl apply -f k8s/namespaces/
kubectl apply -f k8s/application/
kubectl apply -f k8s/ci-cd/
kubectl apply -f k8s/monitoring/
kubectl apply -f k8s/logging/

# 4. Verify deployment
kubectl get pods --all-namespaces
```

## Access Points

Get Minikube IP: `minikube ip`

### Application
- **Frontend:** `http://<minikube-ip>:<ingress-port>` or via ingress at `app.local`
- **Backend:** Port-forward with `kubectl port-forward svc/backend 5000:5000 -n application`

### CI/CD
- **Jenkins:** `minikube service jenkins -n ci-cd` (credentials from `.env` file, default: admin/123)
- **Docker Registry:** `<minikube-ip>:<registry-nodeport>`

### Monitoring
- **Prometheus:** `minikube service prometheus -n monitoring`
- **Grafana:** `minikube service grafana -n monitoring` (credentials from `.env` file, default: admin/123)
- **Alertmanager:** `minikube service alertmanager -n monitoring`

### Logging
- **Kibana:** `minikube service kibana -n logging`
- **Elasticsearch:** `kubectl port-forward svc/elasticsearch-http 9200:9200 -n logging`

## Application Stack

### Backend
- **Language:** Node.js
- **Port:** 5000
- **Endpoints:** 
  - `/` - Health check
  - `/check` - Readiness probe
  - `/metrics` - Prometheus metrics
- **Features:** Health probes (liveness/readiness), resource limits, Prometheus instrumentation

### Frontend
- **Language:** Node.js
- **Port:** 3000
- **Replicas:** 2 (load balanced)
- **Features:** Health probes, environment-based backend connection

## Monitoring Stack

### Prometheus (Metrics Collection)

**Access:** `minikube service prometheus -n monitoring`

**Scrape Targets:** 4 active targets
- Backend application (custom metrics)
- Prometheus (self-monitoring)
- Alertmanager
- Node Exporter (DaemonSet)

**Key Metrics:**
- Application: Request rate, latency, errors
- Node: CPU, memory, disk, network
- Container: Resource usage, restarts
- Kubernetes: Pod status, deployments

**Storage:** 10Gi PersistentVolume
**Retention:** 15 days

### Grafana (Visualization)

**Access:** `minikube service grafana -n monitoring`
**Default Credentials:** configurable via `.env` file

**Pre-configured Datasources:**
- Prometheus (default)

**Dashboards:**
1. **Cluster Performance** - Node metrics, cluster health, resource usage
2. **Pod Metrics** - Container stats, pod health, deployment status

**Features:**
- Automatic datasource provisioning
- Dashboard auto-import
- Persistent storage (5Gi PVC)

### Alertmanager (Alert Management)

**Access:** `minikube service alertmanager -n monitoring`

**Alert Rules:** 13 active rules
- **Node Alerts:** HighCPU, LowDiskSpace, HighMemory, NodeDown
- **Pod Alerts:** PodRestarting, PodCrashLoop, PodHighCPU, PodHighMemory
- **Cluster Alerts:** KubernetesAPIDown
- **Logging Alerts:** ElasticsearchClusterUnhealthy, ElasticsearchClusterYellow, FluentBitDown, FluentBitHighErrorRate

**Configuration:**
- Group wait: 30s
- Repeat interval: 4h
- Email notifications (configure SMTP in alertmanager-config.yaml)

### Node Exporter

**Type:** DaemonSet (runs on all nodes)
**Metrics:** System-level metrics (CPU, memory, disk, network, filesystem)

## Logging Stack (EFK)

### Elasticsearch

**Access:** `kubectl port-forward svc/elasticsearch-http 9200:9200 -n logging`

**Configuration:**
- **Cluster:** 3-node StatefulSet
- **Storage:** 30Gi total (10Gi per node)
- **Heap Size:** 512MB per node
- **Indices:** Automatic daily indices (fluent-bit-YYYY.MM.DD)

**Cluster Health:** Check with:
```bash
kubectl exec -it elasticsearch-0 -n logging -- curl -s http://localhost:9200/_cluster/health
```

### Fluent Bit (Log Collection)

**Type:** DaemonSet (runs on all nodes)
**Collects:**
- Container logs from all pods
- Kubernetes metadata enrichment

**Forwarding:** Directly to Elasticsearch

**Filters:**
- Kubernetes metadata parser
- JSON parser for structured logs
- Log level extraction

### Kibana (Log Visualization)

**Access:** `minikube service kibana -n logging` or `kubectl port-forward svc/kibana 5601:5601 -n logging`

**Pre-configured Dashboards:** 3 dashboards
1. **Application Error Logs** - Error tracking, error rates, status codes
2. **Application Performance** - Request metrics, latency, throughput
3. **Pod Health & Resource Usage** - Pod logs, restarts, resource metrics

**Index Patterns:** fluent-bit-*

**Features:**
- Real-time log streaming
- Advanced filtering and search
- Time-based log analysis

## CI/CD Stack

### Jenkins

**Access:** `minikube service jenkins -n ci-cd`
**Default Credentials:** configurable via `.env` file

**Configuration:**
- **Storage:** 10Gi PersistentVolume
- **Plugins:** Kubernetes plugin for dynamic agents
- **RBAC:** ServiceAccount with pod management permissions

**Features:**
- Kubernetes-based agent pods
- Docker-in-Docker builds
- Integration with in-cluster Docker registry

### Docker Registry

**Access:** Internal cluster service
**Storage:** 10Gi PersistentVolume
**Purpose:** Store built images for Kubernetes deployments

## Security Features

### RBAC (Role-Based Access Control)

**ServiceAccounts:**
- **jenkins-sa:** Jenkins pod management and deployment permissions
- **prometheus:** Metrics collection from Kubernetes API

**Roles:**
- jenkins-agent-manager: Create/delete/list pods
- jenkins-deployer: Update deployments and services

### Network Policies

**Total:** 17 policies across all namespaces

**Strategy:**
- Default deny all traffic
- Explicit allow rules for required communication
- Namespace isolation

**Examples:**
- Application pods can reach backend and DNS
- Monitoring can scrape all targets
- Logging can collect logs from all pods

### Resource Limits

All pods have defined:
- CPU requests and limits
- Memory requests and limits
- Storage quotas via PVCs

## Storage

### Persistent Volumes

| Component | Size | Type | Purpose |
|-----------|------|------|---------|
| Jenkins | 10Gi | PVC | Build artifacts, config |
| Prometheus | 10Gi | PVC | Metrics storage |
| Grafana | 5Gi | PVC | Dashboards, settings |
| Docker Registry | 10Gi | PVC | Container images |
| Elasticsearch (3x) | 30Gi | StatefulSet | Log storage |

**Total Storage:** 65Gi

## Useful Commands

### Cluster Management
```bash
# Start cluster
minikube start

# Stop cluster
minikube stop

# Delete cluster
minikube delete

# Get cluster IP
minikube ip

# Access dashboard
minikube dashboard
```

### Pod Management
```bash
# View all pods
kubectl get pods --all-namespaces

# View pods in specific namespace
kubectl get pods -n application

# View pod logs
kubectl logs <pod-name> -n <namespace>

# Follow logs
kubectl logs -f <pod-name> -n <namespace>

# Describe pod
kubectl describe pod <pod-name> -n <namespace>
kubectl describe pod -n ci-cd -l app=jenkins | grep -A 20 "Events:"

# Execute command in pod
kubectl exec -it <pod-name> -n <namespace> -- /bin/sh

# Restart pod
kubectl rollout restart deployment/jenkins -n ci-cd
kubectl rollout restart deployment/kibana -n logging
```

### Service Access
```bash
# List all services
kubectl get svc --all-namespaces

# Backend API
kubectl port-forward -n application service/backend 5000:5000
# Then open: http://localhost:5000

# Frontend Application
kubectl port-forward -n application service/frontend 8080:80
# Then open: http://localhost:8080

# Jenkins
kubectl port-forward -n ci-cd service/jenkins 8081:8080
# Then open: http://localhost:8081
# Credentials: admin / 123

# Prometheus
kubectl port-forward -n monitoring service/prometheus 9090:9090
# Then open: http://localhost:9090

# Grafana
kubectl port-forward -n monitoring service/grafana 3000:3000
# Then open: http://localhost:3000
# Credentials: admin / 123

# Alertmanager
kubectl port-forward -n monitoring service/alertmanager 9093:9093
# Then open: http://localhost:9093

# Kibana
kubectl port-forward -n logging service/kibana 5601:5601
# Then open: http://localhost:5601

# Elasticsearch
kubectl port-forward -n logging service/elasticsearch-http 9200:9200
# Then open: http://localhost:9200
```

### Monitoring & Debugging
```bash
# Check cluster status
kubectl cluster-info

# View events
kubectl get events --all-namespaces --sort-by='.lastTimestamp'

# Check resource usage
kubectl top nodes
kubectl top pods --all-namespaces

# View persistent volumes
kubectl get pv
kubectl get pvc --all-namespaces

# Check network policies
kubectl get networkpolicies --all-namespaces
```

## Cleanup

```bash
# Stop cluster (preserves state)
minikube stop

# Delete cluster completely
minikube delete --purge

# Or use the setup script for fresh install
./setup-cluster.sh
```

## Additional Resources

- **Kubernetes Documentation:** https://kubernetes.io/docs/
- **Minikube Guide:** https://minikube.sigs.k8s.io/docs/
- **Prometheus Documentation:** https://prometheus.io/docs/
- **Elasticsearch Guide:** https://www.elastic.co/guide/en/elasticsearch/reference/current/index.html
- **Fluent Bit Documentation:** https://docs.fluentbit.io/
