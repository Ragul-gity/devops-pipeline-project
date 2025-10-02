# Jenkins Setup Guide

## Initial Jenkins Configuration

### 1. Access Jenkins
After the EC2 instance is provisioned and Jenkins is installed:
1. Access Jenkins at: `http://<jenkins-public-ip>:8080`
2. Get the initial admin password by running on the Jenkins server:
   ```bash
   /home/ubuntu/get-jenkins-password.sh
   ```

### 2. Install Required Plugins
During the initial setup, install these additional plugins:
- **SonarQube Scanner**
- **Docker Pipeline**
- **Kubernetes**
- **NodeJS Plugin**
- **Email Extension Plugin**
- **Pipeline: GitHub Groovy Libraries**
- **GitHub Integration Plugin**
- **Blue Ocean** (optional, for better UI)

### 3. Configure Global Tools

#### Node.js Installation
1. Go to **Manage Jenkins** → **Global Tool Configuration**
2. Find **NodeJS** section
3. Add NodeJS installation:
   - Name: `18`
   - Version: `NodeJS 18.x.x`
   - Install automatically: ✓

#### SonarQube Scanner
1. In **Global Tool Configuration**
2. Find **SonarQube Scanner** section
3. Add SonarQube Scanner installation:
   - Name: `SonarQube Scanner`
   - Install automatically: ✓
   - Version: Latest

### 4. Configure System Settings

#### SonarQube Server Configuration
1. Go to **Manage Jenkins** → **Configure System**
2. Find **SonarQube servers** section
3. Add SonarQube server:
   - Name: `SonarQube`
   - Server URL: `http://<sonarqube-public-ip>:9000`
   - Server authentication token: (Create in SonarQube first)

#### Docker Registry Configuration
The pipeline uses the local Docker registry at `<jenkins-ip>:5000`

#### Email Configuration
1. In **Configure System**, find **Extended E-mail Notification**
2. Configure SMTP settings:
   - SMTP server: Your email provider's SMTP server
   - Default user e-mail suffix: Your domain
   - Configure authentication if required

### 5. Configure Credentials

#### SonarQube Token
1. Go to **Manage Jenkins** → **Manage Credentials**
2. Add new credential:
   - Kind: `Secret text`
   - Secret: SonarQube authentication token
   - ID: `sonarqube-token`

#### Minikube IP
1. Add new credential:
   - Kind: `Secret text`
   - Secret: Minikube instance public IP
   - ID: `minikube-ip`

#### Kubeconfig
1. Get kubeconfig from Minikube instance:
   ```bash
   ssh ubuntu@<minikube-ip>
   sudo cat /home/ubuntu/.kube/config
   ```
2. Add new credential:
   - Kind: `Secret file`
   - File: Upload kubeconfig file
   - ID: `kubeconfig`

### 6. Create Pipeline Job

1. Click **New Item**
2. Enter item name: `devops-pipeline-app`
3. Select **Pipeline**
4. Click **OK**

#### Pipeline Configuration
1. **General tab**:
   - Description: "DevOps Pipeline demonstration with SonarQube quality gates"
   - ✓ GitHub project: Your GitHub repository URL

2. **Build Triggers**:
   - ✓ GitHub hook trigger for GITScm polling
   - ✓ Poll SCM: `H/5 * * * *` (every 5 minutes)

3. **Pipeline tab**:
   - Definition: `Pipeline script from SCM`
   - SCM: `Git`
   - Repository URL: Your GitHub repository URL
   - Branch: `*/main` or `*/master`
   - Script Path: `jenkins/Jenkinsfile`

### 7. Environment Variables
Set these environment variables in the pipeline or globally:
- `JENKINS_IP`: Jenkins server IP address
- `SONAR_HOST_URL`: SonarQube server URL

### 8. Configure GitHub Webhook (Optional)
1. Go to your GitHub repository
2. Settings → Webhooks
3. Add webhook:
   - Payload URL: `http://<jenkins-ip>:8080/github-webhook/`
   - Content type: `application/json`
   - Trigger: `Just the push event`

## Pipeline Stages Explained

1. **Checkout**: Clone source code from GitHub
2. **Install Dependencies**: Install Node.js packages
3. **Run Tests**: Execute unit tests with coverage
4. **SonarQube Analysis**: Analyze code quality and security
5. **Quality Gate**: Wait for SonarQube quality gate result
6. **Build Docker Image**: Create application container
7. **Push to Registry**: Push image to local Docker registry
8. **Deploy to Minikube**: Deploy application to Kubernetes
9. **Health Check**: Verify application is running correctly

## Troubleshooting

### Common Issues

1. **Permission denied (Docker)**:
   ```bash
   sudo usermod -aG docker jenkins
   sudo systemctl restart jenkins
   ```

2. **SonarQube connection failed**:
   - Verify SonarQube is running
   - Check network connectivity
   - Verify authentication token

3. **Kubernetes deployment failed**:
   - Check kubeconfig is correct
   - Verify Minikube is running
   - Check network connectivity

4. **Docker registry push failed**:
   - Verify Docker registry is running
   - Check Docker daemon is running
   - Verify network connectivity

### Useful Commands

```bash
# Check Jenkins logs
sudo docker logs jenkins

# Restart Jenkins
cd /opt/jenkins
sudo docker-compose restart

# Check Jenkins service status
sudo docker-compose ps
```
