# 🗺️ Migration Map: VM Infrastructure → Kubernetes

## Current State (VM-Based Infrastructure)

```
┌─────────────────────────────────────────────────────────────────────────────────────┐
│                          7 VMs on VirtualBox (Vagrant)                              │
├─────────────────────────────────────────────────────────────────────────────────────┤
│                                                                                     │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐  ┌────────────────────┐    │
│  │ app VM       │  │ web1 VM      │  │ web2 VM      │  │ loadbalancer VM    │    │
│  │ 192.168.56.121│ │ 192.168.56.122│ │ 192.168.56.123│ │ 192.168.56.124     │    │
│  ├──────────────┤  ├──────────────┤  ├──────────────┤  ├────────────────────┤    │
│  │ Backend      │  │ Frontend     │  │ Frontend     │  │ Nginx LB           │    │
│  │ Node Exp.    │  │ Node Exp.    │  │ Node Exp.    │  │ Node Exporter      │    │
│  │ cAdvisor     │  │ cAdvisor     │  │ cAdvisor     │  │ Filebeat           │    │
│  │ Filebeat     │  │ Filebeat     │  │ Filebeat     │  └────────────────────┘    │
│  └──────────────┘  └──────────────┘  └──────────────┘           │                 │
│         │                  │                  │                  │                 │
│         └──────────────────┴──────────────────┴──────────────────┘                 │
│                                     │                                              │
│  ┌─────────────────────────────────────────────────────────────────────────┐      │
│  │ ci VM (192.168.56.125)                                                  │      │
│  ├─────────────────────────────────────────────────────────────────────────┤      │
│  │ Jenkins      │ Gitea       │ Docker Registry  │ Node Exp. │ cAdvisor   │      │
│  └─────────────────────────────────────────────────────────────────────────┘      │
│         │                                                                          │
│         ↓ CI/CD Pipeline                                                          │
│  ┌─────────────────────────────────────────────────────────────────────────┐      │
│  │ monitoring VM (192.168.56.126) - 8GB RAM, 4 CPUs                        │      │
│  ├─────────────────────────────────────────────────────────────────────────┤      │
│  │ Prometheus   │ Alertmanager │ Grafana │ ELK Stack │ Node Exporter      │      │
│  │              │              │         │ (ES/LS/KB)│ Filebeat           │      │
│  └─────────────────────────────────────────────────────────────────────────┘      │
│                                                                                     │
└─────────────────────────────────────────────────────────────────────────────────────┘

Infrastructure Management:
- Vagrant: VM provisioning
- Ansible: Configuration management (17+ roles)
- Manual networking with static IPs
```

---

## Target State (Kubernetes-Based Infrastructure)

```
┌─────────────────────────────────────────────────────────────────────────────────────┐
│                       Minikube Cluster (Single Node)                                │
├─────────────────────────────────────────────────────────────────────────────────────┤
│                                                                                     │
│  ┌──────────────────────────────────────────────────────────────────────────────┐  │
│  │ Namespace: application                                                       │  │
│  ├──────────────────────────────────────────────────────────────────────────────┤  │
│  │                                                                              │  │
│  │  Deployment: backend (1 replica)          Deployment: frontend (2 replicas) │  │
│  │  ┌─────────────────┐                      ┌──────────┬──────────┐          │  │
│  │  │ Pod: backend    │                      │ Pod: fe-1│ Pod: fe-2│          │  │
│  │  ├─────────────────┤                      ├──────────┼──────────┤          │  │
│  │  │ Container       │                      │Container │Container │          │  │
│  │  │ Image: backend  │                      │Image: fe │Image: fe │          │  │
│  │  │ Resources:      │                      │Resources │Resources │          │  │
│  │  │ - Req: CPU/Mem  │                      │- Req     │- Req     │          │  │
│  │  │ - Lim: CPU/Mem  │                      │- Lim     │- Lim     │          │  │
│  │  └─────────────────┘                      └──────────┴──────────┘          │  │
│  │         │                                         │                         │  │
│  │         ↓                                         ↓                         │  │
│  │  Service: backend                         Service: frontend                 │  │
│  │  (ClusterIP)                              (ClusterIP + Load Balancer)       │  │
│  │                                                    ↓                         │  │
│  │                                           Ingress: frontend-ingress         │  │
│  │                                           (External Access)                 │  │
│  └──────────────────────────────────────────────────────────────────────────────┘  │
│                                                                                     │
│  ┌──────────────────────────────────────────────────────────────────────────────┐  │
│  │ Namespace: ci-cd                                                             │  │
│  ├──────────────────────────────────────────────────────────────────────────────┤  │
│  │                                                                              │  │
│  │  Deployment: jenkins                                                         │  │
│  │  ┌────────────────────────────────────────────┐                             │  │
│  │  │ Pod: jenkins                               │                             │  │
│  │  ├────────────────────────────────────────────┤                             │  │
│  │  │ Container: jenkins                         │                             │  │
│  │  │ ServiceAccount: jenkins-sa                 │                             │  │
│  │  │ Role/RoleBinding: deploy-permissions       │                             │  │
│  │  └────────────────────────────────────────────┘                             │  │
│  │         │                                                                    │  │
│  │         ↓                                                                    │  │
│  │  PersistentVolumeClaim: jenkins-pvc (10Gi)                                  │  │
│  │         ↓                                                                    │  │
│  │  PersistentVolume: jenkins-pv (hostPath/nfs)                                │  │
│  │                                                                              │  │
│  │  Service: jenkins (NodePort/LoadBalancer)                                   │  │
│  └──────────────────────────────────────────────────────────────────────────────┘  │
│                                                                                     │
│  ┌──────────────────────────────────────────────────────────────────────────────┐  │
│  │ Namespace: monitoring                                                        │  │
│  ├──────────────────────────────────────────────────────────────────────────────┤  │
│  │                                                                              │  │
│  │  Deployment: prometheus                Deployment: grafana                  │  │
│  │  ┌──────────────────┐                  ┌──────────────────┐                │  │
│  │  │ Pod: prometheus  │                  │ Pod: grafana     │                │  │
│  │  │ + ConfigMap      │                  │ + ConfigMap      │                │  │
│  │  │ + PVC (10Gi)     │                  │ + PVC (5Gi)      │                │  │
│  │  └──────────────────┘                  └──────────────────┘                │  │
│  │                                                                              │  │
│  │  Deployment: alertmanager              ServiceMonitor: app-metrics          │  │
│  │  ┌──────────────────┐                  (Auto-discover targets)             │  │
│  │  │ Pod: alertmgr    │                                                       │  │
│  │  │ + ConfigMap      │                  PrometheusRule: alerts               │  │
│  │  │ + Secret (email) │                  (8 alert rules)                      │  │
│  │  └──────────────────┘                                                       │  │
│  │                                                                              │  │
│  │  Services: prometheus, grafana, alertmanager (NodePort/LoadBalancer)       │  │
│  └──────────────────────────────────────────────────────────────────────────────┘  │
│                                                                                     │
│  ┌──────────────────────────────────────────────────────────────────────────────┐  │
│  │ Namespace: logging                                                           │  │
│  ├──────────────────────────────────────────────────────────────────────────────┤  │
│  │                                                                              │  │
│  │  StatefulSet: elasticsearch (3 replicas)                                    │  │
│  │  ┌────────────┬────────────┬────────────┐                                  │  │
│  │  │ Pod: es-0  │ Pod: es-1  │ Pod: es-2  │                                  │  │
│  │  │ + PVC(10Gi)│ + PVC(10Gi)│ + PVC(10Gi)│                                  │  │
│  │  └────────────┴────────────┴────────────┘                                  │  │
│  │                                                                              │  │
│  │  Deployment: kibana                     DaemonSet: fluent-bit               │  │
│  │  ┌──────────────────┐                  ┌──────────────────────┐            │  │
│  │  │ Pod: kibana      │                  │ Runs on every node   │            │  │
│  │  │ + ConfigMap      │                  │ Collects logs from:  │            │  │
│  │  └──────────────────┘                  │ - Containers         │            │  │
│  │                                         │ - System             │            │  │
│  │  Services: elasticsearch (ClusterIP)   │ - Applications       │            │  │
│  │            kibana (NodePort)            └──────────────────────┘            │  │
│  └──────────────────────────────────────────────────────────────────────────────┘  │
│                                                                                     │
└─────────────────────────────────────────────────────────────────────────────────────┘

Infrastructure Management:
- Minikube: Local cluster
- kubectl: CLI management
- Kubernetes Manifests (YAML): Declarative configuration
- Helm Charts (optional): Package management
```

---

## 🔄 Migration Steps & Transformation Map

### Phase 1: Foundation Setup

| **Current** | **Action** | **Target** | **Files/Commands** |
|-------------|-----------|------------|-------------------|
| VirtualBox VMs | Install Minikube | Local K8s cluster | `minikube start --cpus=4 --memory=8192` |
| Manual VM management | Install kubectl | K8s CLI tool | `kubectl version` |
| Vagrant provisioning | Enable Ingress addon | External access | `minikube addons enable ingress` |
| - | Install Lens (optional) | K8s IDE | Visual cluster management |

---

### Phase 2: Application Migration

#### **2.1 Backend Migration**

| **Current Component** | **Transformation** | **New Component** | **Files to Create** |
|----------------------|-------------------|-------------------|-------------------|
| **app VM (192.168.56.121)** | → | **Kubernetes Deployment** | |
| - Backend container | → 1 replica pod | Backend pod | `k8s/application/backend-deployment.yaml` |
| - Docker image | → Same image | From registry | Use: `192.168.56.125:5000/diagnostic_backend` |
| - Static IP | → ClusterIP Service | Service discovery | `k8s/application/backend-service.yaml` |
| - Manual resources | → Resource requests/limits | Resource management | CPU: 500m-1000m, Mem: 512Mi-1Gi |
| - Environment vars | → ConfigMap | Configuration | `k8s/application/backend-configmap.yaml` |
| - Secrets (if any) | → Kubernetes Secrets | Secure data | `k8s/application/backend-secret.yaml` |

**Backend Deployment Structure:**
```yaml
# k8s/application/backend-deployment.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: backend
  namespace: application
spec:
  replicas: 1
  selector:
    matchLabels:
      app: backend
  template:
    metadata:
      labels:
        app: backend
    spec:
      containers:
      - name: backend
        image: 192.168.56.125:5000/diagnostic_backend:latest
        resources:
          requests:
            cpu: "500m"
            memory: "512Mi"
          limits:
            cpu: "1000m"
            memory: "1Gi"
        ports:
        - containerPort: 3000
        env:
        - name: NODE_ENV
          value: "production"
```

---

#### **2.2 Frontend Migration**

| **Current Component** | **Transformation** | **New Component** | **Files to Create** |
|----------------------|-------------------|-------------------|-------------------|
| **web1 VM + web2 VM** | → | **Kubernetes Deployment** | |
| - 2 VMs with frontend | → 2 replica pods | Frontend pods | `k8s/application/frontend-deployment.yaml` |
| - Manual load balancing | → K8s Service LB | Automatic load balancing | `k8s/application/frontend-service.yaml` |
| - Nginx on loadbalancer | → Ingress Controller | External routing | `k8s/application/frontend-ingress.yaml` |
| - Static IPs | → DNS-based discovery | Service names | - |
| - Manual scaling | → Auto-scaling (HPA) | Dynamic scaling | `k8s/application/frontend-hpa.yaml` (optional) |

**Frontend Deployment Structure:**
```yaml
# k8s/application/frontend-deployment.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: frontend
  namespace: application
spec:
  replicas: 2
  selector:
    matchLabels:
      app: frontend
  template:
    metadata:
      labels:
        app: frontend
    spec:
      containers:
      - name: frontend
        image: 192.168.56.125:5000/diagnostic_frontend:latest
        resources:
          requests:
            cpu: "250m"
            memory: "256Mi"
          limits:
            cpu: "500m"
            memory: "512Mi"
```

---

#### **2.3 Networking Migration**

| **Current** | **Transformation** | **Target** | **Configuration** |
|------------|-------------------|-----------|-------------------|
| **loadbalancer VM (Nginx)** | → | **Ingress Controller** | |
| - Manual Nginx config | → Ingress resource | Declarative routing | `k8s/application/frontend-ingress.yaml` |
| - Static upstream servers | → Service discovery | Automatic endpoint updates | - |
| - 192.168.56.124:80 | → minikube tunnel | Local access | `minikube tunnel` |
| - Port forwarding in Vagrant | → NodePort/LoadBalancer | K8s native | - |

**Ingress Structure:**
```yaml
# k8s/application/frontend-ingress.yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: frontend-ingress
  namespace: application
  annotations:
    nginx.ingress.kubernetes.io/rewrite-target: /
spec:
  rules:
  - host: app.local  # Add to /etc/hosts
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: frontend
            port:
              number: 80
```

---

### Phase 3: CI/CD Migration

| **Current Component** | **Transformation** | **New Component** | **Files to Create** |
|----------------------|-------------------|-------------------|-------------------|
| **ci VM (192.168.56.125)** | → | **ci-cd Namespace** | |
| - Jenkins on VM | → Jenkins Deployment | Containerized Jenkins | `k8s/ci-cd/jenkins-deployment.yaml` |
| - VM disk storage | → PersistentVolume | Persistent storage | `k8s/ci-cd/jenkins-pv.yaml` |
| - - | → PersistentVolumeClaim | Storage claim | `k8s/ci-cd/jenkins-pvc.yaml` |
| - Manual permissions | → ServiceAccount | K8s authentication | `k8s/ci-cd/jenkins-serviceaccount.yaml` |
| - - | → Role + RoleBinding | RBAC permissions | `k8s/ci-cd/jenkins-rbac.yaml` |
| - SSH to target VMs | → kubectl in pipeline | Deploy to K8s | Update Jenkinsfile |
| - Docker registry | Keep or use K8s registry | Image storage | Optional: `k8s/ci-cd/registry-*.yaml` |
| - Gitea | Keep or migrate | Git hosting | Optional migration |

**Jenkins RBAC Structure:**
```yaml
# k8s/ci-cd/jenkins-serviceaccount.yaml
apiVersion: v1
kind: ServiceAccount
metadata:
  name: jenkins-sa
  namespace: ci-cd
---
# k8s/ci-cd/jenkins-rbac.yaml
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: jenkins-deployer
  namespace: application
rules:
- apiGroups: ["apps"]
  resources: ["deployments"]
  verbs: ["get", "list", "update", "patch"]
- apiGroups: [""]
  resources: ["pods", "services"]
  verbs: ["get", "list"]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: jenkins-deployer-binding
  namespace: application
subjects:
- kind: ServiceAccount
  name: jenkins-sa
  namespace: ci-cd
roleRef:
  kind: Role
  name: jenkins-deployer
  apiGroup: rbac.authorization.k8s.io
```

**Updated Jenkinsfile Pattern:**
```groovy
// Old: SSH to VMs
sh "ssh user@192.168.56.121 'docker pull ...'"

// New: kubectl commands
sh "kubectl set image deployment/backend backend=${BACKEND_IMAGE}:${GIT_COMMIT_SHORT} -n application"
sh "kubectl rollout status deployment/backend -n application"
```

---

### Phase 4: Monitoring Stack Migration

| **Current Component** | **Transformation** | **New Component** | **Files to Create** |
|----------------------|-------------------|-------------------|-------------------|
| **monitoring VM** | → | **monitoring Namespace** | |
| **Prometheus** | | | |
| - Prometheus on VM | → StatefulSet/Deployment | Prometheus in K8s | `k8s/monitoring/prometheus-deployment.yaml` |
| - Static scrape configs | → ServiceMonitor (Prometheus Operator) | Auto-discovery | `k8s/monitoring/servicemonitor.yaml` |
| - 14 static targets | → Dynamic service discovery | Automatic targets | K8s SD config in ConfigMap |
| - VM disk storage | → PVC | Persistent metrics | `k8s/monitoring/prometheus-pvc.yaml` |
| - Manual config file | → ConfigMap | Configuration | `k8s/monitoring/prometheus-config.yaml` |
| **Grafana** | | | |
| - Grafana on VM | → Deployment | Grafana in K8s | `k8s/monitoring/grafana-deployment.yaml` |
| - 3 dashboards | → ConfigMap/PVC | Dashboard persistence | `k8s/monitoring/grafana-dashboards-cm.yaml` |
| - Manual datasource | → ConfigMap | Auto-provisioning | `k8s/monitoring/grafana-datasources-cm.yaml` |
| **Alertmanager** | | | |
| - Alertmanager on VM | → Deployment | Alertmanager in K8s | `k8s/monitoring/alertmanager-deployment.yaml` |
| - 8 alert rules | → PrometheusRule | Declarative alerts | `k8s/monitoring/prometheus-rules.yaml` |
| - Email config | → Secret | Secure credentials | `k8s/monitoring/alertmanager-secret.yaml` |
| - alertmanager.yml | → ConfigMap | Configuration | `k8s/monitoring/alertmanager-config.yaml` |
| **Node Exporter** | | | |
| - 7 node exporters | → DaemonSet | One per node | `k8s/monitoring/node-exporter-ds.yaml` |
| **cAdvisor** | | | |
| - 4 cAdvisor instances | → Built-in kubelet | Native K8s metrics | No separate deployment needed |

**Prometheus ConfigMap Structure:**
```yaml
# k8s/monitoring/prometheus-config.yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: prometheus-config
  namespace: monitoring
data:
  prometheus.yml: |
    global:
      scrape_interval: 15s
    scrape_configs:
    - job_name: 'kubernetes-pods'
      kubernetes_sd_configs:
      - role: pod
      relabel_configs:
      - source_labels: [__meta_kubernetes_pod_annotation_prometheus_io_scrape]
        action: keep
        regex: true
    - job_name: 'kubernetes-nodes'
      kubernetes_sd_configs:
      - role: node
```

**Alert Rules Migration:**
```yaml
# k8s/monitoring/prometheus-rules.yaml
apiVersion: monitoring.coreos.com/v1
kind: PrometheusRule
metadata:
  name: application-alerts
  namespace: monitoring
spec:
  groups:
  - name: node-alerts
    interval: 30s
    rules:
    - alert: HighCPUUsage
      expr: 100 - (avg by (instance) (irate(node_cpu_seconds_total{mode="idle"}[5m])) * 100) > 80
      for: 5m
      labels:
        severity: warning
        team: devops
      annotations:
        summary: "High CPU usage on {{ $labels.instance }}"
    - alert: LowDiskSpace
      expr: (node_filesystem_avail_bytes{mountpoint="/"} / node_filesystem_size_bytes{mountpoint="/"}) * 100 < 20
      labels:
        severity: critical
        team: devops
```

---

### Phase 5: Logging Stack Migration (EFK)

| **Current Component** | **Transformation** | **New Component** | **Files to Create** |
|----------------------|-------------------|-------------------|-------------------|
| **monitoring VM (ELK)** | → | **logging Namespace** | |
| **Elasticsearch** | | | |
| - ES on VM (single) | → StatefulSet (3 replicas) | ES cluster | `k8s/logging/elasticsearch-statefulset.yaml` |
| - VM disk | → PVC per pod | Persistent storage | Defined in StatefulSet |
| - Manual config | → ConfigMap | Configuration | `k8s/logging/elasticsearch-config.yaml` |
| - Single node | → Cluster mode | High availability | Update ES config |
| **Logstash** | → | **Fluent Bit** (lighter) | |
| - Logstash on VM | → DaemonSet | One per node | `k8s/logging/fluent-bit-daemonset.yaml` |
| - Filebeat + Logstash | → Fluent Bit only | Simplified pipeline | ConfigMap for parsers |
| - Grok filters | → Fluent Bit parsers | Log parsing | `k8s/logging/fluent-bit-config.yaml` |
| **Kibana** | | | |
| - Kibana on VM | → Deployment | Kibana in K8s | `k8s/logging/kibana-deployment.yaml` |
| - 3 dashboards | → Import/ConfigMap | Dashboard persistence | Save as NDJSON |
| **Filebeat** | | | |
| - 7 Filebeat agents | → DaemonSet handles all | Automatic log collection | Part of Fluent Bit DaemonSet |

**Fluent Bit DaemonSet Structure:**
```yaml
# k8s/logging/fluent-bit-daemonset.yaml
apiVersion: apps/v1
kind: DaemonSet
metadata:
  name: fluent-bit
  namespace: logging
spec:
  selector:
    matchLabels:
      app: fluent-bit
  template:
    metadata:
      labels:
        app: fluent-bit
    spec:
      serviceAccountName: fluent-bit
      containers:
      - name: fluent-bit
        image: fluent/fluent-bit:2.0
        volumeMounts:
        - name: varlog
          mountPath: /var/log
        - name: varlibdockercontainers
          mountPath: /var/lib/docker/containers
          readOnly: true
        - name: fluent-bit-config
          mountPath: /fluent-bit/etc/
      volumes:
      - name: varlog
        hostPath:
          path: /var/log
      - name: varlibdockercontainers
        hostPath:
          path: /var/lib/docker/containers
      - name: fluent-bit-config
        configMap:
          name: fluent-bit-config
```

---

### Phase 6: Updated Alerts for Kubernetes

| **Current Alert** | **Requires Update?** | **New Alert** | **Changes** |
|------------------|---------------------|--------------|-------------|
| HighCPUUsage | ✅ Yes | NodeHighCPU / PodHighCPU | Split into node & pod level |
| LowDiskSpace | ✅ Yes | NodeLowDisk / PVCLowSpace | Add PVC monitoring |
| HighMemoryUsage | ✅ Yes | NodeHighMemory / PodHighMemory | Split into node & pod level |
| InstanceDown | ✅ Yes | PodDown / NodeDown | K8s-specific targets |
| ContainerRestarting | ✅ Yes | PodRestarting | Use kube_pod_container_status_restarts_total |
| ContainerHighMemoryUsage | ✅ Yes | PodMemoryLimit | Use container_memory_working_set_bytes |
| HighErrorRate | ⚠️ Maybe | Same or updated | Depends on app metrics |
| SlowResponseTime | ⚠️ Maybe | Same or updated | Depends on app metrics |
| **NEW** | ➕ | PodPending | Pod stuck in Pending >5min |
| **NEW** | ➕ | KubernetesAPIDown | API server unreachable |
| **NEW** | ➕ | ElasticsearchYellowRed | ES cluster health |
| **NEW** | ➕ | FluentBitErrors | Log collection errors |

---

## 📁 New Directory Structure

```
cluster-chronicles/
├── k8s/                                    # New Kubernetes manifests
│   ├── namespaces/
│   │   ├── application.yaml
│   │   ├── ci-cd.yaml
│   │   ├── monitoring.yaml
│   │   └── logging.yaml
│   │
│   ├── application/                        # Application components
│   │   ├── backend-deployment.yaml
│   │   ├── backend-service.yaml
│   │   ├── backend-configmap.yaml
│   │   ├── frontend-deployment.yaml
│   │   ├── frontend-service.yaml
│   │   ├── frontend-ingress.yaml
│   │   └── kustomization.yaml (optional)
│   │
│   ├── ci-cd/                             # CI/CD components
│   │   ├── jenkins-pv.yaml
│   │   ├── jenkins-pvc.yaml
│   │   ├── jenkins-deployment.yaml
│   │   ├── jenkins-service.yaml
│   │   ├── jenkins-serviceaccount.yaml
│   │   ├── jenkins-rbac.yaml
│   │   └── registry-*.yaml (optional)
│   │
│   ├── monitoring/                        # Monitoring stack
│   │   ├── prometheus-deployment.yaml
│   │   ├── prometheus-pvc.yaml
│   │   ├── prometheus-service.yaml
│   │   ├── prometheus-config.yaml
│   │   ├── prometheus-rules.yaml
│   │   ├── grafana-deployment.yaml
│   │   ├── grafana-pvc.yaml
│   │   ├── grafana-service.yaml
│   │   ├── grafana-datasources-cm.yaml
│   │   ├── grafana-dashboards-cm.yaml
│   │   ├── alertmanager-deployment.yaml
│   │   ├── alertmanager-service.yaml
│   │   ├── alertmanager-config.yaml
│   │   ├── alertmanager-secret.yaml
│   │   └── node-exporter-daemonset.yaml
│   │
│   └── logging/                           # Logging stack
│       ├── elasticsearch-statefulset.yaml
│       ├── elasticsearch-service.yaml
│       ├── elasticsearch-config.yaml
│       ├── kibana-deployment.yaml
│       ├── kibana-service.yaml
│       ├── fluent-bit-daemonset.yaml
│       ├── fluent-bit-serviceaccount.yaml
│       ├── fluent-bit-rbac.yaml
│       └── fluent-bit-config.yaml
│
├── scripts/
│   ├── setup-minikube.sh                  # New: Initialize Minikube
│   ├── deploy-all.sh                      # New: Deploy all manifests
│   ├── test-k8s.sh                        # New: Test K8s deployment
│   └── cleanup-k8s.sh                     # New: Clean up resources
│
├── Jenkinsfile                            # Update: Change deployment logic
├── docker/                                # Keep: Still need Docker images
│   ├── backend/
│   └── frontend/
├── Vagrantfile                            # Deprecated: No longer needed
├── ansible/                               # Deprecated: No longer needed
└── README.md                              # Update: Document K8s setup
```

---

## 🔧 Configuration Changes Required

### 1. **Application Code** (docker/backend, docker/frontend)
- ✅ **No changes required** - Apps remain containerized
- ⚠️ Update service URLs if needed (e.g., `http://backend-service:3000` instead of `http://192.168.56.121:3000`)

### 2. **Jenkinsfile Updates**
```groovy
// OLD APPROACH
stages {
    stage('Deploy Backend') {
        steps {
            sh """
                ssh vagrant@192.168.56.121 \\
                    'docker stop backend || true && \\
                     docker rm backend || true && \\
                     docker pull ${BACKEND_IMAGE}:${GIT_COMMIT_SHORT} && \\
                     docker run -d --name backend -p 3000:3000 ${BACKEND_IMAGE}:${GIT_COMMIT_SHORT}'
            """
        }
    }
}

// NEW APPROACH
stages {
    stage('Deploy Backend') {
        steps {
            sh """
                kubectl set image deployment/backend \\
                    backend=${BACKEND_IMAGE}:${GIT_COMMIT_SHORT} \\
                    -n application
                kubectl rollout status deployment/backend -n application
            """
        }
    }
}
```

### 3. **Prometheus Scrape Targets**
```yaml
# OLD: Static targets
scrape_configs:
  - job_name: 'node-exporter'
    static_configs:
      - targets: 
        - '192.168.56.121:9100'
        - '192.168.56.122:9100'
        # ... 7 targets

# NEW: Kubernetes service discovery
scrape_configs:
  - job_name: 'kubernetes-pods'
    kubernetes_sd_configs:
      - role: pod
    relabel_configs:
      - source_labels: [__meta_kubernetes_pod_annotation_prometheus_io_scrape]
        action: keep
        regex: true
      - source_labels: [__meta_kubernetes_pod_annotation_prometheus_io_port]
        target_label: __address__
```

### 4. **Grafana Dashboards**
- Update queries from `instance="192.168.56.121:9100"` to `pod="backend-xxx"`
- Use Kubernetes-specific labels: `namespace`, `pod`, `container`
- Import Kubernetes dashboard templates (ID: 315, 6417, 8588)

### 5. **Alert Rules**
```yaml
# OLD
- alert: InstanceDown
  expr: up == 0
  for: 1m

# NEW
- alert: PodDown
  expr: kube_pod_status_phase{phase!="Running"} == 1
  for: 1m

# NEW (K8s-specific)
- alert: PodPending
  expr: kube_pod_status_phase{phase="Pending"} == 1
  for: 5m
```

---

## 🎯 Summary: What Stays, What Changes, What's New

### ✅ **Stays the Same**
- Docker images (backend, frontend)
- Application code
- Docker registry (can be kept on VM or migrated)
- Gitea (can be kept on VM or migrated)
- Monitoring concepts (Prometheus, Grafana, Alertmanager)
- Logging concepts (Elasticsearch, Kibana)
- Alert rules (logic, thresholds)

### 🔄 **Changes**
- **Infrastructure**: VMs → Kubernetes pods
- **Networking**: Static IPs → Services & Ingress
- **Load Balancing**: Manual Nginx → K8s Services
- **Deployment**: SSH + Docker → kubectl + Deployments
- **Configuration**: Ansible roles → K8s manifests (YAML)
- **Service Discovery**: Static configs → Kubernetes SD
- **Resource Management**: Manual → Requests/Limits
- **Scaling**: Manual → Declarative (HPA possible)
- **Storage**: VM disks → PV/PVC
- **Logs Collection**: Filebeat → Fluent Bit DaemonSet
- **Log Processing**: Logstash → Fluent Bit (lighter)

### ➕ **New Components**
- Minikube cluster
- kubectl CLI
- Kubernetes manifests (50+ YAML files)
- Namespaces (application, ci-cd, monitoring, logging)
- Ingress Controller
- ServiceAccounts & RBAC
- PersistentVolumes & PersistentVolumeClaims
- DaemonSets (node-exporter, fluent-bit)
- StatefulSets (Elasticsearch)
- ConfigMaps & Secrets (everywhere)
- ServiceMonitors (if using Prometheus Operator)
- K8s-specific alerts
- Kubernetes dashboards in Grafana

---

## 📊 Resource Comparison

### Current (7 VMs)
```
Total Resources:
- CPUs: 11 (2+1+1+1+1+4+1)
- Memory: 15.25 GB (2+1+1+1+2+8.25)
- VMs: 7 separate machines
- Management: Vagrant + Ansible
```

### Target (1 Minikube Node)
```
Recommended Minikube Configuration:
- CPUs: 6-8
- Memory: 12-16 GB
- Nodes: 1 (can expand)
- Management: kubectl + YAML manifests

Resource Distribution:
- Application namespace: ~2 GB
- CI/CD namespace: ~2 GB  
- Monitoring namespace: ~4 GB
- Logging namespace: ~4 GB
- System overhead: ~2 GB
```

---

## 🚀 Execution Plan

### Step-by-Step Migration
1. ✅ **Setup Minikube** (Day 1)
   - Install Minikube, kubectl
   - Start cluster with adequate resources
   - Enable addons (ingress, metrics-server)

2. ✅ **Create Namespaces** (Day 1)
   - Create 4 namespaces
   - Set resource quotas

3. ✅ **Migrate Application** (Day 2-3)
   - Create backend manifests → deploy → test
   - Create frontend manifests → deploy → test
   - Configure ingress → test external access
   - Verify inter-service communication

4. ✅ **Setup Persistent Storage** (Day 4)
   - Create PVs and PVCs
   - Test storage persistence

5. ✅ **Migrate CI/CD** (Day 5-6)
   - Deploy Jenkins with PVC
   - Configure RBAC
   - Update Jenkinsfile
   - Test pipeline

6. ✅ **Migrate Monitoring** (Day 7-9)
   - Deploy Prometheus with K8s SD
   - Deploy Grafana with dashboards
   - Deploy Alertmanager with rules
   - Deploy node-exporter DaemonSet
   - Test metrics collection

7. ✅ **Migrate Logging** (Day 10-12)
   - Deploy Elasticsearch StatefulSet
   - Deploy Fluent Bit DaemonSet
   - Deploy Kibana
   - Import/recreate dashboards
   - Test log collection

8. ✅ **Implement Alerts** (Day 13)
   - Create PrometheusRule resources
   - Test all 12+ alerts
   - Configure notifications

9. ✅ **Testing & Validation** (Day 14-15)
   - End-to-end testing
   - Load testing
   - Failover testing
   - Documentation

10. ✅ **Cleanup Old Infrastructure** (Day 16)
    - `vagrant destroy -f`
    - Archive Ansible playbooks

---

## 📚 Learning Resources

### Essential Concepts to Master:
1. **Pods** - Smallest deployable units
2. **Deployments** - Declarative pod management
3. **Services** - Networking & load balancing
4. **Ingress** - External HTTP routing
5. **ConfigMaps & Secrets** - Configuration management
6. **PV & PVC** - Persistent storage
7. **Namespaces** - Resource isolation
8. **Labels & Selectors** - Resource organization
9. **RBAC** - Access control
10. **DaemonSets** - Per-node pods
11. **StatefulSets** - Stateful applications

### Key Commands:
```bash
# Cluster management
minikube start/stop/delete
kubectl cluster-info

# Resource management
kubectl apply -f <file>
kubectl delete -f <file>
kubectl get pods/services/deployments -n <namespace>
kubectl describe <resource> <name> -n <namespace>
kubectl logs <pod> -n <namespace>
kubectl exec -it <pod> -n <namespace> -- /bin/bash

# Debugging
kubectl get events -n <namespace>
kubectl top nodes
kubectl top pods -n <namespace>

# Port forwarding (for testing)
kubectl port-forward service/<service> <local>:<remote> -n <namespace>
```

---

## 🎉 Expected Benefits

### After Migration:
- ✅ **Simplified Management**: One cluster instead of 7 VMs
- ✅ **Resource Efficiency**: Better resource utilization
- ✅ **Scalability**: Easy horizontal scaling with replicas
- ✅ **Self-Healing**: Automatic pod restarts
- ✅ **Rolling Updates**: Zero-downtime deployments
- ✅ **Service Discovery**: Built-in DNS
- ✅ **Declarative Config**: Infrastructure as Code (YAML)
- ✅ **Industry Standard**: Kubernetes skills are highly valuable
- ✅ **Cloud Ready**: Easy migration to EKS/GKE/AKS later

### Challenges to Expect:
- ⚠️ **Learning Curve**: K8s is complex initially
- ⚠️ **Debugging**: Different troubleshooting approach
- ⚠️ **Resource Overhead**: K8s control plane uses resources
- ⚠️ **Configuration Volume**: Many YAML files to manage
- ⚠️ **Local Limitations**: Minikube ≠ production cluster

---

This migration map provides a complete view of the transformation from your current VM-based infrastructure to a Kubernetes-based setup. Each component has been mapped with specific actions, target configurations, and file structures needed for the migration.
