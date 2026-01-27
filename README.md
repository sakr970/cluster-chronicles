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

| Variable | Default | Description |
|----------|---------|-------------|
| `JENKINS_ADMIN_ID` | admin | Jenkins admin username |
| `JENKINS_ADMIN_PASSWORD` | admin123 | Jenkins admin password |
| `GRAFANA_ADMIN_USER` | admin | Grafana admin username |
| `GRAFANA_ADMIN_PASSWORD` | admin123 | Grafana admin password |
| `SMTP_EMAIL` | your-email@gmail.com | Email for Alertmanager notifications (optional) |
| `SMTP_PASSWORD` | your-app-password | SMTP password for email notifications (optional) |

**Note:** The setup script automatically creates the `.env` file from `.env.example` if it doesn't exist. You can customize credentials before or after deployment using `./scripts/create-secrets.sh`.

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
- **Jenkins:** `minikube service jenkins -n ci-cd` (credentials from `.env` file, default: admin/admin123)
- **Docker Registry:** `<minikube-ip>:<registry-nodeport>`

### Monitoring
- **Prometheus:** `minikube service prometheus -n monitoring`
- **Grafana:** `minikube service grafana -n monitoring` (credentials from `.env` file, default: admin/admin123)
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

# Execute command in pod
kubectl exec -it <pod-name> -n <namespace> -- /bin/sh
```

### Service Access
```bash
# List all services
kubectl get svc --all-namespaces

# Port forward to service
kubectl port-forward svc/<service-name> <local-port>:<service-port> -n <namespace>

# Access service via minikube
minikube service <service-name> -n <namespace>

# Get service URL
minikube service <service-name> -n <namespace> --url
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

### Testing
```bash
# Test internal connectivity
kubectl run test-curl --rm -i --restart=Never --image=curlimages/curl -- \
  curl -s http://backend.application.svc.cluster.local:5000/metrics

# Test Prometheus
kubectl run test-prometheus --rm -i --restart=Never --image=curlimages/curl -- \
  curl -s http://prometheus.monitoring.svc.cluster.local:9090/api/v1/status/config

# Test Elasticsearch
kubectl run test-es --rm -i --restart=Never --image=curlimages/curl -- \
  curl -s http://elasticsearch.logging.svc.cluster.local:9200/_cluster/health
```

## Testing & Verification

Complete testing documentation available:
- **[LIVE_TEST_REPORT.md](LIVE_TEST_REPORT.md)** - Comprehensive test results (76/76 tests passed)
- **[K8S_CONCEPTS_APPLIED.md](K8S_CONCEPTS_APPLIED.md)** - Kubernetes concepts and implementation details
- **[K8S_SETUP_TUTORIAL.md](K8S_SETUP_TUTORIAL.md)** - Step-by-step setup guide with explanations

## Troubleshooting

### Pods not starting
```bash
# Check pod status
kubectl get pods -n <namespace>

# View pod details
kubectl describe pod <pod-name> -n <namespace>

# Check logs
kubectl logs <pod-name> -n <namespace>

# Check events
kubectl get events -n <namespace> --sort-by='.lastTimestamp'
```

### Storage issues
```bash
# Check PVC status
kubectl get pvc --all-namespaces

# Check PV status
kubectl get pv

# Describe PVC
kubectl describe pvc <pvc-name> -n <namespace>
```

### Network connectivity issues
```bash
# Test DNS resolution
kubectl run test-dns --rm -i --restart=Never --image=busybox -- \
  nslookup kubernetes.default

# Check service endpoints
kubectl get endpoints -n <namespace>

# Verify network policies
kubectl get networkpolicies --all-namespaces
```

### Elasticsearch cluster issues
```bash
# Check cluster health
kubectl exec -it elasticsearch-0 -n logging -- \
  curl -s http://localhost:9200/_cluster/health | jq

# Check nodes
kubectl exec -it elasticsearch-0 -n logging -- \
  curl -s http://localhost:9200/_cat/nodes?v

# Check indices
kubectl exec -it elasticsearch-0 -n logging -- \
  curl -s http://localhost:9200/_cat/indices?v
```

## Project Structure

```
cluster-chronicles/
├── k8s/                          # Kubernetes manifests
│   ├── namespaces/               # Namespace definitions
│   ├── application/              # Backend & Frontend
│   ├── ci-cd/                    # Jenkins & Docker Registry
│   ├── monitoring/               # Prometheus, Grafana, Alertmanager
│   └── logging/                  # Elasticsearch, Fluent Bit, Kibana
├── docker/                       # Application Dockerfiles
│   ├── backend/                  # Backend service
│   └── frontend/                 # Frontend service
├── scripts/                      # Utility scripts
│   ├── create-secrets.sh         # Create Kubernetes secrets
│   └── health-check.sh           # Health check script
├── setup-cluster.sh              # Automated setup script
├── Jenkinsfile                   # CI/CD pipeline definition
├── README.md                     # This file
├── K8S_CONCEPTS_APPLIED.md       # Kubernetes concepts guide
├── K8S_SETUP_TUTORIAL.md         # Detailed setup tutorial
├── LIVE_TEST_REPORT.md           # Test results and verification
└── MIGRATION_MAP.md              # VM to Kubernetes migration guide
```

## Production Deployment Checklist

- ✅ Health probes on all application pods
- ✅ Resource limits and requests defined
- ✅ Persistent storage for stateful components
- ✅ RBAC properly configured
- ✅ Network policies enforcing security
- ✅ Monitoring with alerts configured
- ✅ Centralized logging with Elasticsearch
- ✅ CI/CD pipeline with Jenkins
- ✅ High availability for critical components
- ✅ Documentation and runbooks

## Next Steps

1. **Configure Alertmanager SMTP** for email notifications
2. **Set up ingress DNS** - Add Minikube IP to `/etc/hosts` for `app.local`
3. **Configure Jenkins pipeline** - Set up automated builds and deployments
4. **Create Grafana dashboards** - Customize dashboards for your metrics
5. **Set up Elasticsearch ILM** - Configure index lifecycle management for log retention
6. **Enable TLS/SSL** - Add certificates for secure communication
7. **Scale as needed** - Adjust replica counts based on load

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

## License

This project is for educational purposes.

## Support

For issues and questions:
1. Check [K8S_SETUP_TUTORIAL.md](K8S_SETUP_TUTORIAL.md) for detailed setup instructions
2. Review [LIVE_TEST_REPORT.md](LIVE_TEST_REPORT.md) for verification procedures
3. Check troubleshooting section above

---

**Status:** ✅ Production Ready | **Last Updated:** January 2026
