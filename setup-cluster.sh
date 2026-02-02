#!/bin/bash

################################################################################
# Cluster Chronicles - Complete Kubernetes Setup Script
# This script performs a complete deployment from zero to production-ready
################################################################################

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
CLUSTER_NAME="minikube"
CPUS=6
MEMORY=6144
DISK_SIZE="40g"
DRIVER="docker"

################################################################################
# Helper Functions
################################################################################

print_header() {
    echo -e "\n${BLUE}========================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}========================================${NC}\n"
}

print_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

print_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

wait_for_pods() {
    local namespace=$1
    local timeout=${2:-300}
    print_info "Waiting for pods in namespace '$namespace' to be ready (timeout: ${timeout}s)..."
    
    kubectl wait --for=condition=Ready pods --all -n "$namespace" --timeout="${timeout}s" 2>/dev/null || {
        print_warning "Some pods may still be starting in $namespace"
    }
}

check_prerequisites() {
    print_header "Checking Prerequisites"
    
    local missing=0
    
    # Check for required commands
    for cmd in docker kubectl minikube; do
        if ! command -v $cmd &> /dev/null; then
            print_error "$cmd is not installed"
            missing=1
        else
            print_success "$cmd is installed"
        fi
    done
    
    if [ $missing -eq 1 ]; then
        print_error "Please install missing prerequisites"
        exit 1
    fi
    
    # Check Docker is running
    if ! docker info &> /dev/null; then
        print_error "Docker is not running. Please start Docker."
        exit 1
    fi
    print_success "Docker is running"
}

cleanup_existing_cluster() {
    print_header "Cleaning Up Existing Cluster"
    
    # Check if minikube is running
    if minikube status &> /dev/null; then
        print_warning "Existing Minikube cluster found. Deleting..."
        minikube delete --purge
        print_success "Old cluster deleted"
    else
        print_info "No existing cluster found"
    fi
    
    # Clean up any stale kubectl configs
    kubectl config delete-context $CLUSTER_NAME &> /dev/null || true
    kubectl config delete-cluster $CLUSTER_NAME &> /dev/null || true
}

start_minikube() {
    print_header "Starting Minikube Cluster"
    
    print_info "Starting cluster with: $CPUS CPUs, ${MEMORY}MB RAM, ${DISK_SIZE} disk"
    minikube start \
        --cpus=$CPUS \
        --memory=$MEMORY \
        --disk-size=$DISK_SIZE \
        --driver=$DRIVER \
        --kubernetes-version=stable
    
    print_success "Minikube cluster started"
    
    # Verify cluster
    kubectl cluster-info
    kubectl get nodes
}

enable_addons() {
    print_header "Enabling Required Addons"
    
    minikube addons enable ingress
    print_success "Ingress addon enabled"
    
    minikube addons enable metrics-server
    print_success "Metrics-server addon enabled"
    
    # Wait for ingress controller to be ready
    print_info "Waiting for ingress controller..."
    kubectl wait --namespace ingress-nginx \
        --for=condition=ready pod \
        --selector=app.kubernetes.io/component=controller \
        --timeout=60s
    print_success "Ingress controller ready"
}

create_namespaces() {
    print_header "Creating Namespaces"
    
    kubectl apply -f k8s/namespaces/namespaces.yaml
    print_success "Namespaces created"
    
    kubectl get namespaces
}

create_secrets() {
    print_header "Creating Kubernetes Secrets"
    
    # Check if .env file exists
    if [ ! -f .env ]; then
        print_error ".env file not found!"
        echo ""
        echo -e "${YELLOW}Please create .env file with your configuration:${NC}"
        echo -e "  1. Copy the example file: ${GREEN}cp .env.example .env${NC}"
        echo -e "  2. Edit .env with your credentials: ${GREEN}nano .env${NC}"
        echo -e "  3. Run this script again"
        echo ""
        print_info "Required variables in .env file:"
        echo -e "    - JENKINS_ADMIN_ID"
        echo -e "    - JENKINS_ADMIN_PASSWORD"
        echo -e "    - GITEA_REPO_NAME"
        echo -e "    - GITEA_REPO_USERNAME"
        echo -e "    - GITEA_REPO_EMAIL"
        echo -e "    - GITEA_TOKEN"
        echo -e "    - SMTP_EMAIL"
        echo -e "    - SMTP_PASSWORD"
        echo -e "    - GRAFANA_ADMIN_USER"
        echo -e "    - GRAFANA_ADMIN_PASSWORD"
        echo ""
        exit 1
    fi
    
    # Source the .env file
    source .env
    
    print_info "Creating Jenkins secrets..."
    kubectl create secret generic jenkins-env \
        --from-literal=JENKINS_ADMIN_ID="${JENKINS_ADMIN_ID}" \
        --from-literal=JENKINS_ADMIN_PASSWORD="${JENKINS_ADMIN_PASSWORD}" \
        --from-literal=GITEA_REPO_NAME="${GITEA_REPO_NAME:-changeme}" \
        --from-literal=GITEA_REPO_USERNAME="${GITEA_REPO_USERNAME:-changeme}" \
        --from-literal=GITEA_REPO_EMAIL="${GITEA_REPO_EMAIL:-devops@example.com}" \
        --from-literal=GITEA_TOKEN="${GITEA_TOKEN:-changeme}" \
        --from-literal=SMTP_EMAIL="${SMTP_EMAIL:-admin@example.com}" \
        --from-literal=SMTP_PASSWORD="${SMTP_PASSWORD:-changeme}" \
        -n ci-cd \
        --dry-run=client -o yaml | kubectl apply -f - > /dev/null 2>&1
    print_success "Jenkins secrets created"

    print_info "Creating Alertmanager secrets..."
    # kubectl create secret generic alertmanager-env \
    #     --from-literal=SMTP_EMAIL="${SMTP_EMAIL:-admin@example.com}" \
    #     --from-literal=SMTP_PASSWORD="${SMTP_PASSWORD:-changeme}" \
    #     -n monitoring \
    #     --dry-run=client -o yaml | kubectl apply -f - > /dev/null 2>&1
    kubectl create secret generic smtp-email --from-literal=SMTP_EMAIL="${SMTP_EMAIL:-admin@example.com}" -n monitoring
    kubectl create secret generic smtp-password --from-literal=SMTP_PASSWORD="${SMTP_PASSWORD:-changeme}" -n monitoring
    print_success "Alertmanager secrets created"
    
    print_info "Creating Grafana secrets..."
    kubectl create secret generic grafana-admin \
        --from-literal=admin-user="${GRAFANA_ADMIN_USER:-admin}" \
        --from-literal=admin-password="${GRAFANA_ADMIN_PASSWORD:-123}" \
        -n monitoring \
        --dry-run=client -o yaml | kubectl apply -f - > /dev/null 2>&1
    print_success "Grafana secrets created"
    
    print_success "All secrets created successfully"
}

deploy_application() {
    print_header "Deploying Application"
    
    print_info "Applying application manifests..."
    kubectl apply -f k8s/application/
    print_success "Application manifests applied"
    
    wait_for_pods "application" 60
    
    kubectl get pods -n application
    kubectl get svc -n application
}

deploy_cicd() {
    print_header "Deploying CI/CD Pipeline"
    
    print_info "Creating persistent volumes..."
    kubectl apply -f k8s/ci-cd/jenkins-pv.yaml
    
    print_info "Applying CI/CD manifests..."
    kubectl apply -f k8s/ci-cd/
    print_success "CI/CD manifests applied"
    
    print_info "Waiting for Jenkins and Registry (this may take a few minutes)..."
    wait_for_pods "ci-cd" 180
    
    kubectl get pods -n ci-cd
    kubectl get svc -n ci-cd
}

deploy_monitoring() {
    print_header "Deploying Monitoring Stack"
    
    print_info "Creating persistent volumes..."
    kubectl apply -f k8s/monitoring/persistent-volumes.yaml
    
    print_info "Creating RBAC resources..."
    kubectl apply -f k8s/monitoring/prometheus-rbac.yaml
    
    print_info "Creating ConfigMaps..."
    kubectl apply -f k8s/monitoring/prometheus-config.yaml
    kubectl apply -f k8s/monitoring/prometheus-rules.yaml
    kubectl apply -f k8s/monitoring/alertmanager-config.yaml
    kubectl apply -f k8s/monitoring/grafana-datasources.yaml
    kubectl apply -f k8s/monitoring/grafana-dashboards-config.yaml
    kubectl apply -f k8s/monitoring/grafana-dashboards.yaml
    
    print_info "Deploying monitoring components..."
    kubectl apply -f k8s/monitoring/prometheus-deployment.yaml
    kubectl apply -f k8s/monitoring/prometheus-pvc.yaml
    kubectl apply -f k8s/monitoring/prometheus-service.yaml
    
    kubectl apply -f k8s/monitoring/alertmanager-deployment.yaml
    kubectl apply -f k8s/monitoring/alertmanager-service.yaml
    
    kubectl apply -f k8s/monitoring/grafana-deployment.yaml
    kubectl apply -f k8s/monitoring/grafana-pvc.yaml
    kubectl apply -f k8s/monitoring/grafana-service.yaml
    
    kubectl apply -f k8s/monitoring/node-exporter-daemonset.yaml
    kubectl apply -f k8s/monitoring/node-exporter-service.yaml

    kubectl apply -f k8s/monitoring/kube-state-metrics.yaml

    print_success "Monitoring manifests applied"
    
    print_info "Waiting for monitoring stack..."
    wait_for_pods "monitoring" 120
    
    kubectl get pods -n monitoring
    kubectl get svc -n monitoring
}

deploy_logging() {
    print_header "Deploying Logging Stack"
    
    print_info "Deploying Elasticsearch..."
    kubectl apply -f k8s/logging/elasticsearch-statefulset.yaml
    kubectl apply -f k8s/logging/elasticsearch-service.yaml
    kubectl apply -f k8s/logging/elasticsearch-exporter.yaml

    print_info "Waiting for Elasticsearch cluster (this may take a few minutes)..."
    sleep 30
    kubectl wait --for=condition=Ready pods -l app=elasticsearch -n logging --timeout=60s || {
        print_warning "Elasticsearch pods may still be initializing"
    }
    
    print_info "Deploying Fluent Bit..."
    kubectl apply -f k8s/logging/fluent-bit-daemonset.yaml
    kubectl apply -f k8s/logging/fluent-bit-config.yaml
    
    print_info "Deploying Kibana..."
    kubectl apply -f k8s/logging/kibana-deployment.yaml
    kubectl apply -f k8s/logging/kibana-service.yaml
    kubectl apply -f k8s/logging/kibana-setup.yaml
    kubectl apply -f k8s/logging/kibana-dashboards.yaml
    
    print_success "Logging manifests applied"
    
    wait_for_pods "logging" 240
    
    kubectl get pods -n logging
    kubectl get svc -n logging
}

deploy_network_policies() {
    print_header "Deploying Network Policies"
    local policies=(
        "k8s/application/network-policy.yaml"
        "k8s/ci-cd/network-policy.yaml"
        "k8s/monitoring/network-policy.yaml"
        "k8s/logging/network-policy.yaml"
    )
    local applied=0
    for policy in "${policies[@]}"; do
        if [ -f "$policy" ]; then
            print_info "Applying $policy..."
            kubectl apply -f "$policy"
            applied=1
        else
            print_warning "$policy not found."
        fi
    done
    if [ $applied -eq 1 ]; then
        print_success "Network policies applied"
    else
        print_warning "No network policy files found to apply."
    fi
}

verify_deployment() {
    print_header "Verifying Deployment"
    
    print_info "Checking all pods..."
    kubectl get pods --all-namespaces | grep -E "application|ci-cd|monitoring|logging"
    
    print_info "Checking services..."
    kubectl get svc --all-namespaces | grep -E "application|ci-cd|monitoring|logging"
    
    print_info "Checking PVCs..."
    kubectl get pvc --all-namespaces
    
    print_info "Checking ingress..."
    kubectl get ingress -n application
    
    # Count running pods
    local total_pods=$(kubectl get pods --all-namespaces --no-headers | grep -E "application|ci-cd|monitoring|logging" | wc -l)
    local running_pods=$(kubectl get pods --all-namespaces --no-headers | grep -E "application|ci-cd|monitoring|logging" | grep "Running" | wc -l)
    
    print_info "Pod Status: $running_pods/$total_pods running"
    
    if [ "$running_pods" -eq "$total_pods" ]; then
        print_success "All pods are running!"
    else
        print_warning "Some pods are not running yet. Check status with: kubectl get pods --all-namespaces"
    fi
}

test_connectivity() {
    print_header "Testing Connectivity"
    
    print_info "Testing backend service..."
    kubectl run test-backend --rm -i --restart=Never --image=curlimages/curl --timeout=30s -- \
        curl -s http://backend.application.svc.cluster.local:5000/metrics 2>&1 | head -5 && \
        print_success "Backend responding" || print_warning "Backend test failed"
    
    print_info "Testing Prometheus..."
    kubectl run test-prometheus --rm -i --restart=Never --image=curlimages/curl --timeout=30s -- \
        curl -s http://prometheus.monitoring.svc.cluster.local:9090/api/v1/status/config 2>&1 | grep -q "success" && \
        print_success "Prometheus responding" || print_warning "Prometheus test failed"
    
    print_info "Testing Elasticsearch..."
    kubectl run test-es --rm -i --restart=Never --image=curlimages/curl --timeout=30s -- \
        curl -s http://elasticsearch.logging.svc.cluster.local:9200/_cluster/health 2>&1 | grep -q "green\|yellow" && \
        print_success "Elasticsearch responding" || print_warning "Elasticsearch test failed"
}

display_access_info() {
    print_header "Cluster Access Information"
    
    local minikube_ip=$(minikube ip)
    
    echo -e "${GREEN}Cluster is ready!${NC}\n"
    echo -e "Minikube IP: ${YELLOW}$minikube_ip${NC}\n"
    
    echo -e "${BLUE}Application:${NC}"
    echo -e "  Frontend: http://$minikube_ip:$(kubectl get svc -n ingress-nginx ingress-nginx-controller -o jsonpath='{.spec.ports[0].nodePort}')"
    echo -e "  Backend:  Use port-forward: kubectl port-forward svc/backend 5000:5000 -n application\n"
    
    echo -e "${BLUE}CI/CD:${NC}"
    echo -e "  Jenkins:  http://$minikube_ip:$(kubectl get svc -n ci-cd jenkins -o jsonpath='{.spec.ports[0].nodePort}')"
    echo -e "  Registry: $minikube_ip:$(kubectl get svc -n ci-cd docker-registry -o jsonpath='{.spec.ports[0].nodePort}')\n"
    
    echo -e "${BLUE}Monitoring:${NC}"
    echo -e "  Prometheus:   http://$minikube_ip:$(kubectl get svc -n monitoring prometheus -o jsonpath='{.spec.ports[0].nodePort}')"
    echo -e "  Grafana:      http://$minikube_ip:$(kubectl get svc -n monitoring grafana -o jsonpath='{.spec.ports[0].nodePort}')"
    echo -e "  Alertmanager: http://$minikube_ip:$(kubectl get svc -n monitoring alertmanager -o jsonpath='{.spec.ports[0].nodePort}')\n"
    
    echo -e "${BLUE}Logging:${NC}"
    echo -e "  Kibana:        http://$minikube_ip:$(kubectl get svc -n logging kibana -o jsonpath='{.spec.ports[0].nodePort}')"
    echo -e "  Elasticsearch: http://$minikube_ip:$(kubectl get svc -n logging elasticsearch-http -o jsonpath='{.spec.ports[0].nodePort}')\n"
    
    echo -e "${BLUE}Useful Commands:${NC}"
    echo -e "  View all pods:        ${YELLOW}kubectl get pods --all-namespaces${NC}"
    echo -e "  View all services:    ${YELLOW}kubectl get svc --all-namespaces${NC}"
    echo -e "  Get cluster IP:       ${YELLOW}minikube ip${NC}"
    echo -e "  Access Grafana UI:    ${YELLOW}minikube service grafana -n monitoring${NC}"
    echo -e "  Port-forward backend: ${YELLOW}kubectl port-forward svc/backend 5000:5000 -n application${NC}"
    echo -e "  View logs:            ${YELLOW}kubectl logs <pod-name> -n <namespace>${NC}\n"
    
    echo -e "${BLUE}Add to /etc/hosts for ingress:${NC}"
    echo -e "  ${YELLOW}echo \"$minikube_ip app.local\" | sudo tee -a /etc/hosts${NC}\n"
}

################################################################################
# Main Script
################################################################################

main() {
    local start_time=$(date +%s)
    
    print_header "Cluster Chronicles - Complete Setup"
    echo -e "This script will:"
    echo -e "  1. Remove existing Minikube cluster (if any)"
    echo -e "  2. Start fresh Minikube cluster"
    echo -e "  3. Create namespaces and secrets"
    echo -e "  4. Deploy all components (Application, CI/CD, Monitoring, Logging)"
    echo -e "  5. Verify deployment"
    echo -e "\nEstimated time: 10-15 minutes\n"
    
    read -p "Continue? (y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_warning "Setup cancelled"
        exit 0
    fi
    
    # Execute setup steps
    check_prerequisites
    cleanup_existing_cluster
    start_minikube
    enable_addons
    create_namespaces
    create_secrets
    deploy_application
    deploy_cicd
    deploy_monitoring
    deploy_logging
    deploy_network_policies
    
    # Wait a bit for everything to stabilize
    print_info "Waiting 30 seconds for services to stabilize..."
    sleep 30
    
    verify_deployment
    test_connectivity
    display_access_info
    
    local end_time=$(date +%s)
    local duration=$((end_time - start_time))
    local minutes=$((duration / 60))
    local seconds=$((duration % 60))
    
    print_header "Setup Complete!"
    print_success "Total time: ${minutes}m ${seconds}s"
    
    echo -e "\n${GREEN}🎉 Cluster Chronicles is ready!${NC}"
    echo -e "Check ${BLUE}LIVE_TEST_REPORT.md${NC} for detailed verification\n"
}

# Run main function
main "$@"
