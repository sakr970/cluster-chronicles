# Kubernetes Concepts Applied to Cluster Chronicles

This guide maps Kubernetes concepts to your actual infrastructure components with real commands and scenarios.

---

## 1. Pods - Your Application Units

### In Your Stack:

**Application Namespace:**
- Backend Pod: Runs your Node.js diagnostic API
- Frontend Pods (×2): Serve your web interface

**Monitoring Namespace:**
- Prometheus Pod: Metrics collection
- Grafana Pod: Dashboards
- Alertmanager Pod: Alert routing

**Logging Namespace:**
- Elasticsearch Pods (×3): Log storage cluster
- Kibana Pod: Log visualization
- Fluent Bit Pods: Log collectors (one per node via DaemonSet)

**CI/CD Namespace:**
- Jenkins Pod: Build and deployment automation

### Real Commands You'll Use Daily:

```bash
# List all pods in your application namespace
kubectl get pods -n application

# Check if backend is running
kubectl get pod -l app=backend -n application

# View frontend pods with their IPs and node placement
kubectl get pods -l app=frontend -n application -o wide

# Get details about a specific pod (useful for troubleshooting)
kubectl describe pod backend-7d9f8c4b5-x7k2m -n application

# Check pod logs
kubectl logs backend-7d9f8c4b5-x7k2m -n application

# Follow logs in real-time
kubectl logs -f backend-7d9f8c4b5-x7k2m -n application

# Get logs from previous crashed container (debugging restarts)
kubectl logs backend-7d9f8c4b5-x7k2m -n application --previous

# For multi-container pods (if you add sidecars later)
kubectl logs prometheus-789abc123-def45 -n monitoring -c prometheus

# Execute commands inside a running pod
kubectl exec -it backend-7d9f8c4b5-x7k2m -n application -- /bin/sh
kubectl exec -it backend-7d9f8c4b5-x7k2m -n application -- curl localhost:3000/health

# Check resource usage of your pods
kubectl top pods -n application
kubectl top pods -n monitoring
kubectl top pods -n logging
```

### Real Scenario Example:

```bash
# Your backend pod is crashlooping after a deployment
# Step 1: Check pod status
kubectl get pods -n application
# Output: backend-7d9f8c4b5-x7k2m   0/1   CrashLoopBackOff   5   10m

# Step 2: Check recent logs
kubectl logs backend-7d9f8c4b5-x7k2m -n application --tail=50

# Step 3: Check previous container logs (before crash)
kubectl logs backend-7d9f8c4b5-x7k2m -n application --previous

# Step 4: Get detailed events
kubectl describe pod backend-7d9f8c4b5-x7k2m -n application
# Look at Events section for: ImagePullBackOff, OOMKilled, Liveness probe failed, etc.

# Step 5: If it's running but misbehaving, exec in and debug
kubectl exec -it backend-7d9f8c4b5-x7k2m -n application -- sh
> ps aux
> netstat -tlnp
> env | grep -i config
```

---

## 2. Deployments - Managing Your Applications

### In Your Stack:

Each of your services is managed by a Deployment:

**Application Namespace:**
- `deployment/backend` (1 replica)
- `deployment/frontend` (2 replicas for load balancing)

**Monitoring Namespace:**
- `deployment/prometheus` (1 replica)
- `deployment/grafana` (1 replica)
- `deployment/alertmanager` (1 replica)
- `daemonset/node-exporter` (not a Deployment - runs on all nodes)

**Logging Namespace:**
- `statefulset/elasticsearch` (3 replicas - not a Deployment, needs stable identity)
- `deployment/kibana` (1 replica)
- `daemonset/fluent-bit` (not a Deployment - runs on all nodes)

**CI/CD Namespace:**
- `deployment/jenkins` (1 replica)

### Real Commands You'll Use Daily:

```bash
# List all deployments
kubectl get deployments -n application
kubectl get deploy -n monitoring  # 'deploy' is short for 'deployments'

# Get deployment details with replica counts
kubectl get deploy -n application -o wide

# Scale your frontend (e.g., for higher load)
kubectl scale deployment frontend --replicas=3 -n application

# Scale back down
kubectl scale deployment frontend --replicas=2 -n application

# Check deployment status and readiness
kubectl rollout status deployment/backend -n application

# View deployment history (shows revisions)
kubectl rollout history deployment/backend -n application

# Roll back to previous version (if deployment went bad)
kubectl rollout undo deployment/backend -n application

# Roll back to specific revision
kubectl rollout history deployment/backend -n application  # see revision numbers
kubectl rollout undo deployment/backend --to-revision=3 -n application

# Restart all pods in a deployment (useful for config changes)
kubectl rollout restart deployment/backend -n application

# Update the image (your CI/CD pipeline will do this)
kubectl set image deployment/backend backend=192.168.56.125:5000/diagnostic_backend:abc123 -n application

# Edit deployment live (useful for quick fixes, but prefer YAML updates)
kubectl edit deployment backend -n application

# Check deployment details (strategy, selectors, resources)
kubectl describe deployment backend -n application
```

### Real Scenario Example - Deployment Update:

```bash
# Your Jenkins pipeline just built a new backend image: abc123
# Step 1: Update the deployment
kubectl set image deployment/backend \
  backend=192.168.56.125:5000/diagnostic_backend:abc123 \
  -n application

# Step 2: Watch the rollout happen
kubectl rollout status deployment/backend -n application
# Output: Waiting for deployment "backend" rollout to finish: 0 of 1 updated replicas...
#         Waiting for deployment "backend" rollout to finish: 1 old replicas pending termination...
#         deployment "backend" successfully rolled out

# Step 3: Verify new pods are running
kubectl get pods -n application -l app=backend

# If something goes wrong:
# Check events
kubectl get events -n application --sort-by=.lastTimestamp | tail -20

# Roll back immediately
kubectl rollout undo deployment/backend -n application

# Check rollout status
kubectl rollout status deployment/backend -n application
```

### Real Scenario Example - Resource Adjustment:

```bash
# Prometheus is OOMKilled, need to increase memory
# Option 1: Edit the YAML file and reapply
# Edit k8s/monitoring/prometheus-deployment.yaml
# Change memory limit from 2Gi to 4Gi
kubectl apply -f k8s/monitoring/prometheus-deployment.yaml

# Option 2: Quick patch (emergency fix)
kubectl patch deployment prometheus -n monitoring -p \
  '{"spec":{"template":{"spec":{"containers":[{"name":"prometheus","resources":{"limits":{"memory":"4Gi"}}}]}}}}'

# Watch it recreate the pod with new limits
kubectl get pods -n monitoring -w
```

---

## 3. Services - Internal Networking

### In Your Stack:

**Application Namespace:**
```yaml
service/backend (ClusterIP)      → backend pods :3000
service/frontend (ClusterIP)     → frontend pods :80
```

**Monitoring Namespace:**
```yaml
service/prometheus (ClusterIP + NodePort)    → prometheus pod :9090
service/grafana (ClusterIP + NodePort)       → grafana pod :3000
service/alertmanager (ClusterIP + NodePort)  → alertmanager pod :9093
```

**Logging Namespace:**
```yaml
service/elasticsearch (ClusterIP, Headless)  → elasticsearch pods :9200, :9300
service/kibana (ClusterIP + NodePort)        → kibana pod :5601
```

**CI/CD Namespace:**
```yaml
service/jenkins (ClusterIP + NodePort)       → jenkins pod :8080
```

### Real Commands You'll Use Daily:

```bash
# List all services
kubectl get services -n application
kubectl get svc -n monitoring  # 'svc' is short for 'services'

# Get service details including endpoints (actual pod IPs)
kubectl get svc backend -n application -o wide
kubectl describe svc backend -n application

# Check endpoints (which pods are behind the service)
kubectl get endpoints backend -n application
kubectl get ep backend -n application  # 'ep' is short for 'endpoints'

# Test service connectivity from within cluster
# Method 1: Create a test pod
kubectl run test-pod --image=curlimages/curl:latest -n application --rm -it -- sh
> curl http://backend:3000/health
> curl http://backend.application.svc.cluster.local:3000/health  # Full DNS name
> exit

# Method 2: Exec into an existing pod
kubectl exec -it frontend-abc123-xyz78 -n application -- sh
> wget -O- http://backend:3000/health
> exit

# Port-forward to access services from your laptop
kubectl port-forward svc/prometheus 9090:9090 -n monitoring
# Now open http://localhost:9090 in your browser

kubectl port-forward svc/grafana 3000:3000 -n monitoring
# Now open http://localhost:3000 in your browser

kubectl port-forward svc/elasticsearch 9200:9200 -n logging
curl http://localhost:9200/_cluster/health

# For services with NodePort, access via Minikube
minikube service grafana -n monitoring  # Opens in browser
minikube service prometheus -n monitoring
minikube service jenkins -n ci-cd

# Get the URL without opening
minikube service grafana -n monitoring --url
```

### Real Scenario Example - Debugging Service Connection:

```bash
# Your frontend can't reach the backend
# Step 1: Check if backend service exists
kubectl get svc backend -n application

# Step 2: Check if service has endpoints (pods)
kubectl get endpoints backend -n application
# If empty, your selector doesn't match any pods!

# Step 3: Compare service selector with pod labels
kubectl get svc backend -n application -o jsonpath='{.spec.selector}'
# Output: {"app":"backend"}

kubectl get pods -n application --show-labels | grep backend
# Check if pod has label "app=backend"

# Step 4: Test connectivity from frontend pod
kubectl exec -it $(kubectl get pod -l app=frontend -n application -o jsonpath='{.items[0].metadata.name}') -n application -- sh
> nslookup backend  # DNS resolution
> ping backend      # Network connectivity
> curl http://backend:3000/health  # HTTP connectivity
> exit

# Step 5: Check if backend pods are ready
kubectl get pods -l app=backend -n application
# Look for: READY 1/1 (not 0/1)

# Step 6: Check service port mapping
kubectl describe svc backend -n application
# Verify: Port: 3000  TargetPort: 3000
```

---

## 4. Ingress - External Access

### In Your Stack:

**Application Namespace:**
```yaml
ingress/frontend-ingress
  Host: app.local (or your domain)
  Path: /    → service/frontend:80
  Path: /api → service/backend:3000  (optional)
```

### Real Commands You'll Use Daily:

```bash
# Enable Ingress controller in Minikube (one-time setup)
minikube addons enable ingress

# List ingresses
kubectl get ingress -n application
kubectl get ing -n application  # 'ing' is short

# Get detailed ingress info (shows host, paths, backend services)
kubectl describe ingress frontend-ingress -n application

# Check ingress controller logs (when things don't work)
kubectl get pods -n ingress-nginx
kubectl logs -n ingress-nginx $(kubectl get pods -n ingress-nginx -l app.kubernetes.io/component=controller -o jsonpath='{.items[0].metadata.name}')

# Get Minikube IP for testing
minikube ip
# Example output: 192.168.49.2

# Add to /etc/hosts for testing
echo "$(minikube ip) app.local" | sudo tee -a /etc/hosts

# Test ingress access
curl http://app.local/
curl http://app.local/api/health

# For HTTPS, check certificate
curl -k https://app.local/  # -k to skip cert verification during testing
```

### Real Scenario Example - Setting Up External Access:

```bash
# Step 1: Create ingress (already in your YAML)
kubectl apply -f k8s/application/frontend-ingress.yaml

# Step 2: Wait for ingress to get an address
kubectl get ingress frontend-ingress -n application -w
# Wait until ADDRESS column shows IP

# Step 3: Add to /etc/hosts
MINIKUBE_IP=$(minikube ip)
echo "$MINIKUBE_IP app.local" | sudo tee -a /etc/hosts

# Step 4: Test access
curl http://app.local/
# Should return your frontend HTML

# Step 5: Check if backend is accessible via ingress
curl http://app.local/api/health
# If you configured /api path to backend

# Troubleshooting:
# If 404 or 503, check backend service
kubectl get svc frontend -n application
kubectl get endpoints frontend -n application

# Check ingress events
kubectl describe ingress frontend-ingress -n application

# Check ingress controller logs
kubectl logs -n ingress-nginx -l app.kubernetes.io/component=controller --tail=50
```

---

## 5. ConfigMaps & Secrets - Configuration

### In Your Stack:

**Application Namespace:**
```yaml
configmap/backend-config           # API URLs, feature flags
configmap/frontend-config          # Backend URL, settings
secret/backend-secrets             # DB passwords, API keys (if any)
```

**Monitoring Namespace:**
```yaml
configmap/prometheus-config        # prometheus.yml (scrape configs)
configmap/prometheus-rules         # Alert rules
configmap/grafana-datasources      # Prometheus datasource config
configmap/grafana-dashboards       # Dashboard JSON files
secret/alertmanager-secret         # SMTP password
configmap/alertmanager-config      # alertmanager.yml
```

**Logging Namespace:**
```yaml
configmap/elasticsearch-config     # elasticsearch.yml
configmap/fluent-bit-config        # Parsers and outputs
configmap/kibana-config            # kibana.yml
```

**CI/CD Namespace:**
```yaml
secret/jenkins-admin-password      # Jenkins admin credentials
configmap/jenkins-config           # Jenkins configuration
secret/docker-registry-creds       # For pulling images
```

### Real Commands You'll Use Daily:

```bash
# List ConfigMaps and Secrets
kubectl get configmaps -n monitoring
kubectl get cm -n monitoring  # 'cm' is short
kubectl get secrets -n monitoring

# View ConfigMap contents
kubectl get configmap prometheus-config -n monitoring -o yaml
kubectl describe configmap prometheus-config -n monitoring

# View specific key in ConfigMap
kubectl get configmap prometheus-config -n monitoring -o jsonpath='{.data.prometheus\.yml}'

# View Secret (base64 encoded)
kubectl get secret alertmanager-secret -n monitoring -o yaml
kubectl get secret alertmanager-secret -n monitoring -o jsonpath='{.data.smtp-password}' | base64 -d

# Create ConfigMap from file (useful for updates)
kubectl create configmap prometheus-config \
  --from-file=prometheus.yml=k8s/monitoring/prometheus-config.yaml \
  -n monitoring \
  --dry-run=client -o yaml | kubectl apply -f -

# Create Secret from literal
kubectl create secret generic alertmanager-secret \
  --from-literal=smtp-password='yourpassword' \
  -n monitoring

# Create Secret from file
kubectl create secret generic grafana-admin \
  --from-file=admin-password=./admin-password.txt \
  -n monitoring

# Update ConfigMap (edit directly)
kubectl edit configmap prometheus-config -n monitoring

# After updating ConfigMap/Secret, restart deployment to pick up changes
kubectl rollout restart deployment prometheus -n monitoring
kubectl rollout restart deployment alertmanager -n monitoring
```

### Real Scenario Example - Update Prometheus Config:

```bash
# You need to add a new scrape target to Prometheus
# Step 1: Edit the ConfigMap YAML file locally
vim k8s/monitoring/prometheus-config.yaml
# Add new scrape_config for your backend metrics

# Step 2: Apply the updated ConfigMap
kubectl apply -f k8s/monitoring/prometheus-config.yaml

# Step 3: Restart Prometheus to reload config
kubectl rollout restart deployment prometheus -n monitoring

# Step 4: Verify new config is loaded
kubectl exec -it $(kubectl get pod -l app=prometheus -n monitoring -o jsonpath='{.items[0].metadata.name}') -n monitoring -- sh
> wget -O- localhost:9090/api/v1/targets | grep backend
> exit

# Or port-forward and check in browser
kubectl port-forward svc/prometheus 9090:9090 -n monitoring
# Open http://localhost:9090/targets
```

### Real Scenario Example - Update Alertmanager SMTP Password:

```bash
# Your SMTP password changed, need to update Secret
# Step 1: Delete old secret
kubectl delete secret alertmanager-secret -n monitoring

# Step 2: Create new secret with updated password
kubectl create secret generic alertmanager-secret \
  --from-literal=smtp-password='new-password-here' \
  -n monitoring

# Step 3: Restart Alertmanager to use new secret
kubectl rollout restart deployment alertmanager -n monitoring

# Step 4: Test by triggering an alert
kubectl port-forward svc/alertmanager 9093:9093 -n monitoring
# Open http://localhost:9093 and check alerts
```

---

## 6. PV & PVC - Persistent Storage

### In Your Stack:

**CI/CD Namespace:**
```yaml
pv/jenkins-pv                     # 10Gi storage for Jenkins
pvc/jenkins-pvc → jenkins-pv      # Claim bound to PV
deployment/jenkins mounts jenkins-pvc at /var/jenkins_home
```

**Monitoring Namespace:**
```yaml
pv/prometheus-pv                  # 10Gi storage for metrics
pvc/prometheus-pvc → prometheus-pv
deployment/prometheus mounts at /prometheus

pv/grafana-pv                     # 5Gi storage for dashboards
pvc/grafana-pvc → grafana-pv
deployment/grafana mounts at /var/lib/grafana
```

**Logging Namespace:**
```yaml
statefulset/elasticsearch uses volumeClaimTemplates
pvc/es-data-elasticsearch-0       # 10Gi for first ES node
pvc/es-data-elasticsearch-1       # 10Gi for second ES node
pvc/es-data-elasticsearch-2       # 10Gi for third ES node
```

### Real Commands You'll Use Daily:

```bash
# List PVs (cluster-wide resource)
kubectl get pv
kubectl get persistentvolumes

# List PVCs per namespace
kubectl get pvc -n ci-cd
kubectl get pvc -n monitoring
kubectl get pvc -n logging
kubectl get persistentvolumeclaims -n logging  # Full name

# Check PVC status (should be "Bound")
kubectl get pvc -n ci-cd
# NAME          STATUS   VOLUME        CAPACITY   ACCESS MODES
# jenkins-pvc   Bound    jenkins-pv    10Gi       RWO

# Describe PVC to see which PV it's bound to
kubectl describe pvc jenkins-pvc -n ci-cd

# Describe PV to see usage
kubectl describe pv jenkins-pv

# Check which pod is using a PVC
kubectl get pods -n ci-cd -o json | jq '.items[] | select(.spec.volumes[]?.persistentVolumeClaim.claimName=="jenkins-pvc") | .metadata.name'

# Check storage usage inside pod
kubectl exec -it jenkins-abc123-xyz78 -n ci-cd -- df -h /var/jenkins_home

# For StatefulSet (Elasticsearch), each pod gets its own PVC
kubectl get pvc -n logging -l app=elasticsearch
```

### Real Scenario Example - Jenkins Storage Full:

```bash
# Step 1: Check PVC size
kubectl get pvc jenkins-pvc -n ci-cd
# Shows: 10Gi capacity

# Step 2: Check actual usage inside pod
kubectl exec -it $(kubectl get pod -l app=jenkins -n ci-cd -o jsonpath='{.items[0].metadata.name}') -n ci-cd -- df -h /var/jenkins_home
# Output: /var/jenkins_home  10G  9.8G  200M  99% /var/jenkins_home

# Step 3: Clean up old builds (exec into Jenkins)
kubectl exec -it $(kubectl get pod -l app=jenkins -n ci-cd -o jsonpath='{.items[0].metadata.name}') -n ci-cd -- sh
> du -sh /var/jenkins_home/jobs/*/builds
> rm -rf /var/jenkins_home/jobs/old-job/builds/*
> exit

# Step 4: If you need to expand (depends on storage class)
# Edit PVC and increase size (if storage class supports expansion)
kubectl edit pvc jenkins-pvc -n ci-cd
# Change: storage: 10Gi → storage: 20Gi

# Step 5: Restart pod to trigger expansion
kubectl rollout restart deployment jenkins -n ci-cd
```

### Real Scenario Example - Elasticsearch Data Persistence:

```bash
# Check all Elasticsearch PVCs
kubectl get pvc -n logging -l app=elasticsearch

# Verify each ES pod has its own storage
kubectl get pods -n logging -l app=elasticsearch -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.spec.volumes[?(@.persistentVolumeClaim)].persistentVolumeClaim.claimName}{"\n"}{end}'

# Check ES data directory size
kubectl exec -it elasticsearch-0 -n logging -- df -h /usr/share/elasticsearch/data

# If you delete a pod, data persists (StatefulSet behavior)
kubectl delete pod elasticsearch-0 -n logging
# Watch it come back with same PVC
kubectl get pod elasticsearch-0 -n logging -w

# Check data is still there
kubectl exec -it elasticsearch-0 -n logging -- ls -lh /usr/share/elasticsearch/data/nodes
```

---

## 7. Namespaces - Resource Organization

### In Your Stack:

```
cluster-chronicles/
├── application    # Frontend + Backend
├── ci-cd          # Jenkins + Registry (optional)
├── monitoring     # Prometheus + Grafana + Alertmanager + Node Exporter
└── logging        # Elasticsearch + Kibana + Fluent Bit
```

### Real Commands You'll Use Daily:

```bash
# Create namespaces (one-time during setup)
kubectl create namespace application
kubectl create namespace ci-cd
kubectl create namespace monitoring
kubectl create namespace logging
# Or apply from YAML
kubectl apply -f k8s/namespaces/

# List all namespaces
kubectl get namespaces
kubectl get ns  # Short form

# Set default namespace (avoid typing -n constantly)
kubectl config set-context --current --namespace=application
# Now all commands default to 'application' namespace

# View current namespace
kubectl config view --minify | grep namespace:

# Switch back to another namespace
kubectl config set-context --current --namespace=monitoring

# Get resources across ALL namespaces
kubectl get pods --all-namespaces
kubectl get pods -A  # Short form

kubectl get services --all-namespaces
kubectl get deployments --all-namespaces

# Filter by label across all namespaces
kubectl get pods -A -l app=prometheus

# Delete a namespace (cascades to all resources in it - BE CAREFUL!)
kubectl delete namespace old-namespace
```

### Real Scenario Example - Organized Troubleshooting:

```bash
# You're troubleshooting a complete system issue
# Quick overview of ALL components

# Step 1: Check pod health across all namespaces
kubectl get pods -A
# Look for: CrashLoopBackOff, Error, ImagePullBackOff, Pending

# Step 2: Check services in each namespace
kubectl get svc -n application
kubectl get svc -n monitoring
kubectl get svc -n logging
kubectl get svc -n ci-cd

# Step 3: Check recent events in each namespace
kubectl get events -n application --sort-by=.lastTimestamp | tail -10
kubectl get events -n monitoring --sort-by=.lastTimestamp | tail -10
kubectl get events -n logging --sort-by=.lastTimestamp | tail -10

# Step 4: Focus on specific namespace for deep dive
kubectl config set-context --current --namespace=logging
kubectl get pods
kubectl logs elasticsearch-0
kubectl describe pod elasticsearch-0
```

---

## 8. Labels & Selectors - Resource Queries

### In Your Stack:

**Standard Labels You'll Use:**
```yaml
app: backend | frontend | prometheus | grafana | elasticsearch | kibana | jenkins
component: api | web | metrics | logs | ci
tier: frontend | backend
environment: dev | staging | prod  # (if you expand later)
version: v1.0.0 | abc123  # Git commit or version
```

### Real Commands You'll Use Daily:

```bash
# Get all pods with specific app label
kubectl get pods -l app=backend -n application
kubectl get pods -l app=frontend -n application
kubectl get pods -l app=prometheus -n monitoring

# Combine multiple labels (AND)
kubectl get pods -l app=backend,tier=backend -n application

# Multiple label values (OR) - use 'in'
kubectl get pods -l 'app in (frontend,backend)' -n application

# Exclude labels
kubectl get pods -l 'app!=elasticsearch' -n logging

# Show labels on output
kubectl get pods -n application --show-labels
kubectl get pods -n monitoring -L app,version  # Show specific labels as columns

# Get all resources with a label
kubectl get all -l app=prometheus -n monitoring
# Returns: pods, services, deployments, replicasets

# Label existing resource
kubectl label pod backend-abc123-xyz78 version=v1.2.3 -n application

# Update label (overwrite)
kubectl label pod backend-abc123-xyz78 version=v1.2.4 --overwrite -n application

# Remove label
kubectl label pod backend-abc123-xyz78 version- -n application

# Find pods without specific label
kubectl get pods -n application --selector='!version'
```

### Real Scenario Example - Jenkins Pipeline Querying:

```bash
# In your Jenkins pipeline, you want to check deployment status
# Query pods by label to see if new version is running

# After kubectl set image, check for new pods
NEW_VERSION="abc123"
kubectl get pods -n application -l app=backend,version=$NEW_VERSION

# Check if all frontend pods are ready
kubectl get pods -n application -l app=frontend -o jsonpath='{.items[*].status.containerStatuses[*].ready}'
# Output: true true (both frontend pods ready)

# Get count of ready backend pods
kubectl get pods -n application -l app=backend -o json | jq '[.items[].status.containerStatuses[].ready] | map(select(. == true)) | length'

# Update labels after successful deployment
kubectl label pods -n application -l app=backend version=$NEW_VERSION --overwrite
```

### Real Scenario Example - Debugging by Component:

```bash
# Find all monitoring components
kubectl get all -n monitoring -l component=metrics

# Find all log-related components
kubectl get all -n logging -l component=logs

# Check all resources for backend tier
kubectl get all -n application -l tier=backend

# Wide view with labels
kubectl get pods -n application -o custom-columns=\
NAME:.metadata.name,\
STATUS:.status.phase,\
APP:.metadata.labels.app,\
VERSION:.metadata.labels.version
```

---

## 9. RBAC - Access Control for Jenkins

### In Your Stack:

**CI/CD Namespace:**
```yaml
serviceaccount/jenkins-sa                    # Jenkins identity
role/jenkins-deployer (in 'application')     # Permissions to deploy apps
rolebinding/jenkins-deployer-binding         # Links SA → Role
```

**Permissions Jenkins Needs:**
- In `application` namespace: `get`, `list`, `update`, `patch` on `deployments`
- In `application` namespace: `get`, `list` on `pods`, `services` (for verification)

### Real Commands You'll Use Daily:

```bash
# List service accounts
kubectl get serviceaccounts -n ci-cd
kubectl get sa -n ci-cd  # Short form

# Describe service account (shows associated secrets)
kubectl describe sa jenkins-sa -n ci-cd

# List roles in a namespace
kubectl get roles -n application
kubectl get role jenkins-deployer -n application -o yaml

# List role bindings
kubectl get rolebindings -n application
kubectl describe rolebinding jenkins-deployer-binding -n application

# Check what a service account can do (requires kubectl-who-can plugin or manual check)
kubectl auth can-i update deployments --as=system:serviceaccount:ci-cd:jenkins-sa -n application
# Output: yes or no

kubectl auth can-i delete deployments --as=system:serviceaccount:ci-cd:jenkins-sa -n application
# Output: no (jenkins shouldn't be able to delete)

# Get token for service account (for kubeconfig in Jenkins)
kubectl get secret -n ci-cd
kubectl get secret jenkins-sa-token-xyz123 -n ci-cd -o jsonpath='{.data.token}' | base64 -d

# Create kubeconfig for Jenkins
kubectl config view --raw --minify --flatten -o json | \
  jq '.users[0].user = {"token": "'$(kubectl get secret jenkins-sa-token-xyz123 -n ci-cd -o jsonpath='{.data.token}' | base64 -d)'"}' | \
  kubectl apply -f -
```

### Real Scenario Example - Jenkins Deploy Permissions:

```bash
# Jenkins needs to update deployments in 'application' namespace
# This is already set up via:
# 1. ServiceAccount created: jenkins-sa in ci-cd namespace
# 2. Role created: jenkins-deployer in application namespace
#    Allows: update deployments, get/list pods/services
# 3. RoleBinding created: links jenkins-sa to jenkins-deployer

# Test Jenkins permissions from Jenkins pod
kubectl exec -it $(kubectl get pod -l app=jenkins -n ci-cd -o jsonpath='{.items[0].metadata.name}') -n ci-cd -- sh

# Inside Jenkins pod, kubectl is configured to use jenkins-sa
> kubectl get deployments -n application
# Should work: YES

> kubectl scale deployment frontend --replicas=3 -n application
# Should work: YES (can update deployments)

> kubectl delete deployment backend -n application
# Should fail: NO (no delete permission)

> kubectl get pods -n monitoring
# Should fail: NO (jenkins-deployer role is only in 'application' namespace)

> exit
```

### Real Scenario Example - Debugging Permission Issues:

```bash
# Jenkins pipeline fails with "forbidden" error
# Step 1: Check if service account exists
kubectl get sa jenkins-sa -n ci-cd

# Step 2: Check if role exists
kubectl get role jenkins-deployer -n application

# Step 3: Check if binding exists
kubectl get rolebinding jenkins-deployer-binding -n application

# Step 4: Verify binding links correct SA to role
kubectl describe rolebinding jenkins-deployer-binding -n application
# Check: Subjects: serviceaccount:ci-cd:jenkins-sa
#        Role:     jenkins-deployer

# Step 5: Check role permissions
kubectl get role jenkins-deployer -n application -o yaml
# Verify: apiGroups: ["apps"]
#         resources: ["deployments"]
#         verbs: ["get", "list", "update", "patch"]

# Step 6: Test specific permission
kubectl auth can-i update deployments \
  --as=system:serviceaccount:ci-cd:jenkins-sa \
  -n application

# If permission missing, update role
kubectl edit role jenkins-deployer -n application
# Add missing verbs or resources
```

---

## 10. DaemonSets - Per-Node Agents

### In Your Stack:

**Monitoring Namespace:**
```yaml
daemonset/node-exporter    # Exports system metrics from each node
```

**Logging Namespace:**
```yaml
daemonset/fluent-bit       # Collects logs from each node
```

### Real Commands You'll Use Daily:

```bash
# List DaemonSets
kubectl get daemonsets -n monitoring
kubectl get ds -n monitoring  # Short form

kubectl get daemonsets -n logging
kubectl get ds -n logging

# Check DaemonSet status
kubectl get ds node-exporter -n monitoring
# Shows: DESIRED, CURRENT, READY, UP-TO-DATE, AVAILABLE, NODE SELECTOR

# Describe DaemonSet
kubectl describe ds fluent-bit -n logging

# Get pods managed by DaemonSet
kubectl get pods -n logging -l app=fluent-bit
kubectl get pods -n monitoring -l app=node-exporter

# On single-node Minikube, you'll see 1 pod per DaemonSet
# On multi-node cluster, you'd see one pod per node

# Check which node each DaemonSet pod is on
kubectl get pods -n logging -l app=fluent-bit -o wide
# NODE column shows which node it's running on

# Update DaemonSet (e.g., new Fluent Bit version)
kubectl set image daemonset/fluent-bit fluent-bit=fluent/fluent-bit:2.1 -n logging

# Check rollout status
kubectl rollout status daemonset/fluent-bit -n logging

# Logs from DaemonSet pod (useful for debugging log collection)
kubectl logs -n logging -l app=fluent-bit --tail=50
```

### Real Scenario Example - Fluent Bit Not Collecting Logs:

```bash
# Step 1: Check DaemonSet status
kubectl get ds fluent-bit -n logging
# Verify: DESIRED = READY = 1 (on single-node Minikube)

# Step 2: Check pod status
kubectl get pods -n logging -l app=fluent-bit
# Should be: Running

# Step 3: Check logs for errors
kubectl logs -n logging -l app=fluent-bit --tail=100
# Look for: connection errors to Elasticsearch, parse errors, permission issues

# Step 4: Exec into Fluent Bit pod to debug
kubectl exec -it $(kubectl get pod -n logging -l app=fluent-bit -o jsonpath='{.items[0].metadata.name}') -n logging -- sh
> ls -la /var/log  # Check if host logs are mounted
> ls -la /var/lib/docker/containers  # Check if container logs are accessible
> cat /fluent-bit/etc/fluent-bit.conf  # Check configuration
> exit

# Step 5: Check if Fluent Bit can reach Elasticsearch
kubectl exec -it $(kubectl get pod -n logging -l app=fluent-bit -o jsonpath='{.items[0].metadata.name}') -n logging -- sh
> wget -O- http://elasticsearch:9200
> exit

# Step 6: Check DaemonSet volumes (should mount /var/log and container logs)
kubectl describe ds fluent-bit -n logging | grep -A 10 Volumes
```

### Real Scenario Example - Node Exporter Metrics:

```bash
# Check if node-exporter is exposing metrics
# Step 1: Get node-exporter pod
kubectl get pods -n monitoring -l app=node-exporter

# Step 2: Port-forward to access metrics locally
kubectl port-forward -n monitoring $(kubectl get pod -n monitoring -l app=node-exporter -o jsonpath='{.items[0].metadata.name}') 9100:9100

# Step 3: Query metrics
curl http://localhost:9100/metrics | grep node_cpu

# Step 4: Verify Prometheus is scraping node-exporter
kubectl port-forward svc/prometheus 9090:9090 -n monitoring
# Open http://localhost:9090/targets
# Look for: node-exporter target with UP status
```

---

## 11. StatefulSets - Elasticsearch Cluster

### In Your Stack:

**Logging Namespace:**
```yaml
statefulset/elasticsearch (3 replicas)
  └── elasticsearch-0 (pvc: es-data-elasticsearch-0)
  └── elasticsearch-1 (pvc: es-data-elasticsearch-1)
  └── elasticsearch-2 (pvc: es-data-elasticsearch-2)

service/elasticsearch (Headless)
  └── DNS: elasticsearch-0.elasticsearch.logging.svc.cluster.local
  └── DNS: elasticsearch-1.elasticsearch.logging.svc.cluster.local
  └── DNS: elasticsearch-2.elasticsearch.logging.svc.cluster.local
```

### Real Commands You'll Use Daily:

```bash
# List StatefulSets
kubectl get statefulsets -n logging
kubectl get sts -n logging  # Short form

# Get StatefulSet pods (note predictable names)
kubectl get pods -n logging -l app=elasticsearch
# Output: elasticsearch-0, elasticsearch-1, elasticsearch-2

# Check StatefulSet status
kubectl get sts elasticsearch -n logging
# Shows: READY 3/3

# Describe StatefulSet
kubectl describe sts elasticsearch -n logging

# Scale StatefulSet (add/remove nodes)
kubectl scale statefulset elasticsearch --replicas=5 -n logging
# Scales up: creates elasticsearch-3, elasticsearch-4 (with new PVCs)

kubectl scale statefulset elasticsearch --replicas=3 -n logging
# Scales down: deletes elasticsearch-4, elasticsearch-3 (PVCs persist!)

# Check PVCs for StatefulSet
kubectl get pvc -n logging -l app=elasticsearch

# Delete a pod (it will be recreated with same name and PVC)
kubectl delete pod elasticsearch-0 -n logging
# Watch it come back
kubectl get pods -n logging -l app=elasticsearch -w

# Update StatefulSet (e.g., new ES version)
kubectl edit sts elasticsearch -n logging
# Change image version, save

# Watch rolling update (goes pod by pod in reverse order)
kubectl get pods -n logging -l app=elasticsearch -w
```

### Real Scenario Example - Elasticsearch Cluster Health:

```bash
# Check ES cluster status from outside
kubectl port-forward svc/elasticsearch 9200:9200 -n logging
curl http://localhost:9200/_cluster/health?pretty

# Or from within cluster
kubectl run test-pod --image=curlimages/curl:latest -n logging --rm -it -- sh
> curl http://elasticsearch:9200/_cluster/health?pretty
> exit

# Check each ES node individually using stable DNS
kubectl run test-pod --image=curlimages/curl:latest -n logging --rm -it -- sh
> curl http://elasticsearch-0.elasticsearch.logging.svc.cluster.local:9200
> curl http://elasticsearch-1.elasticsearch.logging.svc.cluster.local:9200
> curl http://elasticsearch-2.elasticsearch.logging.svc.cluster.local:9200
> exit

# Check which node is master
curl -s http://localhost:9200/_cat/master?v
# Or
kubectl exec -it elasticsearch-0 -n logging -- curl -s localhost:9200/_cat/master

# Check ES nodes in cluster
curl -s http://localhost:9200/_cat/nodes?v
kubectl exec -it elasticsearch-0 -n logging -- curl -s localhost:9200/_cat/nodes?v

# Check shard allocation
curl -s http://localhost:9200/_cat/shards?v
```

### Real Scenario Example - Elasticsearch Pod Restart:

```bash
# One ES pod is misbehaving, need to restart
# Step 1: Check current cluster health
kubectl exec -it elasticsearch-0 -n logging -- curl -s localhost:9200/_cluster/health
# Note: status should be "green"

# Step 2: Delete the problematic pod (e.g., elasticsearch-2)
kubectl delete pod elasticsearch-2 -n logging

# Step 3: Watch it recreate with same identity
kubectl get pods -n logging -l app=elasticsearch -w

# Step 4: Wait for it to rejoin cluster
kubectl exec -it elasticsearch-0 -n logging -- curl -s localhost:9200/_cat/nodes?v
# Should show all 3 nodes

# Step 5: Verify cluster health returns to green
kubectl exec -it elasticsearch-0 -n logging -- curl -s localhost:9200/_cluster/health | jq '.status'
# Output: "green"

# Step 6: Check logs for any issues
kubectl logs elasticsearch-2 -n logging --tail=100
```

---

## Complete Troubleshooting Workflow

Here's your daily troubleshooting command sequence:

```bash
# 1. Quick Health Check (run this every morning or after changes)
echo "=== CLUSTER OVERVIEW ===" && \
kubectl get nodes && \
echo -e "\n=== PODS (all namespaces) ===" && \
kubectl get pods -A | grep -v Running | grep -v Completed && \
echo -e "\n=== SERVICES ===" && \
kubectl get svc -A && \
echo -e "\n=== PVC STATUS ===" && \
kubectl get pvc -A

# 2. Component-Specific Health
# Application
kubectl get all -n application
kubectl get pods -n application -o wide
curl $(minikube service frontend -n application --url)

# Monitoring
kubectl get pods -n monitoring
kubectl port-forward svc/prometheus 9090:9090 -n monitoring &
kubectl port-forward svc/grafana 3000:3000 -n monitoring &
# Check http://localhost:9090/targets and http://localhost:3000

# Logging
kubectl get pods -n logging
kubectl exec -it elasticsearch-0 -n logging -- curl -s localhost:9200/_cluster/health

# CI/CD
kubectl get pods -n ci-cd
minikube service jenkins -n ci-cd

# 3. Deep Dive on Failing Pod
POD_NAME="backend-abc123-xyz"
NAMESPACE="application"

kubectl describe pod $POD_NAME -n $NAMESPACE
kubectl logs $POD_NAME -n $NAMESPACE --tail=100
kubectl logs $POD_NAME -n $NAMESPACE --previous  # If crashlooping
kubectl get events -n $NAMESPACE --sort-by=.lastTimestamp | tail -20

# 4. Network Debugging
kubectl run netshoot --image=nicolaka/netshoot -n application --rm -it -- bash
> nslookup backend
> curl http://backend:3000/health
> ping backend
> traceroute backend
> exit
```

---

## Jenkins Pipeline Integration

Your updated Jenkinsfile will use these commands:

```groovy
stage('Deploy to Kubernetes') {
    steps {
        script {
            // Update backend deployment
            sh """
                kubectl set image deployment/backend \
                  backend=${BACKEND_IMAGE}:${GIT_COMMIT_SHORT} \
                  -n application
                
                kubectl rollout status deployment/backend -n application --timeout=5m
            """
            
            // Update frontend deployment
            sh """
                kubectl set image deployment/frontend \
                  frontend=${FRONTEND_IMAGE}:${GIT_COMMIT_SHORT} \
                  -n application
                
                kubectl rollout status deployment/frontend -n application --timeout=5m
            """
            
            // Verify health
            sh """
                kubectl get pods -n application -l app=backend
                kubectl get pods -n application -l app=frontend
                
                # Wait for endpoints to be ready
                kubectl wait --for=condition=ready pod -l app=backend -n application --timeout=2m
                kubectl wait --for=condition=ready pod -l app=frontend -n application --timeout=2m
            """
        }
    }
}

stage('Verify Deployment') {
    steps {
        script {
            sh """
                # Check if new version is running
                kubectl get pods -n application -l app=backend -o jsonpath='{.items[0].spec.containers[0].image}'
                
                # Test health endpoint
                kubectl exec -n application \$(kubectl get pod -l app=backend -n application -o jsonpath='{.items[0].metadata.name}') -- curl -f http://localhost:3000/health
            """
        }
    }
}
```

---

This guide maps every Kubernetes concept to your actual infrastructure. Keep it handy and reference the specific commands as you work through your migration!
