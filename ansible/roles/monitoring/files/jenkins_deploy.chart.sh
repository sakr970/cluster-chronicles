# !/usr/bin/env bash
# Netdata Jenkins deployment metric collector

# Metrics file location
METRICS_FILE="/tmp/jenkins_metrics.txt"

# Chart update interval in seconds
jenkins_deploy_update_every=5

# Function to check if Jenkins is running
jenkins_deploy_check() {
    # check if metrics file exists
    [ -f "${METRICS_FILE}" ] || return 1
    return 0
}

# Function to create charts (called once at startup)
jenkins_deploy_create() {
    # Deployment status chart (0=failed, 1=success, 2=in_progress)
    cat << EOF
    CHART jenkins.deployment_status '' 'Jenkins Deployment Status' 'Status' 'CI/CD' jenkins.status line $((jenkins_deploy_update_every * 1000)) $jenkins_deploy_update_every
    DIMENSION status 'Status' absolute 1 1

    CHART jenkins.deployment_version '' 'Jenkins Version' 'version' 'CI/CD' jenkins.version line $((jenkins_deploy_update_every * 1000)) $jenkins_deploy_update_every
    DIMENSION version 'Version' absolute 1 1

    CHART jenkins.build_duration '' 'Build Duration' 'seconds' 'CI/CD' jenkins.duration area $((jenkins_deploy_update_every * 1000)) $jenkins_deploy_update_every
    DIMENSION duration 'Duration' absolute 1 1

    CHART jenkins.health_checks '' 'Service Health' 'status' 'CI/CD' jenkins.health line $((jenkins_deploy_update_every * 1000)) $jenkins_deploy_update_every
    DIMENSION backend_health 'Backend' absolute 1 1
    DIMENSION frontend_health 'Frontend' absolute 1 1
EOF
    return 0
}

# Function to update charts
jenkins_deploy_update() {
    local status=0
    local version=0
    local duration=0
    local backend_health=0
    local frontend_health=0

    # Read metrics from file
    if [ -f "${METRICS_FILE}" ]; then
        while IFS='=' read -r key value; do
            case "$key" in
                deployment_status) status=$value ;;
                deployment_version) version=$value ;;
                build_duration) duration=$value ;;
                backend_health) backend_health=$value ;;
                frontend_health) frontend_health=$value ;;
            esac
        done < "${METRICS_FILE}"
    fi

    # Send metrics to Netdata
    cat << EOF
    BEGIN jenkins.deployment_status
    SET status = $status
    END

    BEGIN jenkins.deployment_version
    SET version = $version
    END

    BEGIN jenkins.build_duration
    SET duration = $duration
    END

    BEGIN jenkins.health_checks
    SET backend_health = $backend_health
    SET frontend_health = $frontend_health
    END

EOF
    return 0
}