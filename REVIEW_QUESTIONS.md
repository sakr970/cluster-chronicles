# Cluster Chronicles - Review Questions & Answers

## 1. Student demonstrates understanding of key Kubernetes architecture components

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

## 2. Student can articulate the benefits and drawbacks of using Kubernetes over traditional VM-based deployments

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

## 3. Student can explain the purpose and benefits of using namespaces in Kubernetes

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

## 4. Student can explain the difference between a Deployment and a StatefulSet in Kubernetes and when to use one over the other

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

## 5. Student can describe the Kubernetes networking model and how pods communicate with each other across nodes

**Answer:**
Kubernetes uses a flat network where every pod gets its own IP and can communicate with any other pod without NAT.

**Key Principles:**
- Pods on same node: communicate via localhost
- Pods on different nodes: communicate via overlay network (CNI)
- Services provide stable endpoints
- DNS for service discovery

---

## 6. Student can explain the purpose of the kube-proxy component in Kubernetes and how it facilitates service load balancing

**Answer:**
kube-proxy is a network proxy running on each node that maintains network rules for Service load balancing using iptables/IPVS.

---

## 7. Student can explain the concept of Kubernetes Operators and how they extend Kubernetes functionality

**Answer:**
Operators are custom controllers that extend Kubernetes to automate complex application management using Custom Resource Definitions (CRDs). They encode operational knowledge for backup, upgrade, scaling.

---

## 8. Student can explain the limitations of Minikube compared to a production Kubernetes cluster and identify features that are not available or behave differently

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

## 9. Student can explain the use Kubernetes probes (readiness, liveness, startup) in deployment manifests

**Answer:**

- **Liveness**: Checks if container is alive, restarts if fails
- **Readiness**: Checks if ready to accept traffic, removes from endpoints if fails
- **Startup**: Checks if application has started, disables other probes until success

**Test Command:**
```bash
kubectl describe pod <backend-pod> -n application | grep -A5 Liveness
```

---

## 10. Student can explain how to implement resource requests and limits for pods and describe what happens if a pod exceeds its memory limit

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

## 11. Student can explain the purpose of init containers in a pod and provide an example where init containers solve a deployment problem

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

## 12.  Are backend and frontend deployments created?
## 13. Application manifests are successfully applied and deployed
## 14. Upon startup, backend has 1 replica and frontend 2 replicas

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

## 15. Services and Ingress are configured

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

## 16. Student can troubleshoot deployment issues

**Answer:**

**Common Commands:**
```bash
kubectl get pods -n <namespace> # Shows current status of pods.
kubectl describe pod <pod-name> -n <namespace> # Check events for errors
kubectl logs <pod-name> -n <namespace> # Check logs
kubectl exec -it <pod-name> -n <namespace> -- /bin/sh # Pod terminal
```

---

## 17. Student can explain how to configure network policies to restrict pod-to-pod communication and address security considerations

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

## 18. Student can explain the difference between ClusterIP, NodePort, and LoadBalancer service types and justify the choice of specific service types for components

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

## 19. Student can explain the importance of persistent storage in Kubernetes
## 20. Persistent Volumes (PVs) and Persistent Volume Claims (PVCs) are defined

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

## 21. Student can explain the difference between ReadWriteOnce, ReadOnlyMany, and ReadWriteMany access modes for PersistentVolumes and justify the choice of access modes used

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

## 22. Student can explain how to handle potential data loss scenarios when pods with persistent storage are rescheduled to different nodes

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

## 23. CI/CD tool is deployed on the Kubernetes cluster
## 24. Student can articulate their choice of chosen CI/CD tool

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

## 25. CI/CD tool is configured to interact with the Kubernetes cluster
## 26. CI/CD tool is configured to interact with the Kubernetes cluster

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

## 27. Student can demonstrate how to secure secrets used in the CI/CD pipeline and explain the management and rotation of these secrets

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

## 28. Student can explain how to implement rolling updates in deployment strategy and handle failed deployments and rollbacks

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

## 29. Prometheus is deployed and configured to scrape metrics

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

## 30. Student can demonstrate how to implement custom metrics in the application and ensure these are scraped by Prometheus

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

## 31. Student can show how to configure Prometheus to use service discovery for scraping metrics and address challenges in ensuring all necessary targets are discovered

**Answer:**
Uses kubernetes_sd_configs with pod/service role and relabel configs for auto-discovery via K8s API.

**Test Command:**
```bash
kubectl port-forward -n monitoring svc/prometheus 9090:9090
# Check http://localhost:9090/service-discovery
```

---

## 32. Grafana Dashboards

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

## 33. EFK stack is deployed and Fluentd/Fluent Bit is configured to collect logs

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

## 34. Student can explain how to set up log rotation and retention policies in the EFK stack and manage log storage to prevent disk space issues

**Answer:**
Use Elasticsearch Index Lifecycle Management (ILM) policies:
- Hot phase: rollover after 7d or 50GB
- Delete phase: delete after 30d

Or use Curator CronJob to delete old indices.

---

## 35. Kibana Dashboards are demonstrated

**Answer:**
Create in Kibana UI:
1. Cluster Logs Dashboard
2. Application Logs Dashboard
3. Pod and Container Logs Dashboard

**Test Command:**
```bash
kubectl port-forward -n logging svc/kibana 5601:5601
```

---

## 36. Student can describe the process of defining alert rules and routing them through Alertmanager
## 37. Student can show how to configure alerting for frequent pod restarts and implement alert grouping and throttling to reduce alert fatigue

**Answer:**
Define rules in Prometheus (prometheus-rules.yaml) with expr, for, labels, annotations. Route through Alertmanager to receivers (email, Slack).

**Test Command:**
```bash
kubectl port-forward -n monitoring svc/alertmanager 9093:9093
# Check http://localhost:9093/#/alerts
```

---

## 38. Alert 1: NodeHighCPU - CPU > 80% for 5 minutes
```bash
# Check available CPUs
minikube ssh "nproc"
# Stress CPU (adjust --cpu to 80% of nproc)
minikube ssh "stress-ng --cpu 4 --timeout 360s"
# Check http://localhost:9093/#/alerts after 5 minutes
```

## 39. Alert 2: NodeLowDisk - Disk Space < 20% for 2 minutes
```bash
# Fill disk (adjust size to get below 20% free)
minikube ssh "fallocate -l 20G large_file.img"
# Cleanup: minikube ssh "rm large_file.img"
```

## 40. Alert 3: NodeHighMemory - Memory > 90% for 5 minutes
```bash
# Check available memory
minikube ssh "free -h"
# Stress memory (adjust --vm-bytes to ~90% of available)
minikube ssh "stress-ng --vm 2 --vm-bytes 6G --timeout 360s"
```

## 41. Alert 4: PodRestarting - Rate > 0.2 restarts/sec for 5 minutes
```bash
# NOTE: This alert is hard to trigger due to Kubernetes exponential backoff
# After ~5 restarts, backoff delays reach 5+ minutes, keeping rate below 0.2/sec
# To test properly, lower the alert threshold temporarily in prometheus-rules.yaml:
# Change: rate(kube_pod_container_status_restarts_total[10m]) > 0.2
# To: rate(kube_pod_container_status_restarts_total[10m]) > 0.005
kubectl run test-crash --image=alpine --restart=Always -- /bin/sh -c "sleep 3; exit 1"
# Check rate: kubectl exec -n monitoring deployment/prometheus -- wget -qO- 'http://localhost:9090/api/v1/query?query=rate(kube_pod_container_status_restarts_total{pod="test-crash"}[10m])'
kubectl delete pod test-crash
```

## 42. Alert 5: PodHighMemory - Memory > 80% of limit for 5 minutes
```bash
kubectl run mem-stress --image=polinux/stress --restart=Never --limits=memory=500Mi -- stress --vm 1 --vm-bytes 420M --timeout 360s
kubectl delete pod mem-stress
```

## 43. Alert 6: PodPending - Pod stuck in Pending for 5 minutes
```bash
kubectl run pending-test --image=nginx --overrides='{"spec":{"containers":[{"name":"pending-test","image":"nginx","resources":{"requests":{"cpu":"100","memory":"100Gi"}}}]}}'
kubectl delete pod pending-test
```

## 44. Alert 7: KubernetesAPIDown - API server unreachable for 1 minute
```bash
minikube pause
sleep 90
minikube unpause
```

## 45. Alert 8: ElasticsearchClusterUnhealthy/Yellow - Cluster health degraded
```bash
# Get ES pod name
ES_POD=$(kubectl get pods -n logging -l app=elasticsearch -o jsonpath='{.items[0].metadata.name}')
# Create index with replica that can't be satisfied (triggers YELLOW)
kubectl exec -n logging $ES_POD -- curl -s -X PUT "localhost:9200/test-yellow" -H 'Content-Type: application/json' -d '{"settings":{"number_of_replicas":5}}'
# Check health
kubectl exec -n logging $ES_POD -- curl -s "localhost:9200/_cluster/health?pretty" | grep status
# Wait 1-2 minutes for alert at http://localhost:9093/#/alerts
# Cleanup: kubectl exec -n logging $ES_POD -- curl -X DELETE "localhost:9200/test-yellow"
```

## 46. Alert 9: FluentBitDown/FluentBitHighErrorRate - Log collection issues
```bash
# Patch DaemonSet with invalid image to cause pods to fail
kubectl patch daemonset fluent-bit -n logging --type='json' -p='[{"op":"replace","path":"/spec/template/spec/containers/0/image","value":"invalid-image:latest"}]'
# Wait 2-3 minutes for alert at http://localhost:9093/#/alerts
# Restore: kubectl apply -f k8s/logging/
```

---

## 47. Student can explain the importance of RBAC in Kubernetes setup and provide examples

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

## 48. Student can explain the network segmentation within the cluster and provide examples

**Answer:**

**Segmentation:**
- Namespace isolation (application, ci-cd, monitoring, logging)
- Network policies (default deny, explicit allow)

**Test Command:**
```bash
kubectl get networkpolicies --all-namespaces
```

---

## 49. Student can explain the use of Kubernetes Secrets for storing sensitive data
## 50. Student can show how to mount Secrets as volumes or environment variables in pods

**Answer:**
Secrets store sensitive data in base64 encoding.

**Mounting:**
1. Environment variables: `envFrom.secretRef`
2. Volume mount: mount at /etc/secrets

**Test Command:**
```bash
kubectl get secrets --all-namespaces
kubectl get secret jenkins-env -n ci-cd -o jsonpath='{.data.JENKINS_ADMIN_ID}' | base64 -d; echo
```

---

## 51. No sensitive information (API keys, passwords, ssh keys, etc) is exposed in plain text in configuration files or manifests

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

## 52. Appropriate namespaces are created for different components of the application

**Answer:**
Yes, 4 namespaces: application, ci-cd, monitoring, logging

**Test Command:**
```bash
kubectl get namespaces
kubectl get all -n application
```

---

## 53. Student can walk through the process for debugging a pod stuck in a CrashLoopBackOff state and describe the commands used and what to look for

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

## 54. Student can explain how to diagnose and resolve a situation where pods are stuck in a Pending state due to insufficient cluster resources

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