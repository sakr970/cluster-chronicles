# Cluster Chronicles - Monitoring & Logging Infrastructure

Automated infrastructure with **7 VMs**, **Prometheus + Grafana**, **ELK Stack**, and **Alertmanager**.

## Architecture

| VM | IP | Services |
|----|----|----------|
| app | 192.168.56.121 | Backend + Node Exporter + cAdvisor + Filebeat |
| web1 | 192.168.56.122 | Frontend + Node Exporter + cAdvisor + Filebeat |
| web2 | 192.168.56.123 | Frontend + Node Exporter + cAdvisor + Filebeat |
| loadbalancer | 192.168.56.124 | Nginx + Node Exporter + Filebeat |
| ci | 192.168.56.125 | Jenkins + Gitea + Registry + Node Exporter + cAdvisor + Filebeat |
| monitoring | 192.168.56.126 | Prometheus + Alertmanager + Grafana + ELK + Node Exporter + Filebeat |

## Quick Start

```bash
# Prerequisites
sudo apt install -y virtualbox vagrant ansible git curl jq

# Deploy (from Windows PowerShell for Vagrant, then WSL for Ansible)
vagrant up                    # ~5 min - Creates 7 VMs
ansible-playbook -i ansible/inventories/vagrant.ini ansible/site.yml \
  -u vagrant --private-key ~/.vagrant.d/insecure_private_key \
  --ask-vault-pass           # ~20 min - Configures everything
```

## Access Points

- **Application:** http://192.168.56.124
- **Prometheus:** http://localhost:9090
- **Alertmanager:** http://localhost:9093
- **Grafana:** http://localhost:3000 (admin/admin123)
- **Kibana:** http://localhost:5601
- **Elasticsearch:** http://localhost:9200
- **Jenkins:** http://192.168.56.125:8080

## Monitoring Stack

### Prometheus (Metrics)

**Targets:** 14 total
- 1× prometheus (self-monitoring)
- 7× node_exporter (system metrics: CPU, memory, disk, network)
- 4× cadvisor (container metrics on app, web1, web2, ci)
- 1× backend application (custom metrics)
- 1× alertmanager

**Metrics:** CPU, memory, disk, network, HTTP requests, errors, latency, container stats

**Retention:** 10 days

### Grafana (Dashboards)

**Access:** http://localhost:3000 (admin/admin123)

**3 Dashboards:**
1. **VM Performance** - CPU, memory, disk I/O, network traffic per VM
2. **Docker Containers** - Container resource usage, running count, I/O
3. **Application Performance** - Request rate, latency percentiles, error rate, status codes

### Alertmanager (Notifications)

**Access:** http://localhost:9093

**8 Alert Rules:**
- HighCPUUsage (>80% for 5min)
- LowDiskSpace (<20%)
- HighMemoryUsage (>90% for 5min)
- InstanceDown (1min)
- ContainerRestarting (>3 in 15min)
- ContainerHighMemoryUsage (>80%)
- HighErrorRate (5xx >5% for 3min)
- SlowResponseTime (p95 >2s for 5min)

**Notification Routing:**
- devops-team (all alerts)
- critical-alerts (high priority, faster repeat)
- backend-team (application alerts)

**Throttling:**
- Group wait: 30s (critical: 10s)
- Repeat interval: 4h (critical: 1h)

## Logging Stack (ELK)

### Elasticsearch

**Access:** http://localhost:9200
**Config:** Single-node, 512MB heap, indices: logs-*

### Logstash

**Pipeline:** Beats input → Grok filters (syslog/Docker/app) → Elasticsearch output

### Kibana

**Access:** http://localhost:5601

**3 Dashboards:**
1. **System Logs** - Volume by host, auth failures, sudo commands
2. **Application Logs** - Request rate, errors, response time, status codes, top routes
3. **Docker Logs** - Volume by container, errors, restarts

### Filebeat

**Deployed on:** All 7 VMs
**Collects:** /var/log/syslog, /var/log/auth.log, Docker container logs

### Backend Logging

**Library:** winston v3.11.0
**Format:** JSON (structured)
**Fields:** level, message, timestamp, method, path, statusCode, duration, IP

## Testing

See [TESTING_CHECKLIST.md](TESTING_CHECKLIST.md) for complete testing procedures with all commands and expected results.

## Cleanup

```bash
vagrant destroy -f
```

