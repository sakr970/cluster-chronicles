# Testing Checklist - Monitoring & Logging Project

---

## Part 1: Conceptual Questions

### Q1: Push vs Pull Monitoring

**Question:** What's the difference between push-based and pull-based monitoring, and why does Prometheus use pull?

**Answer:** 
Push is when your app sends data to the monitoring system - like calling someone to give them updates. Pull is when the monitoring system comes to your app asking for data.

Prometheus uses pull - it visits each app's /metrics endpoint every 15 seconds and grabs the data. This is better because Prometheus controls everything. If an app is down, Prometheus knows immediately (no response = problem). Plus apps don't need to know where Prometheus lives, they just expose their /metrics page and wait.

---

### Q2: ELK Stack Architecture

**Question:** Describe the ELK stack components and their roles.

**Answer:**
It's like a mail system for logs:

**Filebeat** - The mail truck. Picks up logs from each server and ships them.

**Logstash** - The sorting center. Cleans up logs, extracts useful info, makes everything look the same.

**Elasticsearch** - The warehouse. Stores millions of logs and lets you search them super fast.

**Kibana** - The control panel. Nice web interface where you see graphs and search logs.

Flow: App writes log → Filebeat grabs it → Logstash cleans it → Elasticsearch stores it → Kibana shows it.

---

### Q3: Prometheus vs Nagios/Zabbix

**Question:** What advantages does Prometheus offer over older tools like Nagios or Zabbix?

**Answer:**
Prometheus is newer and built for containers. The best part is labels - you can tag metrics with anything (server name, app version, etc.) and filter however you want. It's just one program, super easy to install.

Nagios is older, works great for checking if servers are alive. Has tons of plugins but harder to set up.

Use Prometheus for Docker/Kubernetes stuff. Use Nagios if you're monitoring old-school servers and just need basic up/down checks.

---

### Q4: Prometheus Scrape Intervals

**Question:** How do you adjust Prometheus scrape intervals?

**Answer:**
Just edit `prometheus.yml` and change `scrape_interval`. Default is 15s which works fine. Go shorter (5s) if you need more detail but it uses more disk space. Go longer (60s) if you want to save resources. 15s is usually perfect.

**Test Command:**
```bash
# Run from monitoring VM (192.168.56.126)
ssh -i ~/.vagrant.d/insecure_private_key vagrant@192.168.56.126
docker exec prometheus cat /etc/prometheus/prometheus.yml | grep scrape_interval
# Result: scrape_interval: 15s
```

---

### Q5: Node Exporter & cAdvisor Common Issues

**Question:** What are typical problems when setting up Node Exporter and cAdvisor?

**Answer:**
Most common problems:

1. **Firewall blocking ports** - Node Exporter uses 9100, cAdvisor uses 8080. Open them with `ufw allow 9100`.

2. **Wrong IP in config** - Use the actual IP like 192.168.56.121, not "node_exporter" hostname.

3. **Port already taken** - Check if something else is using the port.

That's it. Fix those three and you're good.

**Test Commands:**
```bash
# Run from monitoring VM (192.168.56.126)
ssh -i ~/.vagrant.d/insecure_private_key vagrant@192.168.56.126

# Check if Node Exporter port is open
sudo ufw status | grep 9100
# Result: UFW shows: 9100/tcp ALLOW Anywhere

# Test endpoint directly
curl http://192.168.56.121:9100/metrics | head -10
# Result: Curl returns: # HELP node_cpu_seconds_total...

# Check Prometheus can reach it (run from monitoring VM, parse on host)
curl http://localhost:9090/api/v1/targets > /tmp/targets.json
# Result: 100% ...

# Query directly from host
curl -s http://192.168.56.126:9090/api/v1/targets | jq '.data.activeTargets[] | select(.labels.job=="node_exporter") | {instance: .labels.instance, health}'
# Result: Shows 6 instances with "health": "up" 
```

---

### Q6: Grafana vs Kibana/Datadog

**Question:** Why use Grafana instead of Kibana or Datadog for visualization?

**Answer:**
Grafana connects to everything - Prometheus, Elasticsearch, MySQL, whatever. So you can show all your data in one place.

Kibana only works with Elasticsearch. Great for searching logs but that's it.

Datadog is paid service, gets expensive. Grafana is free.

For metrics and graphs, use Grafana. For searching logs, use Kibana. Usually you need both.

---

### Q7: Prometheus Client Libraries

**Question:** How do you expose custom metrics using Prometheus client libraries?

**Answer:**
Super easy:
1. Install prometheus library (prom-client for Node.js)
2. Create metrics in your code (counters, gauges)
3. Add `/metrics` endpoint
4. Done - Prometheus will scrape it

Use labels to add details like {method="GET", status="200"}.

---

### Q8: Custom metric

**Question** Application sends one custom metric

**Test Commands:**
```bash
# From monitoring VM (192.168.56.126)
ssh -i ~/.vagrant.d/insecure_private_key vagrant@192.168.56.126

# Test 1: Check application exposes metrics endpoint
curl http://192.168.56.121:5000/metrics | head -20
# Result: backend_process_cpu_user_seconds_total 1.2345

# Test 2: Look for custom metrics
curl http://192.168.56.121:5000/metrics | grep "http_request_total"
# Result: http_request_total{method="GET",route="/metrics",status_code="200"} 118
# Result: http_request_total{method="GET",route="/metrics-old",status_code="200"} 18

# Test 3: Verify Prometheus scraped it (exit SSH, run from host)
curl -s 'http://192.168.56.126:9090/api/v1/query?query=http_request_total' | jq '.data.result[] | {metric: .metric, value: .value[1]}'
# Result: Shows metric data with labels and current count
```

---

### Q9: Logstash Log Format Handling

**Question:** How do you handle different log formats and parsing errors in Logstash?

**Answer:**
Logs come in different formats. Logstash tries to parse them with Grok patterns. If it can't figure out a log, it tags it with "_grokparsefailure".

For JSON logs use the json filter. For syslog use the built-in patterns. Always have a catch-all pattern so nothing gets dropped.

---

### Q10: Grafana Query Editor

**Question:** How do you filter and aggregate data in Grafana?

**Answer:**
Filter with curly braces: `cpu{instance="web1"}` gets CPU for web1 server.

Use functions:
- `rate()` for per-second change
- `sum()` to add things up
- `avg()` for average

Example: `rate(requests[5m])` shows requests per second over 5 minutes.

Variables let you switch between servers without changing the query.

**Test Commands:**
```bash
# Query Prometheus directly with PromQL - from host
curl -s -G 'http://192.168.56.126:9090/api/v1/query' --data-urlencode 'query=up' | jq '.data.result[] | {job: .metric.job, instance: .metric.instance, value: .value[1]}'
# Result: {
#   "job": "prometheus",
#   "instance": "localhost:9090",
#   "value": "1"
# } .....

# Alternative: Check Node Exporter metrics for specific instance - from host
curl -s -G 'http://192.168.56.126:9090/api/v1/query' --data-urlencode 'query=node_memory_MemAvailable_bytes{instance="192.168.56.121:9100"}' | jq '.data.result[0].value[1]'
# Result: CPU query returns percentage like "15.23" (15.23% CPU used)
```

---

### Q11: Kibana Search and Filtering

**Question:** How do you search and filter logs in Kibana?

**Answer:**
Kibana search is like Google for logs.

`level: "error"` - Find error logs
`status: 500 OR status: 503` - Find server errors  
`message: "database*"` - Find logs mentioning database

Use the time picker (top right) to set the time range. Click fields on the left to filter. That's all you need.

**Test Commands:**
```bash
# Run from host machine

# Check what fields are available in the logs
curl -s "http://192.168.56.126:9200/sherlock-*/_mapping" | jq '.[] | .mappings.properties | keys' | head -20
# Result: ["@timestamp", "@version", "event", "host", "log", "log_source", "message", "stream", "tags"]

# Count total logs
curl -s "http://192.168.56.126:9200/sherlock-*/_count" | jq '.count'
# Result: 12345

# Get recent logs to see actual structure
curl -s "http://192.168.56.126:9200/sherlock-*/_search?size=5&sort=@timestamp:desc" | jq '.hits.hits[]._source | {timestamp: .["@timestamp"], message, tags, log_source}'
# Result:
# {
#   "timestamp": "2026-01-22T10:45:23.456Z",
#   "message": "2026-01-22 10:45:23 [INFO] Application started successfully",
#   "tags": ["docker"],
#   "log_source": "container"
# }

# Search for error patterns in message field
curl -s "http://192.168.56.126:9200/sherlock-*/_search" -H "Content-Type: application/json" -d '{"query":{"match":{"message":"error"}},"size":5}' | jq '.hits.total.value'
# Result: 1234

# Search for failed operations
curl -s "http://192.168.56.126:9200/sherlock-*/_search" -H "Content-Type: application/json" -d '{"query":{"match":{"message":"failed"}},"size":5}' | jq '.hits.hits[]._source.message' | head -10
# Result: log

# Filter by tags (if error tags exist)
curl -s "http://192.168.56.126:9200/sherlock-*/_search" -H "Content-Type: application/json" -d '{"query":{"match":{"tags":"error"}},"size":5}' | jq '.hits.total.value'
# Result: 1234
```

---

### Q12: Troubleshooting Metric Collection

**Question:** How do you troubleshoot when metrics aren't being collected?

**Answer:**
Debug step by step:

1. Test the endpoint: `curl http://192.168.56.121:9100/metrics` - Should show metrics
2. Check Prometheus targets page: http://localhost:9090/targets - Should be green
3. Check firewall: `sudo ufw status` - Port should be open
4. Check Prometheus logs: `docker logs prometheus` - Look for errors

Usually it's the firewall blocking the port.

**Test Commands:**
```bash
# 1. Test exporter endpoint - from host
curl http://192.168.56.121:9100/metrics | head
# Result: # TYPE go_gc_duration_seconds summary
# go_gc_duration_seconds{quantile="0"} 2.0999e-05

# 2. Check Prometheus targets health 
scp -i ~/.vagrant.d/insecure_private_key vagrant@192.168.56.126:/tmp/targets.json /tmp/ && cat /tmp/targets.json | jq '.data.activeTargets[] | select(.health=="down") | {job: .labels.job, instance: .labels.instance, health, lastError}'
# Result: target:json 100% ....

# 3. Check Prometheus logs
docker logs prometheus 2>&1 | tail -50 | grep -E "error|failed|context deadline"
# Result: logs if there is any

# From monitoring VM (192.168.56.126)
ssh -i ~/.vagrant.d/insecure_private_key vagrant@192.168.56.126

# 4. Verify firewall - from vm
sudo ufw status | grep 9100
# Result: 9100/tcp ALLOW 192.168.56.0/24           

# 5. Test connectivity - from vm
timeout 5 bash -c "</dev/tcp/192.168.56.121/9100" && echo "Port 9100 open" || echo "Port 9100 closed/filtered"
# Result: Port 9100 open

# 6. Check if exporter container is running
docker ps | grep node_exporter
# Result: d1e1485f8b7c ....
```

---

### Q13: Long-term Retention Policies

**Question:** How do you set up long-term retention for metrics and logs?

**Answer:**
Prometheus keeps data for 15 days by default. Change it with `--storage.tsdb.retention.time=30d`.

For longer storage, you need tools like Thanos or just export to S3.

Elasticsearch has better retention - set up ILM policies to keep recent logs on fast storage, old logs on slow storage, and delete ancient logs automatically.

**Test Commands:**
```bash
# Run from monitoring VM (192.168.56.126)
ssh -i ~/.vagrant.d/insecure_private_key vagrant@192.168.56.126

# Check Prometheus retention settings (no jq needed on VM)
docker inspect prometheus --format '{{.Args}}' | grep retention
# Result: [--config.file=/etc/prometheus/prometheus.yml --storage.tsdb.path=/prometheus --storage.tsdb.retention.time=15d]

# Check current Prometheus storage size
docker exec prometheus du -sh /prometheus
# Result: 2.3G	/prometheus

# Check Elasticsearch indices and sizes
curl "http://localhost:9200/_cat/indices/sherlock-*?v&h=index,docs.count,store.size,creation.date.string&s=creation.date"
#Result:
# index                        docs.count store.size creation.date.string
# sherlock-docker-2026.01.20        45123      89.2mb 2026-01-20T00:00:00.000Z

# Check if ILM policy exists (exit SSH, run from host)
exit
curl -s "http://192.168.56.126:9200/_ilm/policy" | jq
#Result: {
  # "90-days-default": {
```

---

### Q14: Setup of the new monitoring and logging VM

  **Answer**
  Yes, it's fully automated. The monitoring VM is defined in the Vagrantfile just like the other VMs, and Ansible handles all the setup.

---

### Q15: CI/CD pipeline deploys monitoring and logging agents

  **Answer**
  The CI/CD pipeline deploys agents using Ansible with environment-specific variables.

  How it works:

  Jenkins stage runs ansible-playbook with tags for monitoring agents.
  Environment-based config - Use Ansible inventory groups and variables.
  Dynamic configuration - Templates adapt to environment.

---

### Q16: Alert Fatigue Prevention

**Question:** How do you avoid alert fatigue?

**Answer:**
Too many alerts = people ignore them. Here's how to fix:

1. **Wait before alerting** - Use `for: 5m` so it only alerts if problem lasts 5 minutes, not just 1 second
2. **Set realistic thresholds** - Check what's normal first, then set alerts above that
3. **Group alerts** - Get one notification for "5 servers down" not 5 separate alerts
4. **Delete noisy alerts** - If an alert fires all the time but isn't a real problem, remove it

Only alert on things that need human action.

**Test Commands:**
```bash
# Run from monitoring VM (192.168.56.126)
ssh -i ~/.vagrant.d/insecure_private_key vagrant@192.168.56.126

# Check Alertmanager configuration
docker exec alertmanager cat /etc/alertmanager/alertmanager.yml | grep -A 5 "group_by\|repeat_interval\|group_wait"
# route:
#   group_by: ['alertname', 'cluster', 'service']
#   group_wait: 30s
#   group_interval: 5m
#   repeat_interval: 4h

# Exit SSH and run from host (jq available, avoids Prometheus timeouts)
exit

# Check alert rules configuration
curl -s http://192.168.56.126:9090/api/v1/rules | jq '.data.groups[].rules[] | select(.type=="alerting") | {name: .name, duration: .duration, severity: .labels.severity}'
# {
#   "name": "HighCPUUsage",
#   "duration": 300,
#   "severity": "warning"
# }

# See current active alerts
curl -s http://192.168.56.126:9090/api/v1/alerts | jq '.data.alerts[] | {name: .labels.alertname, state, activeAt, value}'
# []  // Empty array means no alerts firing
```

---

### Q17: Logstash Alert Filters

**Question:** How do you create alerts based on log patterns in Logstash?

**Answer:**
Logstash can trigger alerts based on log content. When you see "ERROR" or "FATAL", add an "alert" tag. Then send that to Slack/email.

Use the throttle filter so you don't get spammed if 1000 errors happen at once.

Only alert on critical stuff, not every little error.

**Test Commands:**
```bash
# Run from monitoring VM (192.168.56.126)
ssh -i ~/.vagrant.d/insecure_private_key vagrant@192.168.56.126

# Check Logstash pipeline configuration
cat /opt/logstash/pipeline/logstash.conf | grep -A 10 "if.*error\|alert"
# Result: (empty if not configured) - alert filters may not be implemented

# Exit SSH to run verification from host
exit

# Verify logs are flowing and searchable (run from host)
# Count recent logs from last hour
curl -s "http://192.168.56.126:9200/sherlock-*/_search" -H "Content-Type: application/json" -d '{"query":{"range":{"@timestamp":{"gte":"now-1h"}}},"size":0}' | jq '.hits.total.value'
# Result: Should return 100+ logs if pipeline is working

# Search for actual error patterns in existing logs
curl -s "http://192.168.56.126:9200/sherlock-*/_search" -H "Content-Type: application/json" \
  -d '{"query":{"match":{"message":"error"}},"size":5,"sort":[{"@timestamp":"desc"}]}' | jq '.hits.hits[]._source.message' | head -5
# Result: Shows recent error messages from actual system logs

# Check for failed SSH login attempts (common security event)
curl -s "http://192.168.56.126:9200/sherlock-*/_search" -H "Content-Type: application/json" \
  -d '{"query":{"match":{"message":"Failed password"}},"size":3}' | jq '.hits.hits[]._source | {message, "@timestamp"}'
# Result: Shows actual failed login attempts if any exist
```

---

### Q18: Fine-tuning Alert Thresholds

**Question:** How do you reduce false positive alerts?

**Answer:**
False positives = alerts that fire but aren't real problems.

Fix:
1. **Watch for a week first** - See what's normal
2. **Set thresholds above normal** - If CPU is usually 30%, alert at 80% not 50%
3. **Use rate of change** - Alert if CPU suddenly jumps 50%, not just if it's high
4. **Combine conditions** - Alert only if CPU high AND memory high

Every time you get a false positive, adjust the threshold. Keep tuning until alerts are accurate.

**Test Commands:**
```bash
# Run from host machine (complex Prometheus queries may timeout)

# Check current CPU/memory usage to understand baseline
curl -s -G 'http://192.168.56.126:9090/api/v1/query' --data-urlencode 'query=node_memory_MemAvailable_bytes{instance="192.168.56.121:9100"}' | jq '.data.result[0].value[1]'
# Result: 1234

curl -s -G 'http://192.168.56.126:9090/api/v1/query' --data-urlencode 'query=up{job="node_exporter"}' | jq '.data.result[] | {instance: .metric.instance, value: .value[1]}'
# Result:
# // All targets up status:
# {
#   "instance": "192.168.56.121:9100",
#   "value": "1"
# }
```

---

## Part 2: Alert Testing

### Alert Test 1: CPU > 80% for 5 minutes

**Command:**
```bash
# Run from app VM (192.168.56.121)
ssh -i ~/.vagrant.d/insecure_private_key vagrant@192.168.56.121

# Trigger high CPU load (8 cores, 10 minutes)
stress-ng --cpu 8 --timeout 600s &

# Monitor CPU in real-time
watch -n 2 'top -bn1 | grep "Cpu(s)"'

# After 5 minutes, check alert status
curl -s http://192.168.56.126:9090/api/v1/alerts | jq '.data.alerts[] | select(.labels.alertname=="HighCPUUsage") | {state, value: .value, activeAt}'

# Check Alertmanager received it
curl -s http://192.168.56.126:9093/api/v1/alerts | jq '.data[] | select(.labels.alertname=="HighCPUUsage")'
```

**Expected Result:**
```json
// Prometheus alert:
{
  "state": "firing",
  "value": "87.45",
  "activeAt": "2026-01-22T10:15:30.123Z"
}

// Alertmanager alert:
{
  "labels": {
    "alertname": "HighCPUUsage",
    "instance": "192.168.56.121:9100",
    "severity": "warning"
  },
  "annotations": {
    "description": "CPU usage is above 80% (current value: 87.45%)",
    "summary": "High CPU usage detected"
  },
  "startsAt": "2026-01-22T10:15:30.123Z",
  "status": {
    "state": "active"
  }
}

// Alert fires after 5 minutes of sustained >80% CPU
// Email/Slack notification sent if configured
```

---

### Alert Test 2: Disk Space < 20%

**Command:**
```bash
# Run from monitoring VM (192.168.56.126)
ssh -i ~/.vagrant.d/insecure_private_key vagrant@192.168.56.126

# Check current disk usage
df -h /

# Create large file to fill disk (adjust size based on available space)
fallocate -l 16G /tmp/large_file_test.img

# Verify disk space now <20%
df -h / | awk '{print $5}' | tail -1

# Wait 2 minutes for Prometheus to scrape
sleep 120

# Check alert
curl -s http://192.168.56.126:9090/api/v1/alerts | jq '.data.alerts[] | select(.labels.alertname=="LowDiskSpace")'

# Cleanup
rm /tmp/large_file_test.img
```

**Expected Results:**
```bash
# Before creating file:
Filesystem      Size  Used Avail Use% Mounted on
/dev/sda1        40G   15G   23G  40% /

# After creating 10GB file:
Filesystem      Size  Used Avail Use% Mounted on
/dev/sda1        40G   25G   13G  66% /

# Alert JSON:
{
  "labels": {
    "alertname": "LowDiskSpace",
    "instance": "192.168.56.126:9100",
    "mountpoint": "/",
    "severity": "warning"
  },
  "state": "firing",
  "value": "81.5",
  "annotations": {
    "description": "Disk usage on / is 81.5% (threshold: 80%)",
    "summary": "Low disk space on monitoring VM"
  },
}
```

---

### Alert Test 3: Memory > 90% for 5 minutes

**Command:**
```bash
# Run from app VM (192.168.56.121)
ssh -i ~/.vagrant.d/insecure_private_key vagrant@192.168.56.121

# Check current memory
free -h

# Trigger high memory usage (2 workers, 90% of total RAM, 10 minutes)
stress-ng --vm 2 --vm-bytes 90% --timeout 600s &

# Monitor memory usage
watch -n 2 'free -h | grep Mem'

# After 5 minutes, check alert
curl -s http://192.168.56.126:9090/api/v1/alerts | jq '.data.alerts[] | select(.labels.alertname=="HighMemoryUsage")'
```

**Expected Results:**
```bash
# free -h before stress:
              total        used        free      shared  buff/cache   available
Mem:           1.98Gi       300Mi       1.4Gi        12Mi       500Mi       2.4Gi

# free -h during stress:
              total        used        free      shared  buff/cache   available
Mem:           1.9Gi       1.6Gi       200Mi        12Mi       100Mi       150Mi

# Alert JSON:
{
  "labels": {
    "alertname": "HighMemoryUsage",
    "instance": "192.168.56.121:9100",
    "severity": "warning"
  },
  "state": "firing",
  "value": "92.3",
  "activeAt": "2026-01-22T10:25:00.000Z",
  "annotations": {
    "description": "Memory usage on 192.168.56.121 is 92.3% (threshold: 90%)",
    "summary": "High memory usage detected"
  }
}
```

---

### Alert Test 4: Container Restarts > 3 in 15 minutes

**Command:**
```bash
# Run from app VM (192.168.56.121)
ssh -i ~/.vagrant.d/insecure_private_key vagrant@192.168.56.121

# Create container that crashes repeatedly
sudo docker run -d --restart=always --name crash_test ubuntu /bin/bash -c "echo 'Starting...'; sleep 10; echo 'Crashing\!'; exit 1"

# Watch it restart
watch -n 5 'docker ps -a --filter name=crash_test --format "{{.Status}}" | head -1'

# After 3-5 minutes (4+ restarts), check alert
curl -s http://192.168.56.126:9090/api/v1/alerts | jq '.data.alerts[] | select(.labels.alertname=="ContainerRestarting")'

# Cleanup
sudo docker stop crash_test && sudo docker rm crash_test
```

**Expected Results:**
```bash
# Docker status showing restarts:
RestartCount: 5
Status: Restarting (1) 3 seconds ago

# docker ps -a showing crash pattern:
STATUS
Restarting (1) 5 seconds ago

# Prometheus alert:
{
  "labels": {
    "alertname": "ContainerRestarting",
    "container_label_com_docker_compose_service": "crash_test",
    "instance": "192.168.56.126:8088",
    "name": "crash_test",
    "severity": "warning"
  },
  "state": "firing",
  "value": "5",
  "annotations": {
    "description": "Container crash_test has restarted 5 times in the last 15 minutes",
    "summary": "Container frequently restarting"
  }
}
```

---

### Alert Test 5: Container Memory > 80% of limit

**Command:**
```bash
# Run from app VM (192.168.56.121)
ssh -i ~/.vagrant.d/insecure_private_key vagrant@192.168.56.121

# Run container with 512MB limit and stress memory to 450MB (88%)
sudo docker run -d --name memory_stress_test -m 512m ubuntu /bin/bash -c 'apt update >/dev/null 2>&1 && apt install -y stress-ng >/dev/null 2>&1 && stress-ng --vm 1 --vm-bytes 450M --vm-keep --timeout 600s'

# Monitor container memory
watch -n 5 'docker stats memory_stress_test --no-stream --format "{{.MemUsage}}"'

# Wait 2 minutes for metrics, then check alert
sleep 120
curl -s http://192.168.56.126:9090/api/v1/alerts | jq '.data.alerts[] | select(.labels.alertname=="ContainerHighMemoryUsage")'

# Cleanup
sudp docker stop memory_stress_test && docker rm memory_stress_test
```

**Expected Results:**
```bash
# docker stats output:
NAME                  MEM USAGE / LIMIT   MEM %
memory_stress_test    450MiB / 512MiB     87.89%

# Prometheus alert:
{
  "labels": {
    "alertname": "ContainerHighMemoryUsage",
    "name": "memory_stress_test",
    "instance": "192.168.56.126:8088",
    "severity": "warning"
  },
  "state": "firing",
  "value": "87.89",
  "annotations": {
    "description": "Container memory_stress_test is using 87.89% of its memory limit (threshold: 80%)",
    "summary": "Container high memory usage"
  },
  "activeAt": "2026-01-22T10:32:15.456Z"
}
```

---

### Alert Test 6: VM Becomes Unreachable

**Command:**
```bash
# Run from web1 VM (192.168.56.122)
ssh -i ~/.vagrant.d/insecure_private_key vagrant@192.168.56.122

# Bring down network interface (WARNING: will disconnect SSH)
sudo ip link set enp0s8 down

# From host machine, wait 1 minute then check alert
curl -s http://192.168.56.126:9090/api/v1/alerts | jq '.data.alerts[] | select(.labels.alertname=="InstanceDown")'

# Restore VM (need to use vagrant)
vagrant reload web1
```

**Expected Results:**
```json
// Prometheus targets showing target down:
{
  "health": "down",
  "scrapeUrl": "http://192.168.56.122:9100/metrics",
  "lastError": "Get \"http://192.168.56.122:9100/metrics\": dial tcp 192.168.56.122:9100: i/o timeout",
  "lastScrape": "2026-01-22T10:35:12.345Z",
  "lastScrapeDuration": 0
}

// Prometheus alert:
{
  "labels": {
    "alertname": "InstanceDown",
    "instance": "192.168.56.122:9100",
    "job": "node_exporter",
    "severity": "critical"
  },
  "state": "firing",
  "value": "0",
  "annotations": {
    "description": "Instance 192.168.56.122:9100 (web1) has been down for more than 1 minute",
    "summary": "Node Exporter instance down"
  },
  "activeAt": "2026-01-22T10:36:30.123Z"
}

// Alert fires quickly after 1 minute of downtime
// Critical severity triggers immediate notifications
```

---

### Alert Test 7: Elasticsearch Yellow/Red Status

**Command:**
```bash
# Run from monitoring VM (192.168.56.126)
ssh -i ~/.vagrant.d/insecure_private_key vagrant@192.168.56.126

# Check current Elasticsearch cluster health
curl http://192.168.56.126:9200/_cluster/health?pretty

# For multi-node cluster:
# Stop one Elasticsearch node to trigger yellow status
sudo docker stop elasticsearch-node-2

# Check status changed
curl http://192.168.56.126:9200/_cluster/health | jq '{status, number_of_nodes}'

# Check alert
curl -s http://192.168.56.126:9090/api/v1/alerts | jq '.data.alerts[] | select(.labels.alertname=="ElasticsearchClusterUnhealthy")'

# Restore node
sudo docker start elasticsearch-node-2
```

**Expected Result for Single-Node:**
```json
{
  "cluster_name": "docker-cluster",
  "status": "yellow",  // This is NORMAL for single-node
  "number_of_nodes": 1,
  "active_primary_shards": 4,
  "active_shards": 4,
  "relocating_shards": 0,
  "initializing_shards": 0,
  "unassigned_shards": 4  // Replicas can't be assigned (only 1 node)
}

// For multi-node: Alert fires when status becomes yellow or red
```