pipeline {
    agent any
    
    environment {
        // Docker binary path in Jenkins container
        DOCKER = '/var/jenkins_home/docker'
        
        // Registry configuration
        REGISTRY_URL = '192.168.56.125:5000'
        BACKEND_IMAGE = "${REGISTRY_URL}/diagnostic_backend"
        FRONTEND_IMAGE = "${REGISTRY_URL}/diagnostic_frontend"
        
        // Git commit SHA for image tagging
        GIT_COMMIT_SHORT = sh(
            script: "git rev-parse --short HEAD",
            returnStdout: true
        ).trim()
        
        // Deployment targets
        APP_SERVER = '192.168.56.121'
        WEB1_SERVER = '192.168.56.122'
        WEB2_SERVER = '192.168.56.123'

        // SMTP email for notifications
        SMTP_EMAIL = 'tipink707@gmail.com'

        BUILD_START_TIME = sh(script: 'date +%s', returnStdout: true).trim()
    }
    
    stages {
        
        stage('Checkout') {
            steps {
                echo 'Checking out code from Gitea...'
                checkout scm
            }
        }

        stage('Initialize Metrics') {
            steps {
                script {
                    sh """
                        echo "deployment_status=2" > /tmp/jenkins_metrics.txt
                        echo "deployment_version=${GIT_COMMIT_SHORT}" >> /tmp/jenkins_metrics.txt
                        echo "build_duration=0" >> /tmp/jenkins_metrics.txt
                        echo "backend_health=0" >> /tmp/jenkins_metrics.txt
                        echo "frontend_health=0" >> /tmp/jenkins_metrics.txt
                    """
                }
            }
        }
        
        stage('Build Images') {
            steps {
                echo 'Building Docker images...'
                script {
                    // Build backend image
                    sh """
                        ${DOCKER} build -t ${BACKEND_IMAGE}:${GIT_COMMIT_SHORT} \
                                     -t ${BACKEND_IMAGE}:latest \
                                     ./docker/backend/
                    """
                    
                    // Build frontend image
                    sh """
                        ${DOCKER} build -t ${FRONTEND_IMAGE}:${GIT_COMMIT_SHORT} \
                                     -t ${FRONTEND_IMAGE}:latest \
                                     ./docker/frontend/
                    """
                }
                echo 'Images built successfully'
            }
        }
        
        stage('Test') {
            parallel {
                stage('Backend Tests') {
                    stages {
                        stage('Backend: Lint') {
                            steps {
                                echo 'Running backend linting...'
                                script {
                                    sh """
                                        cd docker/backend
                                        npm install
                                        npm ci
                                        npm run lint || echo "Linting issues found - please fix"
                                    """
                                }
                            }
                        }
                        stage('Backend: Unit Tests') {
                            steps {
                                echo 'Running backend unit tests...'
                                script {
                                    sh """
                                        cd docker/backend
                                        npm run test:unit
                                    """
                                }
                            }
                        }
                        stage('Backend: Integration Tests') {
                            steps {
                                echo 'Running backend integration tests...'
                                script {
                                    sh """
                                        cd docker/backend
                                        npm run test:integration
                                    """
                                }
                            }
                        }
                        stage('Backend: Security Audit') {
                            steps {
                                echo 'Running backend security audit...'
                                script {
                                    sh """
                                        cd docker/backend
                                        npm run security || echo "Security vulnerabilities found - review required"
                                    """
                                }
                            }
                        }
                    }
                }
                
                stage('Frontend Tests') {
                    stages {
                        stage('Frontend: Lint') {
                            steps {
                                echo 'Running frontend linting...'
                                script {
                                    sh """
                                        cd docker/frontend
                                        npm install
                                        npm ci
                                        npm run lint || echo "Frontend linting issues found - please fix"
                                    """
                                }
                            }
                        }
                        stage('Frontend: Unit Tests') {
                            steps {
                                echo 'Running frontend unit tests...'
                                script {
                                    sh """
                                        cd docker/frontend
                                        npm run test:unit
                                    """
                                }
                            }
                        }
                        stage('Frontend: Integration Tests') {
                            steps {
                                echo 'Running frontend integration tests...'
                                script {
                                    sh """
                                        cd docker/frontend
                                        npm run test:integration
                                    """
                                }
                            }
                        }
                        stage('Frontend: Security Audit') {
                            steps {
                                echo 'Running frontend security audit...'
                                script {
                                    sh """
                                        cd docker/frontend
                                        npm run security || echo "Frontend security vulnerabilities found - review required"
                                    """
                                }
                            }
                        }
                    }
                }
            }
            post {
                always {
                    echo 'Collecting test reports...'
                    // Publish test results and coverage
                    script {
                        sh """
                            echo "Test coverage report available in docker/backend/coverage/"
                        """
                    }
                }
            }
        }
        
        stage('Push to Registry') {
            steps {
                echo 'Pushing images to local registry...'
                script {
                    // Push both tags (commit SHA and latest)
                    sh """
                        ${DOCKER} push ${BACKEND_IMAGE}:${GIT_COMMIT_SHORT}
                        ${DOCKER} push ${BACKEND_IMAGE}:latest
                        ${DOCKER} push ${FRONTEND_IMAGE}:${GIT_COMMIT_SHORT}
                        ${DOCKER} push ${FRONTEND_IMAGE}:latest
                    """
                }
                echo 'Images pushed to registry'
            }
        }
        
        stage('Deploy to App Server') {
            steps {
                echo 'Deploying backend to app server...'
                script {
                    sshagent(credentials: ['deploy-ssh-key']) {
                        sh """
                            ssh -o StrictHostKeyChecking=no devops@${APP_SERVER} '
                                # Pull new image
                                docker pull ${BACKEND_IMAGE}:latest
                                
                                # Stop and remove old container
                                docker stop diagnostic_backend || true
                                docker rm diagnostic_backend || true
                                
                                # Start new container
                                docker run -d \
                                    --name diagnostic_backend \
                                    --restart always \
                                    -p 5000:5000 \
                                    -e NODE_ENV=production \
                                    ${BACKEND_IMAGE}:latest
                                
                                # Wait and verify
                                sleep 5
                                curl -f http://localhost:5000/metrics || exit 1
                            '
                        """
                    }
                }
                echo 'Backend deployed successfully'
            }
        }
        
        stage('Deploy to Web Servers') {
            parallel {
                stage('Deploy to Web1') {
                    steps {
                        echo 'Deploying frontend to web1...'
                        script {
                            sshagent(credentials: ['deploy-ssh-key']) {
                                sh """
                                    ssh -o StrictHostKeyChecking=no devops@${WEB1_SERVER} '
                                        docker pull ${FRONTEND_IMAGE}:latest
                                        docker stop diagnostic_frontend || true
                                        docker rm diagnostic_frontend || true
                                        docker run -d \
                                            --name diagnostic_frontend \
                                            --restart always \
                                            -p 3000:3000 \
                                            -e BACKEND_URL=http://${APP_SERVER}:5000/metrics-old \
                                            ${FRONTEND_IMAGE}:latest
                                        sleep 5
                                        curl -f http://localhost:3000/ || exit 1
                                    '
                                """
                            }
                        }
                        echo 'Frontend deployed to web1'
                    }
                }
                
                stage('Deploy to Web2') {
                    steps {
                        echo 'Deploying frontend to web2...'
                        script {
                            sshagent(credentials: ['deploy-ssh-key']) {
                                sh """
                                    ssh -o StrictHostKeyChecking=no devops@${WEB2_SERVER} '
                                        docker pull ${FRONTEND_IMAGE}:latest
                                        docker stop diagnostic_frontend || true
                                        docker rm diagnostic_frontend || true
                                        docker run -d \
                                            --name diagnostic_frontend \
                                            --restart always \
                                            -p 3000:3000 \
                                            -e BACKEND_URL=http://${APP_SERVER}:5000/metrics-old \
                                            ${FRONTEND_IMAGE}:latest
                                        sleep 5
                                        curl -f http://localhost:3000/ || exit 1
                                    '
                                """
                            }
                        }
                        echo 'Frontend deployed to web2'
                    }
                }
            }
        }
        
        stage('Verify Deployment') {
            steps {
                echo 'Verifying deployment...'
                script {
                    // Verify all endpoints are accessible
                    sh """
                        echo "Checking backend..."
                        curl -f http://${APP_SERVER}:5000/metrics
                        
                        echo "Checking frontend web1..."
                        curl -f http://${WEB1_SERVER}:3000/
                        
                        echo "Checking frontend web2..."
                        curl -f http://${WEB2_SERVER}:3000/
                    """
                }
                echo 'All services verified and running!'

                sh '''
                    echo "deployment_status=1" > /tmp/jenkins_metrics.txt
                    echo "backend_health=1" >> /tmp/jenkins_metrics.txt
                    echo "frontend_health=1" >> /tmp/jenkins_metrics.txt
                '''
            }
        }

        stage('Deploy Monitoring Agents') {
            steps {
                echo 'Deploying monitoring and logging agents to all servers...'
                script {
                    sshagent(credentials: ['deploy-ssh-key']) {
                        sh """
                            # Deploy Node Exporter and Filebeat to all VMs
                            ansible-playbook -i ansible/inventories/vagrant.ini ansible/site.yml \\
                                --tags node_exporter,filebeat \\
                                --limit all \\
                                || echo "Warning: Some agents may have failed to deploy"
                            
                            # Verify Node Exporter is running on app server
                            ssh -o StrictHostKeyChecking=no devops@${APP_SERVER} 'docker ps | grep node-exporter'
                            
                            # Verify metrics endpoint
                            curl -f http://${APP_SERVER}:9100/metrics | head -n 5
                            
                            echo "Monitoring agents deployed successfully"
                        """
                    }
                }
            }
        }
    }
    
    post {
        success {
            echo 'Pipeline completed successfully!'
            echo "Deployed version: ${GIT_COMMIT_SHORT}"
            emailext (
                subject: "SUCCESS: ${env.JOB_NAME} - Build #${env.BUILD_NUMBER}",
                body: """
                    <html>
                    <body style="font-family: Arial, sans-serif;">
                        <h2 style="color: #28a745;">Build Successful!</h2>
                        <table style="border-collapse: collapse; width: 100%;">
                            <tr>
                                <td style="padding: 8px; border: 1px solid #ddd;"><b>Project:</b></td>
                                <td style="padding: 8px; border: 1px solid #ddd;">${env.JOB_NAME}</td>
                            </tr>
                            <tr>
                                <td style="padding: 8px; border: 1px solid #ddd;"><b>Build Number:</b></td>
                                <td style="padding: 8px; border: 1px solid #ddd;">#${env.BUILD_NUMBER}</td>
                            </tr>
                            <tr>
                                <td style="padding: 8px; border: 1px solid #ddd;"><b>Build URL:</b></td>
                                <td style="padding: 8px; border: 1px solid #ddd;"><a href="${env.BUILD_URL}">${env.BUILD_URL}</a></td>
                            </tr>
                            <tr>
                                <td style="padding: 8px; border: 1px solid #ddd;"><b>Deployed Version:</b></td>
                                <td style="padding: 8px; border: 1px solid #ddd;">${GIT_COMMIT_SHORT}</td>
                            </tr>
                            <tr>
                                <td style="padding: 8px; border: 1px solid #ddd;"><b>Duration:</b></td>
                                <td style="padding: 8px; border: 1px solid #ddd;">${currentBuild.durationString}</td>
                            </tr>
                        </table>
                        <br>
                        <p>All services deployed and verified successfully!</p>
                        <ul>
                            <li>Backend: http://${APP_SERVER}:5000/metrics</li>
                            <li>Frontend Web1: http://${WEB1_SERVER}:3000/</li>
                            <li>Frontend Web2: http://${WEB2_SERVER}:3000/</li>
                        </ul>
                    </body>
                    </html>
                """,
                to: "${SMTP_EMAIL}",
                mimeType: 'text/html'
            )
        }
        failure {
            echo 'Pipeline failed!'
            echo "Failed at version: ${GIT_COMMIT_SHORT}"
            
            // Update metrics
            sh '''
                echo "deployment_status=0" > /tmp/jenkins_metrics.txt
            '''
            
            emailext (
                subject: "FAILURE: ${env.JOB_NAME} - Build #${env.BUILD_NUMBER}",
                body: """
                    <html>
                    <body style="font-family: Arial, sans-serif;">
                        <h2 style="color: #dc3545;">Build Failed!</h2>
                        <table style="border-collapse: collapse; width: 100%;">
                            <tr>
                                <td style="padding: 8px; border: 1px solid #ddd;"><b>Project:</b></td>
                                <td style="padding: 8px; border: 1px solid #ddd;">${env.JOB_NAME}</td>
                            </tr>
                            <tr>
                                <td style="padding: 8px; border: 1px solid #ddd;"><b>Build Number:</b></td>
                                <td style="padding: 8px; border: 1px solid #ddd;">#${env.BUILD_NUMBER}</td>
                            </tr>
                            <tr>
                                <td style="padding: 8px; border: 1px solid #ddd;"><b>Build URL:</b></td>
                                <td style="padding: 8px; border: 1px solid #ddd;"><a href="${env.BUILD_URL}">${env.BUILD_URL}</a></td>
                            </tr>
                            <tr>
                                <td style="padding: 8px; border: 1px solid #ddd;"><b>Failed Version:</b></td>
                                <td style="padding: 8px; border: 1px solid #ddd;">${GIT_COMMIT_SHORT}</td>
                            </tr>
                            <tr>
                                <td style="padding: 8px; border: 1px solid #ddd;"><b>Duration:</b></td>
                                <td style="padding: 8px; border: 1px solid #ddd;">${currentBuild.durationString}</td>
                            </tr>
                        </table>
                        <br>
                        <h3>Action Required:</h3>
                        <ol>
                            <li>Check the <a href="${env.BUILD_URL}console">console output</a> for error details</li>
                            <li>Review recent code changes</li>
                            <li>Fix the issue and push again, or run rollback if needed</li>
                        </ol>
                        <br>
                        <h4>Console Output (last 50 lines):</h4>
                        <pre style="background-color: #f4f4f4; padding: 10px; border-radius: 5px; overflow-x: auto;">\${BUILD_LOG, maxLines=50}</pre>
                    </body>
                    </html>
                """,
                to: "${SMTP_EMAIL}",
                mimeType: 'text/html'
            )
        }
        unstable {
            echo 'Pipeline is unstable (tests may have failed)'
            emailext (
                subject: "UNSTABLE: ${env.JOB_NAME} - Build #${env.BUILD_NUMBER}",
                body: """
                    <html>
                    <body style="font-family: Arial, sans-serif;">
                        <h2 style="color: #ffc107;">Build Unstable!</h2>
                        <p>The build completed but some tests failed or the build is unstable.</p>
                        <table style="border-collapse: collapse; width: 100%;">
                            <tr>
                                <td style="padding: 8px; border: 1px solid #ddd;"><b>Project:</b></td>
                                <td style="padding: 8px; border: 1px solid #ddd;">${env.JOB_NAME}</td>
                            </tr>
                            <tr>
                                <td style="padding: 8px; border: 1px solid #ddd;"><b>Build Number:</b></td>
                                <td style="padding: 8px; border: 1px solid #ddd;">#${env.BUILD_NUMBER}</td>
                            </tr>
                            <tr>
                                <td style="padding: 8px; border: 1px solid #ddd;"><b>Build URL:</b></td>
                                <td style="padding: 8px; border: 1px solid #ddd;"><a href="${env.BUILD_URL}">${env.BUILD_URL}</a></td>
                            </tr>
                        </table>
                        <br>
                        <p>Please review the test results and fix any issues.</p>
                    </body>
                    </html>
                """,
                to: "${SMTP_EMAIL}",
                mimeType: 'text/html'
            )
        }
        always {
            echo 'Cleaning up...'
            // Clean up old images to save space
            sh '''
                docker image prune -f
            '''
            
            // Update build duration metric
            script {
                def buildDuration = (currentBuild.duration / 1000).toInteger()
                sh """
                    sed -i 's/build_duration=.*/build_duration=${buildDuration}/' /tmp/jenkins_metrics.txt || true
                """
            }
        }
    }
}
