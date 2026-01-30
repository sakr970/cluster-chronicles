pipeline {
    agent {
        kubernetes {
            yaml '''
apiVersion: v1
kind: Pod
metadata:
  labels:
    app: jenkins-agent
spec:
  serviceAccountName: jenkins-sa
  containers:
  - name: kubectl
    image: alpine/k8s:1.28.4
    command:
    - cat
    tty: true
    workingDir: /home/jenkins/agent
  - name: docker
    image: docker:dind
    securityContext:
      privileged: true
    env:
    - name: DOCKER_TLS_CERTDIR
      value: ""
    command:
    - dockerd
    - --host=unix:///var/run/docker.sock
    - --host=tcp://0.0.0.0:2375
    - --insecure-registry=docker-registry.ci-cd.svc.cluster.local:5000
    - --insecure-registry=10.100.200.100:5000
    workingDir: /home/jenkins/agent
'''
        }
    }

    environment {
        // Registry configuration - in-cluster registry
        REGISTRY_URL = 'docker-registry.ci-cd.svc.cluster.local:5000'
        REGISTRY_IP = '10.100.200.100:5000'  // Fixed ClusterIP for kubelet
        BACKEND_IMAGE = "${REGISTRY_URL}/diagnostic_backend"
        FRONTEND_IMAGE = "${REGISTRY_URL}/diagnostic_frontend"
        BACKEND_IMAGE_IP = "${REGISTRY_IP}/diagnostic_backend"
        FRONTEND_IMAGE_IP = "${REGISTRY_IP}/diagnostic_frontend"
        
        // Kubernetes namespace
        APP_NAMESPACE = 'application'
        
        // Git commit SHA for image tagging
        GIT_COMMIT_SHORT = sh(
            script: "git rev-parse --short HEAD",
            returnStdout: true
        ).trim()
    }
    
    stages {
        stage('Checkout') {
            steps {
                echo 'Checking out code from Gitea...'
                checkout scm
            }
        }

        stage('Build Images') {
            steps {
                echo 'Building Docker images...'
                container('docker') {
                    sh '''
                        # Wait for docker daemon to be ready
                        while ! docker info > /dev/null 2>&1; do
                            echo "Waiting for Docker daemon..."
                            sleep 2
                        done
                        
                        echo "Building backend image..."
                        docker build -t ${BACKEND_IMAGE}:${GIT_COMMIT_SHORT} \
                                     -t ${BACKEND_IMAGE}:latest \
                                     ./docker/backend/
                        
                        echo "Building frontend image..."
                        docker build -t ${FRONTEND_IMAGE}:${GIT_COMMIT_SHORT} \
                                     -t ${FRONTEND_IMAGE}:latest \
                                     ./docker/frontend/
                    '''
                }
                echo 'Images built successfully'
            }
        }
        
        stage('Push to Registry') {
            steps {
                echo 'Pushing images to local registry...'
                container('docker') {
                    sh '''
                        echo "Pushing backend image..."
                        docker push ${BACKEND_IMAGE}:${GIT_COMMIT_SHORT}
                        docker push ${BACKEND_IMAGE}:latest
                        
                        echo "Pushing frontend image..."
                        docker push ${FRONTEND_IMAGE}:${GIT_COMMIT_SHORT}
                        docker push ${FRONTEND_IMAGE}:latest
                    '''
                }
                echo 'Images pushed to registry'
            }
        }
        
        stage('Deploy to Kubernetes') {
            steps {
                echo 'Deploying to Kubernetes cluster...'
                container('kubectl') {
                    sh '''
                        echo "Applying Kubernetes manifests..."
                        kubectl apply -f k8s/application/ -n ${APP_NAMESPACE}
                        
                        echo "Updating deployments with new images..."
                        kubectl set image deployment/backend backend=${BACKEND_IMAGE_IP}:${GIT_COMMIT_SHORT} -n ${APP_NAMESPACE}
                        kubectl set image deployment/frontend frontend=${FRONTEND_IMAGE_IP}:${GIT_COMMIT_SHORT} -n ${APP_NAMESPACE}
                        
                        echo "Waiting for rollout to complete..."
                        kubectl rollout status deployment/backend -n ${APP_NAMESPACE} --timeout=120s
                        kubectl rollout status deployment/frontend -n ${APP_NAMESPACE} --timeout=120s
                    '''
                }
                echo 'Deployment completed'
            }
        }
        
        stage('Verify Deployment') {
            steps {
                echo 'Verifying deployment...'
                container('kubectl') {
                    sh '''
                        echo "=== Deployment Status ==="
                        kubectl get deployments -n ${APP_NAMESPACE}
                        
                        echo ""
                        echo "=== Pod Status ==="
                        kubectl get pods -n ${APP_NAMESPACE}
                        
                        echo ""
                        echo "=== Services ==="
                        kubectl get services -n ${APP_NAMESPACE}
                        
                        echo ""
                        echo "=== Ingress ==="
                        kubectl get ingress -n ${APP_NAMESPACE}
                    '''
                }
                echo 'All services verified and running!'
            }
        }
    }
    
    post {
        success {
                echo 'Pipeline completed successfully!'
                script {
                    echo "Deployed version: ${env.GIT_COMMIT_SHORT}"
                    echo "Backend Image: ${env.BACKEND_IMAGE}:${env.GIT_COMMIT_SHORT}"
                    echo "Frontend Image: ${env.FRONTEND_IMAGE}:${env.GIT_COMMIT_SHORT}"
                }
                emailext (
                    subject: "Jenkins Success: ${env.JOB_NAME} #${env.BUILD_NUMBER}",
                    body: "Build succeeded!\nSee details: ${env.BUILD_URL}",
                    to: defaultRecipients("${SMTP_EMAIL}")
                )
        }
        failure {
                echo 'Pipeline failed!'
                script {
                    echo "Failed at version: ${env.GIT_COMMIT_SHORT ?: 'unknown'}"
                }
                emailext (
                    subject: "Jenkins Failure: ${env.JOB_NAME} #${env.BUILD_NUMBER}",
                    body: "Build failed!\nSee details: ${env.BUILD_URL}",
                    to: defaultRecipients("${SMTP_EMAIL}")
                )
        }
        always {
            echo 'Pipeline finished'
        }
    }
}
