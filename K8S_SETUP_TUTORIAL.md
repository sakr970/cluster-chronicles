# Kubernetes Setup Tutorial - Cluster Chronicles Migration

This tutorial walks you through migrating your VM-based infrastructure to Kubernetes, step by step.

**Time to complete:** 4-6 hours  
**Difficulty:** Intermediate

---

## Prerequisites

```bash
# Check if you have the required tools
docker --version        # Docker 20.10+
kubectl version         # kubectl 1.28+
minikube version        # Minikube 1.32+

# If not installed, install them:
# Docker: https://docs.docker.com/engine/install/
# kubectl: curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
# Minikube: curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
```

---

## Part 1: Cluster Setup (15 minutes)

### Step 1.1: Start Minikube Cluster

```bash
# Start Minikube with adequate resources
minikube start --cpus=6 --memory=6144 --disk-size=40g --driver=docker

# Verify cluster is running
kubectl cluster-info
kubectl get nodes

# Enable required addons
minikube addons enable ingress
minikube addons enable metrics-server

# Verify addons
minikube addons list | grep -E "(ingress|metrics-server)"
```

**Expected Output:**
```
✅ minikube v1.32.0 on Ubuntu 22.04
✅ Using the docker driver
✅ Starting control plane node minikube in cluster minikube
✅ Pulling base image ...
✅ Done! kubectl is now configured to use "minikube" cluster
```

### Step 1.2: Create Directory Structure

```bash
cd /home/mohamed/04-devops/05-cluster-chronicles/cluster-chronicles

# Create Kubernetes manifest directories
mkdir -p k8s/{namespaces,application,ci-cd,monitoring,logging}
```

---

## Part 2: Namespaces (5 minutes)

### Step 2.1: Create Namespace Manifests

```bash
# Create namespace definitions
cat > k8s/namespaces/namespaces.yaml << 'EOF'
apiVersion: v1
kind: Namespace
metadata:
  name: application
  labels:
    name: application
---
apiVersion: v1
kind: Namespace
metadata:
  name: ci-cd
  labels:
    name: ci-cd
---
apiVersion: v1
kind: Namespace
metadata:
  name: monitoring
  labels:
    name: monitoring
---
apiVersion: v1
kind: Namespace
metadata:
  name: logging
  labels:
    name: logging
EOF
```

### Step 2.2: Apply Namespaces

```bash
kubectl apply -f k8s/namespaces/namespaces.yaml

# Verify
kubectl get namespaces
```

**Expected Output:**
```
NAME          STATUS   AGE
application   Active   5s
ci-cd         Active   5s
monitoring    Active   5s
logging       Active   5s
```

---

## Part 3: Application Deployment (30 minutes)

### Step 3.1: Backend Deployment

Create the backend deployment manifest:

```bash
cat > k8s/application/backend-deployment.yaml << 'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: backend
  namespace: application
  labels:
    app: backend
    tier: backend
spec:
  replicas: 1
  selector:
    matchLabels:
      app: backend
  template:
    metadata:
      labels:
        app: backend
        tier: backend
      annotations:
        prometheus.io/scrape: "true"
        prometheus.io/port: "5000"
        prometheus.io/path: "/metrics"
    spec:
      containers:
      - name: backend
        image: diagnostic_backend:latest
        imagePullPolicy: Never
        ports:
        - containerPort: 5000
          name: http
        env:
        - name: NODE_ENV
          value: "production"
        - name: PORT
          value: "5000"
        resources:
          requests:
            cpu: "50m"
            memory: "64Mi"
          limits:
            cpu: "200m"
            memory: "128Mi"
EOF
```

**Note:** If you don't have the images in your registry yet, you can build and push them:

```bash
# From your docker/backend directory
cd docker/backend && eval $(minikube docker-env) && docker build -t diagnostic_backend:latest .
```

### Step 3.2: Backend Service

```bash
cat > k8s/application/backend-service.yaml << 'EOF'
apiVersion: v1
kind: Service
metadata:
  name: backend
  namespace: application
  labels:
    app: backend
spec:
  type: ClusterIP
  ports:
  - port: 5000
    targetPort: 5000
    protocol: TCP
    name: http
  selector:
    app: backend
EOF
```

### Step 3.3: Frontend Deployment

```bash
cat > k8s/application/frontend-deployment.yaml << 'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: frontend
  namespace: application
  labels:
    app: frontend
    tier: frontend
spec:
  replicas: 2
  selector:
    matchLabels:
      app: frontend
  template:
    metadata:
      labels:
        app: frontend
        tier: frontend
    spec:
      containers:
      - name: frontend
        image: diagnostic_frontend:latest
        imagePullPolicy: Never
        ports:
        - containerPort: 3000
          name: http
        env:
        - name: BACKEND_URL
          value: "http://backend:5000/metrics-old"
        resources:
          requests:
            cpu: "50m"
            memory: "64Mi"
          limits:
            cpu: "200m"
            memory: "128Mi"
EOF
```

**Note:** If you don't have the images in your registry yet, you can build and push them:

```bash
# From your docker/frontend directory
cd docker/frontend && eval $(minikube docker-env) && docker build -t diagnostic_frontend:latest .
```

### Step 3.4: Frontend Service

```bash
cat > k8s/application/frontend-service.yaml << 'EOF'
apiVersion: v1
kind: Service
metadata:
  name: frontend
  namespace: application
  labels:
    app: frontend
spec:
  type: ClusterIP
  ports:
  - port: 80
    targetPort: 3000
    protocol: TCP
    name: http
  selector:
    app: frontend
EOF
```

### Step 3.5: Ingress for External Access

```bash
cat > k8s/application/frontend-ingress.yaml << 'EOF'
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: frontend-ingress
  namespace: application
  annotations:
    nginx.ingress.kubernetes.io/rewrite-target: /
spec:
  ingressClassName: nginx
  rules:
  - host: app.local
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: frontend
            port:
              number: 80
      - path: /api
        pathType: Prefix
        backend:
          service:
            name: backend
            port:
              number: 5000
EOF
```

### Step 3.6: Deploy Application

```bash
# Apply all application manifests
kubectl apply -f k8s/application/

# Watch pods come up
kubectl get pods -n application -w
# Press Ctrl+C when all pods are Running

# Verify deployments
kubectl get deployments -n application
kubectl get services -n application
kubectl get ingress -n application
```

### Step 3.7: Test Application

```bash
# Add app.local to /etc/hosts (only needed once)
echo "$(minikube ip) app.local" | sudo tee -a /etc/hosts

# Frontend (terminal 1)
kubectl port-forward svc/frontend 8080:80 -n application
# Then test: curl http://localhost:8080/

# Backend (terminal 2)
kubectl port-forward svc/backend 5000:5000 -n application
# Then test:
# curl http://localhost:5000/check
# curl http://localhost:5000/metrics
# curl http://localhost:5000/metrics-old
```

**Verify pod status:**
```bash
kubectl get pods -n application
# Should show:
# - 1 backend pod (Running)
# - 2 frontend pods (Running)

kubectl get svc -n application
# Should show:
# - backend service on port 5000
# - frontend service on port 80 (maps to container port 3000)

kubectl get ingress -n application
# Should show:
# - frontend-ingress on app.local with ADDRESS filled
```

**Troubleshooting:**

If ingress doesn't work:
```bash
# Check if tunnel is running (should see "Status: machine: minikube")
ps aux | grep "minikube tunnel"

# Verify ingress controller is ready
kubectl get pods -n ingress-nginx

# Check ingress has an address
kubectl get ingress -n application
# ADDRESS column should show minikube IP (192.168.x.x)

# Test DNS resolution
nslookup app.local
# Should resolve to minikube IP
```

---

## Part 4: Persistent Storage Setup (20 minutes)

### Step 4.1: Create PersistentVolumes

```bash
cat > k8s/monitoring/persistent-volumes.yaml << 'EOF'
apiVersion: v1
kind: PersistentVolume
metadata:
  name: prometheus-pv
  labels:
    type: local
    app: prometheus
spec:
  capacity:
    storage: 10Gi
  accessModes:
  - ReadWriteOnce
  hostPath:
    path: /data/prometheus
  storageClassName: standard
---
apiVersion: v1
kind: PersistentVolume
metadata:
  name: grafana-pv
  labels:
    type: local
    app: grafana
spec:
  capacity:
    storage: 5Gi
  accessModes:
  - ReadWriteOnce
  hostPath:
    path: /data/grafana
  storageClassName: standard
EOF

# Create directories in Minikube node
minikube ssh "sudo mkdir -p /data/prometheus /data/grafana /data/jenkins && sudo chmod 777 /data/prometheus /data/grafana /data/jenkins"
```

### Step 4.2: Create PersistentVolumeClaims

```bash
cat > k8s/monitoring/prometheus-pvc.yaml << 'EOF'
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: prometheus-pvc
  namespace: monitoring
spec:
  accessModes:
  - ReadWriteOnce
  resources:
    requests:
      storage: 10Gi
  storageClassName: standard
EOF

cat > k8s/monitoring/grafana-pvc.yaml << 'EOF'
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: grafana-pvc
  namespace: monitoring
spec:
  accessModes:
  - ReadWriteOnce
  resources:
    requests:
      storage: 5Gi
  storageClassName: standard
EOF
```

---

## Part 5: Monitoring Stack (45 minutes)

### Step 5.1: Prometheus ConfigMap

```bash
cat > k8s/monitoring/prometheus-config.yaml << 'EOF'
apiVersion: v1
kind: ConfigMap
metadata:
  name: prometheus-config
  namespace: monitoring
data:
  prometheus.yml: |
    global:
      scrape_interval: 15s
      evaluation_interval: 15s
      external_labels:
        cluster: 'minikube'
        environment: 'dev'
    
    alerting:
      alertmanagers:
      - static_configs:
        - targets:
          - alertmanager:9093
    
    rule_files:
      - /etc/prometheus/rules/*.yml
    
    scrape_configs:
    # Prometheus self-monitoring
    - job_name: 'prometheus'
      static_configs:
      - targets: ['localhost:9090']
    
    # Kubernetes pods with prometheus.io/scrape annotation
    - job_name: 'kubernetes-pods'
      kubernetes_sd_configs:
      - role: pod
      relabel_configs:
      - source_labels: [__meta_kubernetes_pod_annotation_prometheus_io_scrape]
        action: keep
        regex: true
      - source_labels: [__meta_kubernetes_pod_annotation_prometheus_io_path]
        action: replace
        target_label: __metrics_path__
        regex: (.+)
      - source_labels: [__address__, __meta_kubernetes_pod_annotation_prometheus_io_port]
        action: replace
        regex: ([^:]+)(?::\d+)?;(\d+)
        replacement: $1:$2
        target_label: __address__
      - source_labels: [__meta_kubernetes_namespace]
        action: replace
        target_label: kubernetes_namespace
      - source_labels: [__meta_kubernetes_pod_name]
        action: replace
        target_label: kubernetes_pod_name
    
    # Node Exporter
    - job_name: 'node-exporter'
      kubernetes_sd_configs:
      - role: pod
      relabel_configs:
      - source_labels: [__meta_kubernetes_pod_label_app]
        action: keep
        regex: node-exporter
    
    # Kubernetes API Server
    - job_name: 'kubernetes-apiservers'
      kubernetes_sd_configs:
      - role: endpoints
      scheme: https
      tls_config:
        ca_file: /var/run/secrets/kubernetes.io/serviceaccount/ca.crt
      bearer_token_file: /var/run/secrets/kubernetes.io/serviceaccount/token
      relabel_configs:
      - source_labels: [__meta_kubernetes_namespace, __meta_kubernetes_service_name, __meta_kubernetes_endpoint_port_name]
        action: keep
        regex: default;kubernetes;https
EOF
```

### Step 5.2: Prometheus Alert Rules

```bash
cat > k8s/monitoring/prometheus-rules.yaml << 'EOF'
apiVersion: v1
kind: ConfigMap
metadata:
  name: prometheus-rules
  namespace: monitoring
data:
  alerts.yml: |
    groups:
    - name: node-alerts
      interval: 30s
      rules:
      - alert: NodeHighCPU
        expr: 100 - (avg by (instance) (irate(node_cpu_seconds_total{mode="idle"}[5m])) * 100) > 80
        for: 5m
        labels:
          severity: warning
          team: devops
        annotations:
          summary: "High CPU usage on {{ $labels.instance }}"
          description: "CPU usage is above 80% (current: {{ $value }}%)"
      
      - alert: NodeLowDisk
        expr: (node_filesystem_avail_bytes{mountpoint="/"} / node_filesystem_size_bytes{mountpoint="/"}) * 100 < 20
        for: 5m
        labels:
          severity: critical
          team: devops
        annotations:
          summary: "Low disk space on {{ $labels.instance }}"
          description: "Disk space is below 20% (current: {{ $value }}%)"
      
      - alert: NodeHighMemory
        expr: (node_memory_MemTotal_bytes - node_memory_MemAvailable_bytes) / node_memory_MemTotal_bytes * 100 > 90
        for: 5m
        labels:
          severity: warning
          team: devops
        annotations:
          summary: "High memory usage on {{ $labels.instance }}"
          description: "Memory usage is above 90% (current: {{ $value }}%)"
    
    - name: pod-alerts
      interval: 30s
      rules:
      - alert: PodRestarting
        expr: rate(kube_pod_container_status_restarts_total[15m]) > 0.2
        for: 5m
        labels:
          severity: warning
          team: devops
        annotations:
          summary: "Pod {{ $labels.pod }} is restarting frequently"
          description: "Pod has restarted {{ $value }} times in 15 minutes"
      
      - alert: PodPending
        expr: kube_pod_status_phase{phase="Pending"} == 1
        for: 5m
        labels:
          severity: warning
          team: devops
        annotations:
          summary: "Pod {{ $labels.pod }} stuck in Pending state"
          description: "Pod has been pending for more than 5 minutes"
      
      - alert: PodHighMemory
        expr: (container_memory_working_set_bytes / container_spec_memory_limit_bytes) * 100 > 80
        for: 5m
        labels:
          severity: warning
          team: backend
        annotations:
          summary: "Pod {{ $labels.pod }} high memory usage"
          description: "Memory usage is above 80% of limit (current: {{ $value }}%)"
    
    - name: cluster-alerts
      interval: 30s
      rules:
      - alert: KubernetesAPIDown
        expr: up{job="kubernetes-apiservers"} == 0
        for: 1m
        labels:
          severity: critical
          team: devops
        annotations:
          summary: "Kubernetes API server is down"
          description: "Cannot reach Kubernetes API server"
EOF
```

### Step 5.3: Prometheus Deployment

```bash
cat > k8s/monitoring/prometheus-deployment.yaml << 'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: prometheus
  namespace: monitoring
  labels:
    app: prometheus
spec:
  replicas: 1
  selector:
    matchLabels:
      app: prometheus
  template:
    metadata:
      labels:
        app: prometheus
    spec:
      serviceAccountName: prometheus
      containers:
      - name: prometheus
        image: prom/prometheus:v2.48.0
        args:
        - '--config.file=/etc/prometheus/prometheus.yml'
        - '--storage.tsdb.path=/prometheus'
        - '--storage.tsdb.retention.time=10d'
        - '--web.enable-lifecycle'
        ports:
        - containerPort: 9090
          name: http
        resources:
          requests:
            cpu: "500m"
            memory: "1Gi"
          limits:
            cpu: "1000m"
            memory: "2Gi"
        volumeMounts:
        - name: config
          mountPath: /etc/prometheus
        - name: rules
          mountPath: /etc/prometheus/rules
        - name: storage
          mountPath: /prometheus
      volumes:
      - name: config
        configMap:
          name: prometheus-config
      - name: rules
        configMap:
          name: prometheus-rules
      - name: storage
        persistentVolumeClaim:
          claimName: prometheus-pvc
EOF
```

### Step 5.4: Prometheus ServiceAccount & RBAC

```bash
cat > k8s/monitoring/prometheus-rbac.yaml << 'EOF'
apiVersion: v1
kind: ServiceAccount
metadata:
  name: prometheus
  namespace: monitoring
---
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: prometheus
rules:
- apiGroups: [""]
  resources:
  - nodes
  - nodes/metrics
  - services
  - endpoints
  - pods
  verbs: ["get", "list", "watch"]
- apiGroups: [""]
  resources:
  - configmaps
  verbs: ["get"]
- apiGroups:
  - networking.k8s.io
  resources:
  - ingresses
  verbs: ["get", "list", "watch"]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: prometheus
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: ClusterRole
  name: prometheus
subjects:
- kind: ServiceAccount
  name: prometheus
  namespace: monitoring
EOF
```

### Step 5.5: Prometheus Service

```bash
cat > k8s/monitoring/prometheus-service.yaml << 'EOF'
apiVersion: v1
kind: Service
metadata:
  name: prometheus
  namespace: monitoring
  labels:
    app: prometheus
spec:
  type: NodePort
  ports:
  - port: 9090
    targetPort: 9090
    nodePort: 30090
    protocol: TCP
    name: http
  selector:
    app: prometheus
EOF
```

### Step 5.6: Grafana Deployment

```bash
cat > k8s/monitoring/grafana-deployment.yaml << 'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: grafana
  namespace: monitoring
  labels:
    app: grafana
spec:
  replicas: 1
  selector:
    matchLabels:
      app: grafana
  template:
    metadata:
      labels:
        app: grafana
    spec:
      containers:
      - name: grafana
        image: grafana/grafana:10.2.0
        ports:
        - containerPort: 3000
          name: http
        env:
        - name: GF_SECURITY_ADMIN_USER
          value: "admin"
        - name: GF_SECURITY_ADMIN_PASSWORD
          value: "admin123"
        - name: GF_USERS_ALLOW_SIGN_UP
          value: "false"
        resources:
          requests:
            cpu: "250m"
            memory: "256Mi"
          limits:
            cpu: "500m"
            memory: "512Mi"
        volumeMounts:
        - name: storage
          mountPath: /var/lib/grafana
        - name: datasources
          mountPath: /etc/grafana/provisioning/datasources
      volumes:
      - name: storage
        persistentVolumeClaim:
          claimName: grafana-pvc
      - name: datasources
        configMap:
          name: grafana-datasources
EOF
```

### Step 5.7: Grafana Datasource ConfigMap

```bash
cat > k8s/monitoring/grafana-datasources.yaml << 'EOF'
apiVersion: v1
kind: ConfigMap
metadata:
  name: grafana-datasources
  namespace: monitoring
data:
  datasources.yaml: |
    apiVersion: 1
    datasources:
    - name: Prometheus
      type: prometheus
      access: proxy
      url: http://prometheus:9090
      isDefault: true
      editable: true
EOF
```

### Step 5.8: Grafana Service

```bash
cat > k8s/monitoring/grafana-service.yaml << 'EOF'
apiVersion: v1
kind: Service
metadata:
  name: grafana
  namespace: monitoring
  labels:
    app: grafana
spec:
  type: NodePort
  ports:
  - port: 3000
    targetPort: 3000
    nodePort: 30030
    protocol: TCP
    name: http
  selector:
    app: grafana
EOF
```

### Step 5.9: Node Exporter DaemonSet

```bash
cat > k8s/monitoring/node-exporter-daemonset.yaml << 'EOF'
apiVersion: apps/v1
kind: DaemonSet
metadata:
  name: node-exporter
  namespace: monitoring
  labels:
    app: node-exporter
spec:
  selector:
    matchLabels:
      app: node-exporter
  template:
    metadata:
      labels:
        app: node-exporter
    spec:
      hostNetwork: true
      hostPID: true
      containers:
      - name: node-exporter
        image: prom/node-exporter:v1.7.0
        args:
        - '--path.procfs=/host/proc'
        - '--path.sysfs=/host/sys'
        - '--path.rootfs=/host/root'
        - '--collector.filesystem.mount-points-exclude=^/(sys|proc|dev|host|etc)($$|/)'
        ports:
        - containerPort: 9100
          name: metrics
        resources:
          requests:
            cpu: "100m"
            memory: "128Mi"
          limits:
            cpu: "200m"
            memory: "256Mi"
        volumeMounts:
        - name: proc
          mountPath: /host/proc
          readOnly: true
        - name: sys
          mountPath: /host/sys
          readOnly: true
        - name: root
          mountPath: /host/root
          readOnly: true
      volumes:
      - name: proc
        hostPath:
          path: /proc
      - name: sys
        hostPath:
          path: /sys
      - name: root
        hostPath:
          path: /
EOF
```

### Step 5.10: Deploy Monitoring Stack

```bash
# Apply PVs first
kubectl apply -f k8s/monitoring/persistent-volumes.yaml

# Apply PVCs
kubectl apply -f k8s/monitoring/prometheus-pvc.yaml
kubectl apply -f k8s/monitoring/grafana-pvc.yaml

# Apply RBAC
kubectl apply -f k8s/monitoring/prometheus-rbac.yaml

# Apply ConfigMaps
kubectl apply -f k8s/monitoring/prometheus-config.yaml
kubectl apply -f k8s/monitoring/prometheus-rules.yaml
kubectl apply -f k8s/monitoring/grafana-datasources.yaml

# Deploy applications
kubectl apply -f k8s/monitoring/prometheus-deployment.yaml
kubectl apply -f k8s/monitoring/prometheus-service.yaml
kubectl apply -f k8s/monitoring/grafana-deployment.yaml
kubectl apply -f k8s/monitoring/grafana-service.yaml
kubectl apply -f k8s/monitoring/node-exporter-daemonset.yaml

# Watch pods come up
kubectl get pods -n monitoring -w
```

### Step 5.11: Access Monitoring Tools

```bash
# Get Minikube IP
MINIKUBE_IP=$(minikube ip)

# Prometheus
echo "Prometheus: http://$MINIKUBE_IP:30090"
minikube service prometheus -n monitoring

# Grafana
echo "Grafana: http://$MINIKUBE_IP:30030 (admin/admin123)"
minikube service grafana -n monitoring

# Or use port-forward
kubectl port-forward svc/prometheus 9090:9090 -n monitoring &
kubectl port-forward svc/grafana 3000:3000 -n monitoring &
```

**Test Prometheus:**
- Open http://localhost:9090/targets
- Should see: prometheus, kubernetes-pods targets
- kubernetes-apiservers may show "down" (requires additional RBAC - can be fixed later)

**Test Grafana:**
- Open http://localhost:3000
- Login: admin/admin123
- Go to Connections → Data Sources
- Should see Prometheus configured and working

---

## Part 5A: Grafana Dashboards (20 minutes)

To automatically load dashboards when Grafana starts, create dashboard ConfigMaps and provision files.

**Required Files Structure:**
```
k8s/monitoring/
├── grafana-dashboards-config.yaml    # Dashboard provider config
├── grafana-dashboard-cluster.yaml    # Cluster overview dashboard
└── grafana-dashboard-pods.yaml       # Pod monitoring dashboard
```

**Step 1: Dashboard Provider ConfigMap**

This file tells Grafana where to find dashboard definitions:

```yaml
# File: k8s/monitoring/grafana-dashboards-config.yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: grafana-dashboards-config
  namespace: monitoring
data:
  dashboards.yaml: |
    apiVersion: 1
    providers:
    - name: 'default'
      orgId: 1
      folder: ''
      type: file
      disableDeletion: false
      updateIntervalSeconds: 30
      allowUiUpdates: true
      options:
        path: /var/lib/grafana/dashboards
```

**Step 2: Dashboard ConfigMaps**

Each dashboard is stored as a JSON file in a ConfigMap:

```yaml
# File: k8s/monitoring/grafana-dashboard-cluster.yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: grafana-dashboard-cluster
  namespace: monitoring
  labels:
    grafana_dashboard: "1"
data:
  cluster-monitoring.json: |
    {
      "dashboard": {
        "title": "Kubernetes Cluster Monitoring",
        "tags": ["kubernetes", "cluster"],
        "timezone": "browser",
        "panels": [
          {
            "title": "Cluster CPU Usage",
            "targets": [
              {
                "expr": "sum(rate(container_cpu_usage_seconds_total[5m]))",
                "legendFormat": "CPU Usage"
              }
            ],
            "type": "graph"
          },
          {
            "title": "Cluster Memory Usage",
            "targets": [
              {
                "expr": "sum(container_memory_working_set_bytes)",
                "legendFormat": "Memory Usage"
              }
            ],
            "type": "graph"
          }
        ]
      }
    }

# File: k8s/monitoring/grafana-dashboard-pods.yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: grafana-dashboard-pods
  namespace: monitoring
  labels:
    grafana_dashboard: "1"
data:
  pod-monitoring.json: |
    {
      "dashboard": {
        "title": "Pod Monitoring",
        "tags": ["kubernetes", "pods"],
        "panels": [
          {
            "title": "Pod CPU Usage",
            "targets": [
              {
                "expr": "sum(rate(container_cpu_usage_seconds_total{pod!=\"\"}[5m])) by (pod)",
                "legendFormat": "{{pod}}"
              }
            ]
          }
        ]
      }
    }
```

**Step 3: Update Grafana Deployment**

Add volume mounts for dashboards:

```yaml
# In grafana-deployment.yaml, add to volumeMounts:
volumeMounts:
- name: storage
  mountPath: /var/lib/grafana
- name: datasources
  mountPath: /etc/grafana/provisioning/datasources
- name: dashboards-config     # ADD THIS
  mountPath: /etc/grafana/provisioning/dashboards
- name: dashboards            # ADD THIS - all dashboards in one mount
  mountPath: /var/lib/grafana/dashboards

# Add to volumes:
volumes:
- name: storage
  persistentVolumeClaim:
    claimName: grafana-pvc
- name: datasources
  configMap:
    name: grafana-datasources
- name: dashboards-config      # ADD THIS
  configMap:
    name: grafana-dashboards-config
- name: dashboards             # ADD THIS - use projected volume
  projected:
    sources:
    - configMap:
        name: grafana-dashboards-cluster
    - configMap:
        name: grafana-dashboards-pods
```

**Step 4: Apply Dashboard Configurations**

```bash
# Apply dashboard provider config
kubectl apply -f k8s/monitoring/grafana-dashboards-config.yaml

# Apply dashboard ConfigMaps
kubectl apply -f k8s/monitoring/grafana-dashboard-cluster.yaml
kubectl apply -f k8s/monitoring/grafana-dashboard-pods.yaml

# Update Grafana deployment (if modified)
kubectl apply -f k8s/monitoring/grafana-deployment.yaml

# Restart Grafana to load dashboards
kubectl rollout restart deployment/grafana -n monitoring

# Wait for Grafana to be ready
kubectl rollout status deployment/grafana -n monitoring
```

**Note:** The "Application Monitoring" dashboard (from grafana-dashboard-pods.yaml) contains backend Node.js metrics including:
- Backend Event Loop Lag
- Backend Memory Usage (Heap)
- Backend Active Handles

**Step 5: Verify Dashboards**

```bash
# Access Grafana
kubectl port-forward svc/grafana 3000:3000 -n monitoring
# Open http://localhost:3000
# Login: admin/admin123

# If port 3000 is already in use:
# pkill -f "kubectl port-forward.*grafana"
# Then retry the port-forward command
```


### Useful Prometheus Queries for Dashboards

```promql
# CPU Usage by Pod
sum(rate(container_cpu_usage_seconds_total{pod!=""}[5m])) by (pod)

# Memory Usage by Pod
sum(container_memory_working_set_bytes{pod!=""}) by (pod)

# Pod Restart Count
sum(kube_pod_container_status_restarts_total) by (pod)

# HTTP Request Rate (if your app exposes these metrics)
rate(http_requests_total[5m])

# Backend Response Time
histogram_quantile(0.95, rate(http_request_duration_seconds_bucket[5m]))

# Prometheus Target Status
up{job=~"kubernetes-pods|prometheus"}

# Node CPU Usage
100 - (avg by (instance) (irate(node_cpu_seconds_total{mode="idle"}[5m])) * 100)

# Node Memory Usage
(node_memory_MemTotal_bytes - node_memory_MemAvailable_bytes) / node_memory_MemTotal_bytes * 100
```

---

## Part 6: Logging Stack (60 minutes)

### Step 6.1: Elasticsearch StatefulSet

```bash
cat > k8s/logging/elasticsearch-statefulset.yaml << 'EOF'
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: elasticsearch
  namespace: logging
spec:
  serviceName: elasticsearch
  replicas: 3
  selector:
    matchLabels:
      app: elasticsearch
  template:
    metadata:
      labels:
        app: elasticsearch
    spec:
      initContainers:
      - name: increase-vm-max-map
        image: busybox
        command: ["sysctl", "-w", "vm.max_map_count=262144"]
        securityContext:
          privileged: true
      - name: increase-fd-ulimit
        image: busybox
        command: ["sh", "-c", "ulimit -n 65536"]
        securityContext:
          privileged: true
      containers:
      - name: elasticsearch
        image: docker.elastic.co/elasticsearch/elasticsearch:8.11.0
        env:
        - name: cluster.name
          value: "cluster-chronicles-logs"
        - name: node.name
          valueFrom:
            fieldRef:
              fieldPath: metadata.name
        - name: discovery.seed_hosts
          value: "elasticsearch-0.elasticsearch,elasticsearch-1.elasticsearch,elasticsearch-2.elasticsearch"
        - name: cluster.initial_master_nodes
          value: "elasticsearch-0,elasticsearch-1,elasticsearch-2"
        - name: ES_JAVA_OPTS
          value: "-Xms512m -Xmx512m"
        - name: xpack.security.enabled
          value: "false"
        - name: xpack.security.http.ssl.enabled
          value: "false"
        - name: xpack.security.transport.ssl.enabled
          value: "false"
        ports:
        - containerPort: 9200
          name: http
        - containerPort: 9300
          name: transport
        resources:
          requests:
            cpu: "500m"
            memory: "1Gi"
          limits:
            cpu: "1000m"
            memory: "2Gi"
        volumeMounts:
        - name: es-data
          mountPath: /usr/share/elasticsearch/data
  volumeClaimTemplates:
  - metadata:
      name: es-data
    spec:
      accessModes: ["ReadWriteOnce"]
      storageClassName: standard
      resources:
        requests:
          storage: 10Gi
EOF
```

### Step 6.2: Elasticsearch Services

```bash
cat > k8s/logging/elasticsearch-service.yaml << 'EOF'
apiVersion: v1
kind: Service
metadata:
  name: elasticsearch
  namespace: logging
  labels:
    app: elasticsearch
spec:
  clusterIP: None  # Headless service
  ports:
  - port: 9200
    name: http
  - port: 9300
    name: transport
  selector:
    app: elasticsearch
---
apiVersion: v1
kind: Service
metadata:
  name: elasticsearch-http
  namespace: logging
  labels:
    app: elasticsearch
spec:
  type: NodePort
  ports:
  - port: 9200
    targetPort: 9200
    nodePort: 30092
    name: http
  selector:
    app: elasticsearch
EOF
```

### Step 6.3: Fluent Bit ConfigMap

```bash
cat > k8s/logging/fluent-bit-config.yaml << 'EOF'
apiVersion: v1
kind: ConfigMap
metadata:
  name: fluent-bit-config
  namespace: logging
data:
  fluent-bit.conf: |
    [SERVICE]
        Flush         5
        Daemon        off
        Log_Level     info
        Parsers_File  parsers.conf
    
    [INPUT]
        Name              tail
        Path              /var/log/containers/*.log
        Parser            docker
        Tag               kube.*
        Refresh_Interval  5
        Mem_Buf_Limit     5MB
        Skip_Long_Lines   On
    
    [FILTER]
        Name                kubernetes
        Match               kube.*
        Kube_URL            https://kubernetes.default.svc:443
        Kube_CA_File        /var/run/secrets/kubernetes.io/serviceaccount/ca.crt
        Kube_Token_File     /var/run/secrets/kubernetes.io/serviceaccount/token
        Kube_Tag_Prefix     kube.var.log.containers.
        Merge_Log           On
        Keep_Log            Off
        K8S-Logging.Parser  On
        K8S-Logging.Exclude On
    
    [OUTPUT]
        Name            es
        Match           *
        Host            elasticsearch
        Port            9200
        Logstash_Format On
        Logstash_Prefix cluster
        Retry_Limit     False
        Replace_Dots    On
        Trace_Error     On
  
  parsers.conf: |
    [PARSER]
        Name        docker
        Format      json
        Time_Key    time
        Time_Format %Y-%m-%dT%H:%M:%S.%LZ
        Time_Keep   On
EOF
```

### Step 6.4: Fluent Bit DaemonSet

```bash
cat > k8s/logging/fluent-bit-daemonset.yaml << 'EOF'
apiVersion: v1
kind: ServiceAccount
metadata:
  name: fluent-bit
  namespace: logging
---
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: fluent-bit
rules:
- apiGroups: [""]
  resources:
  - namespaces
  - pods
  verbs: ["get", "list", "watch"]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: fluent-bit
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: ClusterRole
  name: fluent-bit
subjects:
- kind: ServiceAccount
  name: fluent-bit
  namespace: logging
---
apiVersion: apps/v1
kind: DaemonSet
metadata:
  name: fluent-bit
  namespace: logging
  labels:
    app: fluent-bit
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
        image: fluent/fluent-bit:2.2
        resources:
          requests:
            cpu: "100m"
            memory: "128Mi"
          limits:
            cpu: "200m"
            memory: "256Mi"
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
EOF
```

### Step 6.5: Kibana Deployment

```bash
cat > k8s/logging/kibana-deployment.yaml << 'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: kibana
  namespace: logging
  labels:
    app: kibana
spec:
  replicas: 1
  selector:
    matchLabels:
      app: kibana
  template:
    metadata:
      labels:
        app: kibana
    spec:
      containers:
      - name: kibana
        image: docker.elastic.co/kibana/kibana:8.11.0
        env:
        - name: ELASTICSEARCH_HOSTS
          value: "http://elasticsearch:9200"
        - name: SERVER_NAME
          value: "kibana"
        - name: ELASTICSEARCH_SSL_VERIFICATIONMODE
          value: "none"
        ports:
        - containerPort: 5601
          name: http
        resources:
          requests:
            cpu: "250m"
            memory: "512Mi"
          limits:
            cpu: "500m"
            memory: "1Gi"
EOF
```

### Step 6.6: Kibana Service

```bash
cat > k8s/logging/kibana-service.yaml << 'EOF'
apiVersion: v1
kind: Service
metadata:
  name: kibana
  namespace: logging
  labels:
    app: kibana
spec:
  type: NodePort
  ports:
  - port: 5601
    targetPort: 5601
    nodePort: 30056
    protocol: TCP
    name: http
  selector:
    app: kibana
EOF
```

### Step 6.7: Deploy Logging Stack

```bash
# Prepare Elasticsearch directories
minikube ssh "sudo sysctl -w vm.max_map_count=262144"

# Deploy Elasticsearch
kubectl apply -f k8s/logging/elasticsearch-statefulset.yaml
kubectl apply -f k8s/logging/elasticsearch-service.yaml

# Wait for ES cluster to form (this takes 3-5 minutes)
kubectl get pods -n logging -w
# Wait until all 3 elasticsearch pods are Running

# Deploy Fluent Bit
kubectl apply -f k8s/logging/fluent-bit-config.yaml
kubectl apply -f k8s/logging/fluent-bit-daemonset.yaml

# Deploy Kibana
kubectl apply -f k8s/logging/kibana-deployment.yaml
kubectl apply -f k8s/logging/kibana-service.yaml

# Check status
kubectl get all -n logging
```

### Step 6.8: Verify Logging Stack

```bash
# Check Elasticsearch cluster health
kubectl port-forward svc/elasticsearch-http 9200:9200 -n logging &
curl http://localhost:9200/_cluster/health?pretty

# Should show: "status" : "green", "number_of_nodes" : 3

# Check indices
curl http://localhost:9200/_cat/indices?v

# Access Kibana
MINIKUBE_IP=$(minikube ip)
echo "Kibana: http://$MINIKUBE_IP:30056"
minikube service kibana -n logging

kubectl port-forward svc/kibana 5601:5601 -n logging
```

**In Kibana:**
1. Open http://localhost:30056
2. Go to Management → Stack Management → Index Management
3. Should see `cluster-*` indices
4. Go to Discover → Create Data View
   - Name: `cluster-*`
   - Timestamp: `@timestamp`
5. View logs in Discover tab

---

## Part 7: CI/CD with Jenkins (45 minutes)

### Step 7.1: Jenkins PersistentVolume

```bash
cat > k8s/ci-cd/jenkins-pv.yaml << 'EOF'
apiVersion: v1
kind: PersistentVolume
metadata:
  name: jenkins-pv
  labels:
    type: local
    app: jenkins
spec:
  capacity:
    storage: 10Gi
  accessModes:
  - ReadWriteOnce
  hostPath:
    path: /data/jenkins
  storageClassName: standard
EOF

cat > k8s/ci-cd/jenkins-pvc.yaml << 'EOF'
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: jenkins-pvc
  namespace: ci-cd
spec:
  accessModes:
  - ReadWriteOnce
  resources:
    requests:
      storage: 10Gi
  storageClassName: standard
EOF
```

### Step 7.2: Jenkins RBAC

```bash
cat > k8s/ci-cd/jenkins-rbac.yaml << 'EOF'
apiVersion: v1
kind: ServiceAccount
metadata:
  name: jenkins-sa
  namespace: ci-cd
---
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
  verbs: ["get", "list", "watch"]
- apiGroups: [""]
  resources: ["pods/log"]
  verbs: ["get"]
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
EOF
```

### Step 7.3: Jenkins Deployment

```bash
cat > k8s/ci-cd/jenkins-deployment.yaml << 'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: jenkins
  namespace: ci-cd
  labels:
    app: jenkins
spec:
  replicas: 1
  selector:
    matchLabels:
      app: jenkins
  template:
    metadata:
      labels:
        app: jenkins
    spec:
      serviceAccountName: jenkins-sa
      securityContext:
        fsGroup: 1000
        runAsUser: 1000
      containers:
      - name: jenkins
        image: jenkins/jenkins:lts
        ports:
        - containerPort: 8080
          name: http
        - containerPort: 50000
          name: agent
        env:
        - name: JAVA_OPTS
          value: "-Djenkins.install.runSetupWizard=false"
        resources:
          requests:
            cpu: "500m"
            memory: "1Gi"
          limits:
            cpu: "1000m"
            memory: "2Gi"
        volumeMounts:
        - name: jenkins-home
          mountPath: /var/jenkins_home
      volumes:
      - name: jenkins-home
        persistentVolumeClaim:
          claimName: jenkins-pvc
EOF
```

### Step 7.4: Jenkins Service

```bash
cat > k8s/ci-cd/jenkins-service.yaml << 'EOF'
apiVersion: v1
kind: Service
metadata:
  name: jenkins
  namespace: ci-cd
  labels:
    app: jenkins
spec:
  type: NodePort
  ports:
  - port: 8080
    targetPort: 8080
    nodePort: 30080
    protocol: TCP
    name: http
  - port: 50000
    targetPort: 50000
    name: agent
  selector:
    app: jenkins
EOF
```

### Step 7.5: Deploy Jenkins

```bash
# Apply manifests
kubectl apply -f k8s/ci-cd/jenkins-pv.yaml
kubectl apply -f k8s/ci-cd/jenkins-pvc.yaml
kubectl apply -f k8s/ci-cd/jenkins-rbac.yaml
kubectl apply -f k8s/ci-cd/jenkins-deployment.yaml
kubectl apply -f k8s/ci-cd/jenkins-service.yaml

# Wait for Jenkins to start
kubectl get pods -n ci-cd -w

# Get initial admin password
kubectl exec -n ci-cd $(kubectl get pod -n ci-cd -l app=jenkins -o jsonpath='{.items[0].metadata.name}') -- cat /var/jenkins_home/secrets/initialAdminPassword

# Access Jenkins
MINIKUBE_IP=$(minikube ip)
echo "Jenkins: http://$MINIKUBE_IP:30080"
minikube service jenkins -n ci-cd
```

---

## Part 8: Alertmanager (30 minutes)

### Step 8.1: Alertmanager ConfigMap

```bash
cat > k8s/monitoring/alertmanager-config.yaml << 'EOF'
apiVersion: v1
kind: ConfigMap
metadata:
  name: alertmanager-config
  namespace: monitoring
data:
  alertmanager.yml: |
    global:
      resolve_timeout: 5m
      smtp_smarthost: 'smtp.gmail.com:587'
      smtp_from: 'alertmanager@cluster-chronicles.local'
      smtp_auth_username: 'your-email@gmail.com'
      smtp_auth_password: 'your-app-password'
    
    route:
      group_by: ['alertname', 'cluster', 'service']
      group_wait: 30s
      group_interval: 5m
      repeat_interval: 4h
      receiver: 'devops-team'
      
      routes:
      - match:
          severity: critical
        receiver: 'critical-alerts'
        group_wait: 10s
        repeat_interval: 1h
      
      - match:
          team: backend
        receiver: 'backend-team'
    
    receivers:
    - name: 'devops-team'
      email_configs:
      - to: 'devops@cluster-chronicles.local'
        headers:
          Subject: '[Cluster Chronicles] {{ .GroupLabels.alertname }}'
    
    - name: 'critical-alerts'
      email_configs:
      - to: 'oncall@cluster-chronicles.local'
        headers:
          Subject: '[CRITICAL] {{ .GroupLabels.alertname }}'
    
    - name: 'backend-team'
      email_configs:
      - to: 'backend@cluster-chronicles.local'
        headers:
          Subject: '[Backend] {{ .GroupLabels.alertname }}'
EOF
```

### Step 8.2: Alertmanager Deployment

```bash
cat > k8s/monitoring/alertmanager-deployment.yaml << 'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: alertmanager
  namespace: monitoring
  labels:
    app: alertmanager
spec:
  replicas: 1
  selector:
    matchLabels:
      app: alertmanager
  template:
    metadata:
      labels:
        app: alertmanager
    spec:
      containers:
      - name: alertmanager
        image: prom/alertmanager:v0.26.0
        args:
        - '--config.file=/etc/alertmanager/alertmanager.yml'
        - '--storage.path=/alertmanager'
        ports:
        - containerPort: 9093
          name: http
        resources:
          requests:
            cpu: "100m"
            memory: "128Mi"
          limits:
            cpu: "200m"
            memory: "256Mi"
        volumeMounts:
        - name: config
          mountPath: /etc/alertmanager
      volumes:
      - name: config
        configMap:
          name: alertmanager-config
EOF
```

### Step 8.3: Alertmanager Service

```bash
cat > k8s/monitoring/alertmanager-service.yaml << 'EOF'
apiVersion: v1
kind: Service
metadata:
  name: alertmanager
  namespace: monitoring
  labels:
    app: alertmanager
spec:
  type: NodePort
  ports:
  - port: 9093
    targetPort: 9093
    nodePort: 30093
    protocol: TCP
    name: http
  selector:
    app: alertmanager
EOF
```

### Step 8.4: Deploy Alertmanager

```bash
kubectl apply -f k8s/monitoring/alertmanager-config.yaml
kubectl apply -f k8s/monitoring/alertmanager-deployment.yaml
kubectl apply -f k8s/monitoring/alertmanager-service.yaml

# Access Alertmanager
MINIKUBE_IP=$(minikube ip)
echo "Alertmanager: http://$MINIKUBE_IP:30093"
minikube service alertmanager -n monitoring
```

---

## Part 9: Testing & Verification (30 minutes)

### Step 9.1: Complete Health Check

```bash
#!/bin/bash
# Save as: scripts/health-check.sh

echo "=== Cluster Status ==="
kubectl get nodes

echo -e "\n=== Namespaces ==="
kubectl get namespaces | grep -E "(application|ci-cd|monitoring|logging)"

echo -e "\n=== Application Namespace ==="
kubectl get all -n application

echo -e "\n=== CI/CD Namespace ==="
kubectl get all -n ci-cd

echo -e "\n=== Monitoring Namespace ==="
kubectl get all -n monitoring

echo -e "\n=== Logging Namespace ==="
kubectl get all -n logging

echo -e "\n=== PersistentVolumes ==="
kubectl get pv

echo -e "\n=== PersistentVolumeClaims ==="
kubectl get pvc -A

echo -e "\n=== Ingress ==="
kubectl get ingress -A

echo -e "\n=== DaemonSets ==="
kubectl get ds -A

echo -e "\n=== StatefulSets ==="
kubectl get sts -A
```

```bash
chmod +x scripts/health-check.sh
./scripts/health-check.sh
```

### Step 9.2: Application Testing

```bash
# Test frontend
curl http://app.local/

# Test backend health
curl http://app.local/api/check

# Test backend metrics
kubectl port-forward svc/backend 5000:5000 -n application &
curl http://localhost:5000/metrics
```

### Step 9.3: Monitoring Testing

```bash
# Access Prometheus targets
kubectl port-forward svc/prometheus 9090:9090 -n monitoring &
# Open http://localhost:9090/targets
# Verify all targets are UP

# Access Grafana
kubectl port-forward svc/grafana 3000:3000 -n monitoring &
# Open http://localhost:3000
# Login: admin/admin123
# Import dashboard 315 (Kubernetes cluster monitoring)

# Test alert
kubectl run stress --image=polinux/stress -n application -- stress --cpu 2 --timeout 600s
# Wait 5 minutes, check Prometheus alerts
# Open http://localhost:9090/alerts
```

### Step 9.4: Logging Testing

```bash
# Generate some logs
kubectl run log-generator --image=busybox -n application -- sh -c "while true; do echo 'Test log entry'; sleep 5; done"

# Check Elasticsearch
kubectl port-forward svc/elasticsearch-http 9200:9200 -n logging &
curl http://localhost:9200/_cat/indices?v
curl http://localhost:9200/cluster-*/_search?size=5 | jq

# Access Kibana
kubectl port-forward svc/kibana 5601:5601 -n logging &
# Open http://localhost:5601
# Create data view: cluster-*
# View logs in Discover
```

### Step 9.5: Jenkins Testing

```bash
# Get initial password
kubectl exec -n ci-cd $(kubectl get pod -n ci-cd -l app=jenkins -o jsonpath='{.items[0].metadata.name}') -- cat /var/jenkins_home/secrets/initialAdminPassword

# Access Jenkins
kubectl port-forward svc/jenkins 8080:8080 -n ci-cd &
# Open http://localhost:8080
# Complete setup wizard

# Test kubectl access from Jenkins
kubectl exec -it -n ci-cd $(kubectl get pod -n ci-cd -l app=jenkins -o jsonpath='{.items[0].metadata.name}') -- sh
# Inside Jenkins pod:
> kubectl get deployments -n application
> kubectl get pods -n application
> exit
```

---

## Part 10: Cleanup & Maintenance

### Cleanup Commands

```bash
# Delete specific namespace (and all resources in it)
kubectl delete namespace application
kubectl delete namespace ci-cd
kubectl delete namespace monitoring
kubectl delete namespace logging

# Or delete everything
kubectl delete -f k8s/application/
kubectl delete -f k8s/ci-cd/
kubectl delete -f k8s/monitoring/
kubectl delete -f k8s/logging/
kubectl delete -f k8s/namespaces/

# Stop Minikube
minikube stop

# Delete Minikube cluster
minikube delete

# Remove from /etc/hosts
sudo sed -i '/app.local/d' /etc/hosts
```

### Maintenance Commands

```bash
# Update application image
# First rebuild in Minikube's Docker:
# eval $(minikube docker-env) && docker build -t diagnostic_backend:latest .
kubectl rollout restart deployment/backend -n application
kubectl rollout status deployment/backend -n application

# Scale application
kubectl scale deployment frontend --replicas=3 -n application

# Restart deployment
kubectl rollout restart deployment/backend -n application

# Update ConfigMap and restart
kubectl apply -f k8s/monitoring/prometheus-config.yaml
kubectl rollout restart deployment prometheus -n monitoring

# Check logs
kubectl logs -f deployment/backend -n application
kubectl logs -f daemonset/fluent-bit -n logging

# Execute in pod
kubectl exec -it deployment/backend -n application -- sh

# Port forwarding (for debugging)
kubectl port-forward deployment/backend 5000:5000 -n application
```

---

## Troubleshooting Common Issues

### Issue 1: Pods Stuck in Pending

```bash
# Check pod events
kubectl describe pod <pod-name> -n <namespace>

# Common causes:
# - Insufficient resources: Check node capacity
kubectl describe node minikube | grep -A 5 "Allocated resources"

# - PVC not bound: Check PVC status
kubectl get pvc -n <namespace>

# - Image pull errors: Check image name and registry access
kubectl get events -n <namespace> --sort-by=.lastTimestamp
```

### Issue 2: Service Not Accessible

```bash
# Check service endpoints
kubectl get endpoints <service-name> -n <namespace>

# If empty, check pod labels vs service selector
kubectl get svc <service-name> -n <namespace> -o yaml | grep selector
kubectl get pods -n <namespace> --show-labels

# Test DNS resolution
kubectl run test-pod --image=busybox -n <namespace> --rm -it -- nslookup <service-name>
```

### Issue 3: Elasticsearch Won't Start

```bash
# Check vm.max_map_count
minikube ssh "sysctl vm.max_map_count"
# Should be 262144

# Set if needed
minikube ssh "sudo sysctl -w vm.max_map_count=262144"

# Check pod logs
kubectl logs elasticsearch-0 -n logging

# Check PVC binding
kubectl get pvc -n logging
```

### Issue 4: Prometheus Not Scraping Targets

```bash
# Check Prometheus logs
kubectl logs deployment/prometheus -n monitoring

# Check ServiceAccount permissions
kubectl auth can-i get pods --as=system:serviceaccount:monitoring:prometheus -n application

# Verify target annotations
kubectl get pod <backend-pod> -n application -o yaml | grep prometheus

# Test connectivity
kubectl exec -it deployment/prometheus -n monitoring -- wget -O- http://backend.application:5000/metrics
```

---

## Next Steps

1. **Import Grafana Dashboards:**
   - Kubernetes Cluster Monitoring (ID: 315)
   - Node Exporter Full (ID: 1860)
   - Pod Monitoring (ID: 6417)

2. **Configure Jenkins Pipeline:**
   - Install Kubernetes plugin
   - Configure kubectl in Jenkins
   - Create pipeline for deployment

3. **Add TLS to Ingress:**
   - Generate certificates
   - Create TLS secret
   - Update ingress manifest

4. **Implement HorizontalPodAutoscaler:**
   - For frontend and backend
   - Based on CPU/memory usage

5. **Add NetworkPolicies:**
   - Restrict traffic between namespaces
   - Implement zero-trust networking

---

## Summary

You've successfully migrated from a 7-VM infrastructure to a Kubernetes-based setup! 🎉

**What You Built:**
- ✅ 4 isolated namespaces
- ✅ Backend + Frontend with Ingress
- ✅ Prometheus + Grafana monitoring
- ✅ Elasticsearch + Fluent Bit + Kibana logging
- ✅ Jenkins CI/CD with RBAC
- ✅ Persistent storage for stateful components
- ✅ DaemonSets for node-level agents
- ✅ StatefulSet for Elasticsearch cluster

**Key Achievements:**
- Reduced infrastructure from 7 VMs to 1 cluster
- Declarative configuration (Infrastructure as Code)
- Self-healing with automatic pod restarts
- Easy scaling with replicas
- Built-in service discovery and load balancing
- Comprehensive monitoring and logging

**Access URLs:**
- Application: http://app.local
- Prometheus: http://<minikube-ip>:30090
- Grafana: http://<minikube-ip>:30030
- Kibana: http://<minikube-ip>:30056
- Jenkins: http://<minikube-ip>:30080
- Alertmanager: http://<minikube-ip>:30093
