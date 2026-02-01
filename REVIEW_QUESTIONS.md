# Cluster Chronicles - Review Questions & Answers

## 1. Kubernetes Architecture Components

### Q: Describe the roles of API server, etcd, controller manager, scheduler, and kubelet.

**Answer:**
- **API Server**: Central management hub that processes all REST requests and updates etcd
- **etcd**: Distributed key-value store that holds all cluster data (configs, state, metadata)
- **Controller Manager**: Runs control loops that watch cluster state and make changes to reach desired state
- **Scheduler**: Assigns newly created pods to nodes based on resource requirements and constraints
- **Kubelet**: Agent on each node that ensures containers are running in pods

**Test Command:**
```bash
kubectl get componentstatuses
kubectl get nodes -o wide
```

**Expected Result:** All components healthy, nodes show Ready status.

---

## 2. Kubernetes vs VM-Based Deployments

### Q: Benefits and drawbacks of Kubernetes over traditional VM-based deployments?

**Answer:**

**Benefits:**
- Faster deployment (seconds vs minutes)
- Better resource utilization (shared OS kernel)
- Auto-scaling and self-healing
- Declarative configuration
- Built-in service discovery and load balancing

**Drawbacks:**
- Steeper learning curve
- Additional complexity
- Overhead of managing cluster
- Not suitable for all workloads
- Security concerns (shared kernel)

---

## 3. Namespaces Purpose

### Q: Explain the purpose and benefits of using namespaces.

**Answer:**
Namespaces provide logical isolation within a cluster for multi-tenancy, resource organization, and access control.

**Benefits:**
- Resource segregation (dev/staging/prod)
- RBAC boundaries
- Resource quotas per namespace
- DNS scoping
- Easier management

**Test Command:**
```bash
kubectl get namespaces
kubectl get all -n application
```

**Expected Result:**
```
NAME          STATUS   AGE
application   Active   1d
ci-cd         Active   1d
monitoring    Active   1d
logging       Active   1d
```

---

## 4. Deployment vs StatefulSet

### Q: Difference between Deployment and StatefulSet?

**Answer:**

**Deployment:**
- For stateless applications
- Pods are interchangeable
- Random pod names
- Use for: frontend, backend APIs

**StatefulSet:**
- For stateful applications
- Stable pod identity
- Ordered pod names (elasticsearch-0, elasticsearch-1)
- Use for: databases, Elasticsearch

**Test Command:**
```bash
kubectl get deployments -n application
kubectl get statefulsets -n logging
```

---

## 5. Kubernetes Networking Model

### Q: Describe Kubernetes networking model.

**Answer:**
Kubernetes uses a flat network where every pod gets its own IP and can communicate with any other pod without NAT.

**Key Principles:**
- Pods on same node: communicate via localhost
- Pods on different nodes: communicate via overlay network (CNI)
- Services provide stable endpoints
- DNS for service discovery

---

## 6. kube-proxy Purpose

### Q: Explain kube-proxy and service load balancing.

**Answer:**
kube-proxy is a network proxy running on each node that maintains network rules for Service load balancing using iptables/IPVS.

---

## 7. Kubernetes Operators

### Q: Explain Kubernetes Operators.

**Answer:**
Operators are custom controllers that extend Kubernetes to automate complex application management using Custom Resource Definitions (CRDs). They encode operational knowledge for backup, upgrade, scaling.

---

## 8. Minikube Limitations

### Q: Limitations of Minikube vs production cluster?

**Answer:**

**Limitations:**
- Single-node
- No real LoadBalancer (uses NodePort)
- Limited resources
- No cloud provider integrations
- No cluster autoscaling

**Test Command:**
```bash
kubectl get nodes
```

**Expected Result:** Single node named "minikube".

---

## 9. Kubernetes Probes

### Q: Explain readiness, liveness, and startup probes.

**Answer:**

- **Liveness**: Checks if container is alive, restarts if fails
- **Readiness**: Checks if ready to accept traffic, removes from endpoints if fails
- **Startup**: Checks if application has started, disables other probes until success

**Test Command:**
```bash
kubectl describe pod <backend-pod> -n application | grep -A5 Liveness
```

---

## 10. Resource Requests and Limits

### Q: What happens if pod exceeds memory limit?

**Answer:**
- **Requests**: Guaranteed resources for scheduling
- **Limits**: Maximum resources pod can use
- **If memory exceeded**: Pod is OOMKilled and restarted
- **If CPU exceeded**: Pod is throttled, not killed

**Test Command:**
```bash
kubectl describe pod <pod-name> -n application | grep -A10 "Limits\|Requests"
kubectl top pods -n application
```

---

## 11. Init Containers

### Q: Purpose of init containers and example?

**Answer:**
Init containers run and complete before app containers start.

**Our Example:**
- install-docker-cli: Copies docker binary
- install-plugins: Installs Jenkins plugins
- fix-permissions: Sets correct ownership

**Test Command:**
```bash
kubectl describe pod <jenkins-pod> -n ci-cd | grep -A20 "Init Containers"
```

---

## 12. Application Deployment

### Q: Are backend and frontend deployments created?
### Q: Application manifests are successfully applied and deployed
### Q: Upon startup, backend has 1 replica and frontend 2 replicas

**Answer:** Yes, backend has 1 replica, frontend has 2 replicas.

**Test Command:**
```bash
kubectl get deployments -n application
kubectl get pods -n application
```

**Expected Result:**
```
NAME       READY   UP-TO-DATE   AVAILABLE
backend    1/1     1            1
frontend   2/2     2            2
```

---

## 13. Services and Ingress

### Q: Are services and ingress configured?

**Answer:**
- Services: ClusterIP for internal communication
- Ingress: HTTP routing for external access (app.local)

**Test Command:**
```bash
kubectl get svc -n application
kubectl get ingress -n application
kubectl port-forward -n application svc/backend 5000:5000
```

---

## 14. Troubleshooting Deployments

### Q: How to troubleshoot deployment issues?

**Answer:**

**Common Commands:**
```bash
kubectl get pods -n <namespace> # Shows current status of pods.
kubectl describe pod <pod-name> -n <namespace> # Check events for errors
kubectl logs <pod-name> -n <namespace> # Check logs
kubectl exec -it <pod-name> -n <namespace> -- /bin/sh # Pod terminal
```

---

## 15. Network Policies

### Q: How to configure network policies?

**Answer:**
Network policies are firewall rules at pod level using labels.

**Example:**
```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: backend-policy
spec:
  podSelector:
    matchLabels:
      app: backend
  ingress:
  - from:
    - podSelector:
        matchLabels:
          app: frontend
```

**Test Command:**
```bash
kubectl get networkpolicies --all-namespaces
```

---

## 16. Service Types

### Q: Difference between ClusterIP, NodePort, LoadBalancer?

**Answer:**

- **ClusterIP**: Internal cluster IP only, use for internal services
- **NodePort**: Exposes on each node's IP at static port (30000-32767)
- **LoadBalancer**: Cloud provider creates external load balancer

**Our Choices:**
- Application: ClusterIP + Ingress
- Monitoring: NodePort (Minikube access)
- Jenkins: NodePort (external access)

**Test Command:**
```bash
kubectl get svc --all-namespaces
```

---

## 17. Persistent Storage Importance

### Q: Why is persistent storage important?
### Q: Persistent Volumes (PVs) and Persistent Volume Claims (PVCs) are defined

**Answer:**
Containers are ephemeral - data is lost when pods restart. PVs/PVCs provide durable storage that survives pod lifecycle.

**Our Usage:**
- Jenkins: 10Gi (build artifacts)
- Prometheus: 10Gi (metrics)
- Grafana: 5Gi (dashboards)
- Elasticsearch: 30Gi (logs)
- Registry: 10Gi (images)

**Test Command:**
```bash
kubectl get pv
kubectl get pvc --all-namespaces
```

---

## 18. PersistentVolume Access Modes

### Q: Difference between RWO, ROX, RWX?

**Answer:**

- **ReadWriteOnce (RWO)**: Volume mounted read-write by single node (most common)
- **ReadOnlyMany (ROX)**: Volume mounted read-only by many nodes
- **ReadWriteMany (RWX)**: Volume mounted read-write by many nodes (requires NFS)

**Our Choice:** ReadWriteOnce for all PVCs

**Test Command:**
```bash
kubectl describe pv | grep "Access Modes"
```

---

## 19. Data Loss Prevention

### Q: How to handle data loss when pods are rescheduled?

**Answer:**

**Strategies:**
1. PersistentVolumes - data survives restarts
2. StatefulSets - maintains pod-to-PV mapping
3. Backup solutions - Velero, etcd snapshots
4. Replication - multi-node databases
5. Volume snapshots

**Our Implementation:**
- PVCs bound to PVs
- Elasticsearch: 3-node cluster (replicated)

---

## 20. CI/CD Tool Deployment

### Q: Is CI/CD tool deployed and why Jenkins?

**Answer:**
Yes, Jenkins deployed in ci-cd namespace.

**Why Jenkins:**
- Mature and widely adopted
- Kubernetes plugin for dynamic agents
- Configuration as Code (JCasC)
- Extensive plugin ecosystem
- Free and open-source

**Test Command:**
```bash
kubectl get all -n ci-cd
kubectl port-forward -n ci-cd svc/jenkins 8081:8080
```

---

## 21. CI/CD Kubernetes Integration

### Q: How is Jenkins configured to interact with Kubernetes?
### Q: Student can articulate their choice of chosen CI/CD tool
### Q: CI/CD tool is configured to interact with the Kubernetes cluster

**Answer:**
Jenkins uses Kubernetes plugin with in-cluster configuration:
- ServiceAccount: jenkins-sa with RBAC
- Kubernetes Cloud: Dynamic pod agents
- In-cluster API access
- Docker-in-Docker for builds

**Test Command:**
```bash
kubectl get sa jenkins-sa -n ci-cd
kubectl get rolebinding -n ci-cd | grep jenkins
```

---

## 22. Secrets Management

### Q: How to secure secrets in CI/CD?

**Answer:**

**Our Implementation:**
- Kubernetes Secrets (base64)
- Environment variables in pods
- Secret mounted from jenkins-env

**Best Practices:**
- External secret management (Vault)
- Sealed Secrets
- Secret rotation
- RBAC limits
- Audit logging

**Test Command:**
```bash
kubectl get secrets -n ci-cd
```

---

## 23. Rolling Updates and Rollbacks

### Q: How to implement rolling updates and rollbacks?

**Answer:**
Kubernetes deployments use `RollingUpdate` strategy by default if none is defined in the spec.\

**Commands:**
```bash
# Watch rollout
kubectl rollout status deployment/backend -n application

# Check history
kubectl rollout history deployment/backend -n application

# Rollback
kubectl rollout undo deployment/backend -n application

# Rollback to specific revision
kubectl rollout undo deployment/backend --to-revision=2 -n application
```

---

## 24. Prometheus is deployed and configured to scrape metrics

**Answer:**
Yes, Prometheus deployed in monitoring namespace with scrape configs for:
- Node Exporter
- Backend application
- Prometheus (self-monitoring)
- Alertmanager

**Test Command:**
```bash
kubectl get pods -n monitoring | grep prometheus
kubectl port-forward -n monitoring svc/prometheus 9090:9090
# Check http://localhost:9090/targets
```

---

## 25. Student can demonstrate how to implement custom metrics in the application and ensure these are scraped by Prometheus

**Answer:**

**Steps:**
1. Instrument app with Prometheus client library
2. Expose /metrics endpoint
3. Configure Prometheus scrape config
4. Add pod annotations for discovery

**Test Command:**
```bash
kubectl exec -n application <backend-pod> -- curl http://localhost:5000/metrics
```

---

## 26. Student can show how to configure Prometheus to use service discovery for scraping metrics and address challenges in ensuring all necessary targets are discovered

**Answer:**
Uses kubernetes_sd_configs with pod/service role and relabel configs for auto-discovery via K8s API.

**Test Command:**
```bash
kubectl port-forward -n monitoring svc/prometheus 9090:9090
# Check http://localhost:9090/service-discovery
```

---

## 27. Grafana Dashboards

### Q: Are Grafana dashboards configured?

**Answer:**
Yes, 3 dashboards:
1. Cluster Performance
2. Pod and Container
3. Application Performance Dashboard

**Test Command:**
```bash
kubectl port-forward -n monitoring svc/grafana 3000:3000
# Login: admin / 123
```

---

## 28. EFK stack is deployed and Fluentd/Fluent Bit is configured to collect logs

**Answer:**
Yes:
- Elasticsearch: 3-node StatefulSet
- Fluent Bit: DaemonSet
- Kibana: Visualization UI

**Test Command:**
```bash
kubectl get pods -n logging
kubectl port-forward -n logging svc/elasticsearch-http 9200:9200
curl http://localhost:9200/_cat/indices?v
```

---

## 29. Student can explain how to set up log rotation and retention policies in the EFK stack and manage log storage to prevent disk space issues

**Answer:**
Use Elasticsearch Index Lifecycle Management (ILM) policies:
- Hot phase: rollover after 7d or 50GB
- Delete phase: delete after 30d

Or use Curator CronJob to delete old indices.

---

## 30. Kibana Dashboards are demonstrated

**Answer:**
Create in Kibana UI:
1. Cluster Logs Dashboard
2. Application Logs Dashboard
3. Pod and Container Logs Dashboard

**Test Command:**
```bash
kubectl port-forward -n logging svc/kibana 5601:5601
# Create index pattern: fluent-bit-*
```

---

## 31. Alert Rules and Alertmanager

### Q: Describe defining alert rules.

**Answer:**
Define rules in Prometheus (prometheus-rules.yaml) with expr, for, labels, annotations. Route through Alertmanager to receivers (email, Slack).

**Test Command:**
```bash
kubectl port-forward -n monitoring svc/alertmanager 9093:9093
# Check http://localhost:9093/#/alerts
```

---

## 32-40. Alert Testing

### Alert 1: Node CPU > 80% for 5 minutes
```bash
stress-ng --cpu 4 --timeout 360s
# Check alert at http://localhost:9093/#/alerts
```

### Alert 2: Disk Space < 20%
```bash
fallocate -l 20G /tmp/large_file.img
```

### Alert 3: Memory > 90% for 5 minutes
```bash
stress-ng --vm 2 --vm-bytes 3G --timeout 360s
```

### Alert 4: Pod Restarting > 3 times in 15 minutes
```bash
kubectl run test-crash --image=alpine --restart=Always -- /bin/sh -c "sleep 10; exit 1"
kubectl get pods | grep test-crash
```

### Alert 5: Container Memory > 80% of Limit
```bash
kubectl run mem-stress --image=polinux/stress --restart=Never -- stress --vm 1 --vm-bytes 400M --timeout 300s
```

### Alert 6: Pod Pending > 5 minutes
```bash
kubectl run pending-test --image=nginx --requests=cpu=100,memory=100Gi
kubectl get pods | grep pending-test
```

### Alert 7: Kubernetes API Server Unreachable
```bash
minikube pause
sleep 120
minikube unpause
```

### Alert 8: Elasticsearch Cluster Yellow/Red
```bash
kubectl delete pod elasticsearch-1 -n logging
curl http://localhost:9200/_cluster/health
```

### Alert 9: Fluent Bit Log Collection Errors
```bash
kubectl logs -n logging <fluent-bit-pod> | grep -i error
```

---

## 41. RBAC Importance

### Q: Explain RBAC importance with examples.

**Answer:**
RBAC enforces who can do what in cluster.

**Examples:**
- Jenkins SA: can create/delete pods, update deployments
- Prometheus SA: can list nodes, pods, services (read-only)

**Test Command:**
```bash
kubectl get sa --all-namespaces
kubectl auth can-i list pods --as=system:serviceaccount:ci-cd:jenkins-sa -n ci-cd
```

---

## 42. Network Segmentation

### Q: Explain network segmentation with examples.

**Answer:**

**Segmentation:**
- Namespace isolation (application, ci-cd, monitoring, logging)
- Network policies (default deny, explicit allow)

**Test Command:**
```bash
kubectl get networkpolicies --all-namespaces
```

---

## 43. Kubernetes Secrets Usage

### Q: Explain Kubernetes Secrets and how to use them.

**Answer:**
Secrets store sensitive data in base64 encoding.

**Mounting:**
1. Environment variables: `envFrom.secretRef`
2. Volume mount: mount at /etc/secrets

**Test Command:**
```bash
kubectl get secrets --all-namespaces
kubectl get secret jenkins-env -n ci-cd -o jsonpath='{.data.JENKINS_ADMIN_ID}' | base64 -d
```

---

## 44. Sensitive Information Security

### Q: Is sensitive info exposed?

**Answer:**
No:
- Kubernetes Secrets (base64)
- .env file (gitignored)
- .env.example (placeholders only)
- No hardcoded passwords

**Verification:**
```bash
cat .gitignore | grep .env
git log --all --full-history --  .env
grep -r "password:" k8s/ | grep -v "\${" | grep -v "#"
```

---

## 45. Namespace Organization

### Q: Are appropriate namespaces created?

**Answer:**
Yes, 4 namespaces: application, ci-cd, monitoring, logging

**Test Command:**
```bash
kubectl get namespaces
kubectl get all -n application
```

---

## 46. Debugging CrashLoopBackOff

### Q: How to debug CrashLoopBackOff?

**Answer:**

**Steps:**
```bash
# 1. Check status
kubectl get pods -n ci-cd

# 2. Describe pod
kubectl describe pod jenkins-xxx -n ci-cd | grep -A20 Events

# 3. Check logs
kubectl logs jenkins-xxx -n ci-cd
kubectl logs jenkins-xxx -n ci-cd --previous

# 4. Check init containers
kubectl logs jenkins-xxx -n ci-cd -c install-plugins

# 5. Fix and restart
kubectl delete pod jenkins-xxx -n ci-cd
```

---

## 47. Debugging Pending Pods

### Q: How to diagnose Pending pods?

**Answer:**

**Steps:**
```bash
# 1. Check status
kubectl get pods -n monitoring

# 2. Describe pod (check Events)
kubectl describe pod prometheus-xxx -n monitoring

# 3. Check node resources
kubectl top nodes
kubectl describe nodes | grep -A10 "Allocated resources"

# 4. Check PVC
kubectl get pvc -n monitoring

# Solutions:
# - Reduce resource requests
# - Scale down other deployments
# - Create missing PV
# - Remove node taints
```

---

## 48. Project Organization

### Q: Is folder structure logical?

**Answer:**
Yes:
```
cluster-chronicles/
├── k8s/              # K8s manifests by function
├── docker/           # Dockerfiles
├── scripts/          # Helper scripts
├── setup-cluster.sh  # Main setup
└── README.md         # Documentation
```

---

## 49. Documentation Quality

### Q: Does README have clear overview and setup?

**Answer:**
Yes, includes:
- Project overview
- Architecture
- Setup instructions (automated + manual)
- Access points
- Usage guide
- Troubleshooting

**Test:**
```bash
./setup-cluster.sh  # Should deploy entire cluster
```

---

## 50. Code Quality

### Q: Is code well-organized and follows best practices?

**Answer:**

**Best Practices:**
- Proper YAML indentation
- Descriptive names
- Labels and annotations
- Resource limits
- Health probes
- Bash error handling
- Comments
- Declarative configs
- RBAC enabled
- Network policies
- Documentation

---

## Summary

**Quick Verification:**
```bash
# Deploy everything
./setup-cluster.sh

# Check all pods
kubectl get pods --all-namespaces

# Access services
kubectl port-forward -n monitoring svc/grafana 3000:3000
kubectl port-forward -n ci-cd svc/jenkins 8081:8080
kubectl port-forward -n logging svc/kibana 5601:5601
```

✅ Complete application deployment  
✅ CI/CD pipeline (Jenkins)  
✅ Monitoring (Prometheus, Grafana)  
✅ Logging (EFK stack)  
✅ Alerting (13 alert rules)  
✅ Security (RBAC, Network Policies, Secrets)  
✅ Persistent storage  
✅ Documentation and automation
