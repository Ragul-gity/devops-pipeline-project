pipeline {
    agent any
    
    environment {
        DOCKER_REGISTRY = '${JENKINS_IP}:5000'
        IMAGE_NAME = 'devops-pipeline-app'
        IMAGE_TAG = "${BUILD_NUMBER}"
        SONARQUBE_SERVER = 'SonarQube'
        MINIKUBE_IP = credentials('minikube-ip')
        KUBECONFIG = credentials('kubeconfig')
    }
    
    tools {
        nodejs '18'
    }
    
    stages {
        stage('Checkout') {
            steps {
                echo 'Checking out source code from GitHub...'
                checkout scm
                
                script {
                    // Get commit information
                    env.GIT_COMMIT_MSG = sh(
                        script: 'git log -1 --pretty=%B',
                        returnStdout: true
                    ).trim()
                    env.GIT_AUTHOR = sh(
                        script: 'git log -1 --pretty=%an',
                        returnStdout: true
                    ).trim()
                }
                
                echo "Commit: ${env.GIT_COMMIT_MSG}"
                echo "Author: ${env.GIT_AUTHOR}"
            }
        }
        
        stage('Install Dependencies') {
            steps {
                echo 'Installing Node.js dependencies...'
                dir('app') {
                    sh 'npm ci'
                }
            }
        }
        
        stage('Run Tests') {
            steps {
                echo 'Running unit tests...'
                dir('app') {
                    sh 'npm test -- --coverage --watchAll=false'
                }
            }
            post {
                always {
                    dir('app') {
                        // Publish test results
                        publishTestResults testResultsPattern: 'coverage/lcov.info'
                        
                        // Archive test artifacts
                        archiveArtifacts artifacts: 'coverage/**/*', fingerprint: true
                    }
                }
            }
        }
        
        stage('SonarQube Analysis') {
            steps {
                echo 'Running SonarQube code analysis...'
                dir('app') {
                    script {
                        def scannerHome = tool 'SonarQube Scanner'
                        withSonarQubeEnv('SonarQube') {
                            sh """
                                ${scannerHome}/bin/sonar-scanner \
                                -Dsonar.projectKey=devops-pipeline-app \
                                -Dsonar.projectName='DevOps Pipeline App' \
                                -Dsonar.projectVersion=${BUILD_NUMBER} \
                                -Dsonar.sources=. \
                                -Dsonar.exclusions=node_modules/**,coverage/**,__tests__/** \
                                -Dsonar.javascript.lcov.reportPaths=coverage/lcov.info \
                                -Dsonar.testExecutionReportPaths=coverage/test-reporter.xml
                            """
                        }
                    }
                }
            }
        }
        
        stage('Quality Gate') {
            steps {
                echo 'Waiting for SonarQube Quality Gate...'
                timeout(time: 5, unit: 'MINUTES') {
                    script {
                        def qg = waitForQualityGate()
                        if (qg.status != 'OK') {
                            echo "Quality Gate failed: ${qg.status}"
                            echo "Quality Gate URL: ${env.SONAR_HOST_URL}/dashboard?id=devops-pipeline-app"
                            
                            // Send notification about quality gate failure
                            emailext (
                                subject: "Quality Gate Failed - Build #${BUILD_NUMBER}",
                                body: """
                                    Quality Gate Status: ${qg.status}
                                    
                                    Project: devops-pipeline-app
                                    Build: #${BUILD_NUMBER}
                                    Commit: ${env.GIT_COMMIT_MSG}
                                    Author: ${env.GIT_AUTHOR}
                                    
                                    Please check the SonarQube dashboard for details:
                                    ${env.SONAR_HOST_URL}/dashboard?id=devops-pipeline-app
                                    
                                    Fix the code quality issues and trigger a new build.
                                """,
                                to: "${env.CHANGE_AUTHOR_EMAIL}",
                                attachLog: true
                            )
                            
                            error "Pipeline aborted due to quality gate failure: ${qg.status}"
                        } else {
                            echo "Quality Gate passed successfully!"
                        }
                    }
                }
            }
        }
        
        stage('Build Docker Image') {
            steps {
                echo 'Building Docker image...'
                dir('app') {
                    script {
                        // Build the Docker image
                        def image = docker.build("${IMAGE_NAME}:${IMAGE_TAG}")
                        
                        // Tag the image for registry
                        sh "docker tag ${IMAGE_NAME}:${IMAGE_TAG} ${DOCKER_REGISTRY}/${IMAGE_NAME}:${IMAGE_TAG}"
                        sh "docker tag ${IMAGE_NAME}:${IMAGE_TAG} ${DOCKER_REGISTRY}/${IMAGE_NAME}:latest"
                        
                        echo "Docker image built successfully: ${IMAGE_NAME}:${IMAGE_TAG}"
                    }
                }
            }
        }
        
        stage('Push to Registry') {
            steps {
                echo 'Pushing Docker image to registry...'
                script {
                    // Push to local Docker registry
                    sh "docker push ${DOCKER_REGISTRY}/${IMAGE_NAME}:${IMAGE_TAG}"
                    sh "docker push ${DOCKER_REGISTRY}/${IMAGE_NAME}:latest"
                    
                    echo "Image pushed to registry: ${DOCKER_REGISTRY}/${IMAGE_NAME}:${IMAGE_TAG}"
                }
            }
            post {
                always {
                    // Clean up local images to save space
                    sh "docker rmi ${IMAGE_NAME}:${IMAGE_TAG} || true"
                    sh "docker rmi ${DOCKER_REGISTRY}/${IMAGE_NAME}:${IMAGE_TAG} || true"
                    sh "docker rmi ${DOCKER_REGISTRY}/${IMAGE_NAME}:latest || true"
                }
            }
        }
        
        stage('Deploy to Minikube') {
            steps {
                echo 'Deploying application to Minikube...'
                script {
                    // Update Kubernetes manifests with new image tag
                    sh """
                        sed -i 's|IMAGE_TAG_PLACEHOLDER|${IMAGE_TAG}|g' kubernetes/deployment.yaml
                        sed -i 's|REGISTRY_PLACEHOLDER|${DOCKER_REGISTRY}|g' kubernetes/deployment.yaml
                    """
                    
                    // Deploy to Kubernetes
                    sh """
                        kubectl apply -f kubernetes/namespace.yaml
                        kubectl apply -f kubernetes/deployment.yaml
                        kubectl apply -f kubernetes/service.yaml
                        kubectl apply -f kubernetes/ingress.yaml
                    """
                    
                    // Wait for deployment to be ready
                    sh """
                        kubectl rollout status deployment/devops-pipeline-app -n devops-app --timeout=300s
                    """
                    
                    // Get service information
                    def serviceUrl = sh(
                        script: "kubectl get service devops-pipeline-service -n devops-app -o jsonpath='{.status.loadBalancer.ingress[0].ip}'",
                        returnStdout: true
                    ).trim()
                    
                    if (!serviceUrl) {
                        serviceUrl = "${MINIKUBE_IP}"
                    }
                    
                    def nodePort = sh(
                        script: "kubectl get service devops-pipeline-service -n devops-app -o jsonpath='{.spec.ports[0].nodePort}'",
                        returnStdout: true
                    ).trim()
                    
                    env.APP_URL = "http://${serviceUrl}:${nodePort}"
                    echo "Application deployed successfully!"
                    echo "Access URL: ${env.APP_URL}"
                }
            }
        }
        
        stage('Health Check') {
            steps {
                echo 'Performing health check on deployed application...'
                script {
                    sleep(30) // Wait for application to start
                    
                    retry(3) {
                        def response = sh(
                            script: "curl -f -s -o /dev/null -w '%{http_code}' ${env.APP_URL}/health",
                            returnStdout: true
                        ).trim()
                        
                        if (response != '200') {
                            error "Health check failed. HTTP status: ${response}"
                        }
                        
                        echo "Health check passed! Application is running correctly."
                    }
                }
            }
        }
    }
    
    post {
        always {
            echo 'Pipeline execution completed.'
            
            // Clean up workspace
            cleanWs()
        }
        
        success {
            echo 'Pipeline executed successfully!'
            
            // Send success notification
            emailext (
                subject: "Pipeline Success - Build #${BUILD_NUMBER}",
                body: """
                    Pipeline executed successfully!
                    
                    Project: devops-pipeline-app
                    Build: #${BUILD_NUMBER}
                    Commit: ${env.GIT_COMMIT_MSG}
                    Author: ${env.GIT_AUTHOR}
                    
                    Application URL: ${env.APP_URL}
                    
                    Build details: ${BUILD_URL}
                """,
                to: "${env.CHANGE_AUTHOR_EMAIL}"
            )
        }
        
        failure {
            echo 'Pipeline failed!'
            
            // Send failure notification
            emailext (
                subject: "Pipeline Failed - Build #${BUILD_NUMBER}",
                body: """
                    Pipeline execution failed!
                    
                    Project: devops-pipeline-app
                    Build: #${BUILD_NUMBER}
                    Commit: ${env.GIT_COMMIT_MSG}
                    Author: ${env.GIT_AUTHOR}
                    
                    Please check the build logs for details: ${BUILD_URL}
                """,
                to: "${env.CHANGE_AUTHOR_EMAIL}",
                attachLog: true
            )
        }
        
        unstable {
            echo 'Pipeline is unstable!'
        }
    }
}
