# DevOps Pipeline Project

A complete end-to-end DevOps pipeline demonstrating integration of multiple tools and best practices including Infrastructure as Code, Continuous Integration/Continuous Delivery, code quality checks, containerization, and orchestration.

## 🎯 Project Overview

This project implements a production-ready DevOps pipeline that demonstrates:

- **Infrastructure as Code** using Terraform for AWS EC2 provisioning
- **Continuous Integration** with Jenkins multi-stage pipeline
- **Code Quality Gates** using SonarQube with vulnerability detection
- **Containerization** with Docker and local registry
- **Orchestration** using Kubernetes via Minikube
- **Automated Testing** and deployment workflows

## 🏗️ Architecture

```
┌─────────────┐    ┌─────────────┐    ┌─────────────┐    ┌─────────────┐
│   GitHub    │───▶│   Jenkins   │───▶│  SonarQube  │───▶│   Docker    │
│ Source Code │    │  CI/CD      │    │Code Quality │    │  Registry   │
└─────────────┘    └─────────────┘    └─────────────┘    └─────────────┘
                            │                                      │
                            ▼                                      ▼
                   ┌─────────────┐                        ┌─────────────┐
                   │  Minikube   │◀───────────────────────│   Kubectl   │
                   │ Kubernetes  │                        │   Deploy    │
                   └─────────────┘                        └─────────────┘
```

### Infrastructure Components
- **3 x AWS EC2 (t2.medium)** instances provisioned via Terraform:
  - Jenkins CI/CD server with Docker registry
  - SonarQube code quality analysis server
  - Minikube Kubernetes cluster

## 📁 Project Structure

```
devops-pipeline-project/
├── app/                          # Node.js application
│   ├── server.js                 # Main app (with vulnerabilities)
│   ├── server-fixed.js           # Fixed version (secure)
│   ├── package.json              # Dependencies
│   ├── Dockerfile                # Container image
│   ├── sonar-project.properties  # SonarQube config
│   └── __tests__/                # Unit tests
├── terraform/                    # Infrastructure as Code
│   ├── main.tf                   # Main Terraform config
│   ├── variables.tf              # Variable definitions
│   ├── outputs.tf                # Output values
│   ├── terraform.tfvars.example  # Example variables
│   └── scripts/                  # EC2 setup scripts
├── jenkins/                      # CI/CD pipeline
│   ├── Jenkinsfile               # Pipeline definition
│   └── jenkins-setup-guide.md    # Setup instructions
├── kubernetes/                   # K8s manifests
│   ├── deployment.yaml           # App deployment
│   ├── service.yaml              # Load balancer
│   ├── ingress.yaml              # Ingress controller
│   ├── configmap.yaml            # Configuration
│   ├── hpa.yaml                  # Auto-scaling
│   └── deploy-script.sh          # Deployment script
└── docs/                         # Documentation
    └── sonarqube-setup.md        # SonarQube guide
```

## 🚀 Quick Start

### Prerequisites

- AWS CLI configured with appropriate credentials
- Terraform >= 1.0
- SSH key pair generated for EC2 access
- Git repository (public) with this code

### 1. Infrastructure Provisioning

```bash
# Clone the repository
git clone <your-repo-url>
cd devops-pipeline-project

# Configure Terraform variables
cp terraform/terraform.tfvars.example terraform/terraform.tfvars
# Edit terraform.tfvars with your values (AWS region, SSH key, etc.)

# Initialize and apply Terraform
cd terraform
terraform init
terraform plan
terraform apply
```

### 2. Initial Setup

After Terraform completes, you'll get output with server IPs:

```bash
# Get Jenkins initial password
ssh -i ~/.ssh/your-key ubuntu@<jenkins-ip>
/home/ubuntu/get-jenkins-password.sh

# Access services
Jenkins:   http://<jenkins-ip>:8080
SonarQube: http://<sonarqube-ip>:9000 (admin/admin)
```

### 3. Configure Services

1. **Jenkins**: Follow [`jenkins/jenkins-setup-guide.md`](jenkins/jenkins-setup-guide.md)
2. **SonarQube**: Follow [`docs/sonarqube-setup.md`](docs/sonarqube-setup.md)
3. **Create Jenkins pipeline** pointing to your GitHub repository

### 4. Run the Pipeline

1. **First Run** (should fail at SonarQube quality gate):
   - Triggers on code push to GitHub
   - Builds, tests, and analyzes code
   - **Fails** due to intentional vulnerabilities in `server.js`

2. **Fix the Code**:
   ```bash
   # Replace vulnerable code with fixed version
   cp app/server-fixed.js app/server.js
   git add .
   git commit -m "Fix security vulnerabilities"
   git push origin main
   ```

3. **Second Run** (should pass):
   - Pipeline runs again automatically
   - Passes quality gate
   - Deploys to Minikube successfully

## 🔐 Security Vulnerabilities (Initial Version)

The initial `server.js` contains these intentional vulnerabilities for demonstration:

### 1. Missing Security Headers
```javascript
// VULNERABILITY: No helmet middleware
// app.use(helmet()); // This should be uncommented
```

### 2. CORS Misconfiguration
```javascript
app.use(cors({
    origin: '*', // Allows all origins - security risk
    credentials: true
}));
```

### 3. SQL Injection Simulation
```javascript
const query = `SELECT * FROM users WHERE id = ${userId}`; // Direct interpolation
```

### 4. Hardcoded Secrets
```javascript
password: 'admin123', // Hardcoded password
secret: 'super-secret-key-123' // Exposed API key
```

### 5. Information Disclosure
```javascript
res.status(500).json({
    error: 'Something went wrong!',
    details: err.message // Exposes error details in production
});
```

## ✅ Security Fixes (Fixed Version)

The `server-fixed.js` addresses all vulnerabilities:

1. **Security Headers**: Helmet middleware enabled
2. **CORS**: Restricted to specific origins
3. **Input Validation**: Parameterized queries and validation
4. **Secrets Management**: Environment variables used
5. **Error Handling**: Secure error responses

## 🔄 Pipeline Stages

### Jenkins Pipeline Flow

1. **Checkout** - Clone source code from GitHub
2. **Install Dependencies** - Run `npm ci`
3. **Run Tests** - Execute unit tests with coverage
4. **SonarQube Analysis** - Code quality and security scan
5. **Quality Gate** - Wait for SonarQube pass/fail
6. **Build Docker Image** - Create application container
7. **Push to Registry** - Upload to local Docker registry
8. **Deploy to Minikube** - Deploy via Kubernetes manifests
9. **Health Check** - Verify application is running

### Quality Gate Criteria

- **Coverage**: ≥ 80%
- **Duplicated Lines**: ≤ 3%
- **Maintainability Rating**: A
- **Reliability Rating**: A
- **Security Rating**: A
- **Security Hotspots**: 100% reviewed
- **New Vulnerabilities**: 0
- **New Bugs**: 0

## 📊 Monitoring and Access

### Application URLs
- **App Health**: `http://<minikube-ip>:30080/health`
- **App Metrics**: `http://<minikube-ip>:30080/metrics`
- **Main App**: `http://<minikube-ip>:30080/`

### Management Dashboards
- **Jenkins**: `http://<jenkins-ip>:8080`
- **SonarQube**: `http://<sonarqube-ip>:9000`
- **Docker Registry**: `http://<jenkins-ip>:5000/v2/_catalog`

### Kubernetes Commands
```bash
# Check deployment status
kubectl get pods -n devops-app

# View logs
kubectl logs -n devops-app -l app=devops-pipeline-app

# Port forward for local access
kubectl port-forward -n devops-app service/devops-pipeline-service 8080:80
```

## 🧪 Testing the Pipeline

### Scenario 1: Initial Deployment (Should Fail)
1. Push code with vulnerabilities
2. Pipeline runs and stops at SonarQube quality gate
3. Review quality gate failures in SonarQube dashboard

### Scenario 2: Fixed Deployment (Should Pass)
1. Replace `server.js` with `server-fixed.js`
2. Commit and push changes
3. Pipeline runs successfully and deploys to Minikube
4. Application is accessible via NodePort service

## 💰 Cost Management

### Resource Management
```bash
# Stop EC2 instances when not in use
terraform destroy -target=aws_instance.jenkins
terraform destroy -target=aws_instance.sonarqube
terraform destroy -target=aws_instance.minikube

# Start specific instances
terraform apply -target=aws_instance.jenkins

# Destroy all resources
terraform destroy
```

### Cost Optimization Tips
- Use `t2.micro` instances for development (change in `variables.tf`)
- Stop instances during non-working hours
- Use spot instances for cost savings
- Set up CloudWatch billing alerts

## 🛠️ Troubleshooting

### Common Issues

1. **Terraform Apply Fails**:
   - Check AWS credentials and permissions
   - Verify region and availability zones
   - Ensure key pair exists in specified region

2. **Jenkins Can't Connect to SonarQube**:
   - Verify security groups allow communication
   - Check SonarQube service status
   - Validate authentication token

3. **Pipeline Fails at Docker Push**:
   - Ensure Docker registry is running
   - Check network connectivity between Jenkins and registry
   - Verify Docker daemon is running

4. **Kubernetes Deployment Fails**:
   - Check Minikube status: `minikube status`
   - Verify kubectl configuration
   - Check image pull policy and registry accessibility

### Debug Commands

```bash
# Check service status on EC2 instances
sudo systemctl status docker
sudo docker ps
sudo docker logs <container-name>

# Jenkins debugging
sudo docker exec -it jenkins bash
cat /var/jenkins_home/logs/jenkins.log

# SonarQube debugging
sudo docker exec -it sonarqube bash
cat /opt/sonarqube/logs/web.log

# Minikube debugging
minikube status
minikube logs
kubectl cluster-info
```

## 📈 Future Enhancements

- **Multi-environment support** (dev, staging, prod)
- **GitOps workflow** with ArgoCD
- **Advanced monitoring** with Prometheus/Grafana
- **Security scanning** with Trivy/Clair
- **Infrastructure testing** with Terratest
- **Backup and disaster recovery** strategies

## 📝 Documentation Links

- [Jenkins Setup Guide](jenkins/jenkins-setup-guide.md)
- [SonarQube Configuration](docs/sonarqube-setup.md)
- [Kubernetes Deployment Guide](kubernetes/deploy-script.sh)

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run the pipeline to ensure it works
5. Submit a pull request

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🙋‍♂️ Support

For questions and support:
- Create an issue in the GitHub repository
- Check the troubleshooting section
- Review the setup guides in the `docs/` directory

---

**Note**: This is a demonstration project. In production environments, implement additional security measures, monitoring, and backup strategies.
