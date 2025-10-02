# Terraform Infrastructure Setup Guide

## Prerequisites

Before running Terraform, ensure you have:

1. **AWS CLI installed and configured**:
   ```bash
   aws configure
   # Enter your AWS Access Key ID, Secret Key, Region, and Output format
   ```

2. **Terraform installed** (version >= 1.0):
   ```bash
   # Download from https://terraform.io/downloads
   terraform --version
   ```

3. **SSH Key Pair generated**:
   ```bash
   # Generate new key pair
   ssh-keygen -t rsa -b 2048 -f ~/.ssh/devops-pipeline-key
   
   # Get public key content for terraform.tfvars
   cat ~/.ssh/devops-pipeline-key.pub
   ```

## Infrastructure Components

The Terraform configuration creates:

### AWS Resources
- **VPC** with public subnet and internet gateway
- **3 x EC2 instances** (t2.medium) for:
  - Jenkins CI/CD server
  - SonarQube code analysis server
  - Minikube Kubernetes cluster
- **Security Groups** with appropriate firewall rules
- **Key Pair** for SSH access

### Security Groups
- **Jenkins**: Ports 22 (SSH), 8080 (Web UI), 5000 (Docker Registry)
- **SonarQube**: Ports 22 (SSH), 9000 (Web UI)
- **Minikube**: Ports 22 (SSH), 6443 (K8s API), 30000-32767 (NodePort), 3000 (App)

## Configuration

### 1. Configure Variables

```bash
# Copy example variables file
cp terraform.tfvars.example terraform.tfvars

# Edit with your values
nano terraform.tfvars
```

### 2. terraform.tfvars Configuration

```hcl
# AWS Configuration
aws_region = "us-west-2"  # Change to your preferred region

# Project Configuration
project_name = "devops-pipeline"
environment  = "dev"

# Network Configuration
vpc_cidr           = "10.0.0.0/16"
public_subnet_cidr = "10.0.1.0/24"

# EC2 Configuration
instance_type = "t2.medium"  # Use t2.micro for cost savings in dev

# SSH Key - Replace with your actual public key
public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQC... your-public-key-here"

# Security Configuration - Restrict to your IP for better security
allowed_cidr_blocks = ["YOUR_IP/32"]  # Replace with your public IP
```

### 3. Get Your Public IP

```bash
# Find your public IP address
curl ifconfig.me
# Use this IP in allowed_cidr_blocks: ["YOUR_IP/32"]
```

## Deployment Steps

### 1. Initialize Terraform

```bash
cd terraform
terraform init
```

Expected output:
```
Initializing the backend...
Initializing provider plugins...
- Finding hashicorp/aws versions matching "~> 5.0"...
- Installing hashicorp/aws v5.x.x...
Terraform has been successfully initialized!
```

### 2. Plan Infrastructure

```bash
terraform plan
```

Review the plan output to ensure all resources look correct.

### 3. Apply Infrastructure

```bash
terraform apply
```

Type `yes` when prompted. The deployment takes approximately 10-15 minutes.

### 4. Save Outputs

```bash
# Save important outputs
terraform output > infrastructure-outputs.txt

# Get specific outputs
terraform output jenkins_url
terraform output sonarqube_url
terraform output ssh_connection_commands
```

## Post-Deployment Steps

### 1. Verify EC2 Instances

```bash
# Check instance status
aws ec2 describe-instances --filters "Name=tag:Project,Values=devops-pipeline" --query 'Reservations[*].Instances[*].[InstanceId,State.Name,PublicIpAddress,Tags[?Key==`Service`].Value|[0]]' --output table
```

### 2. Test SSH Connectivity

```bash
# Test Jenkins server
ssh -i ~/.ssh/devops-pipeline-key ubuntu@$(terraform output -raw jenkins_public_ip)

# Test SonarQube server
ssh -i ~/.ssh/devops-pipeline-key ubuntu@$(terraform output -raw sonarqube_public_ip)

# Test Minikube server
ssh -i ~/.ssh/devops-pipeline-key ubuntu@$(terraform output -raw minikube_public_ip)
```

### 3. Check Service Status

```bash
# Jenkins
ssh -i ~/.ssh/devops-pipeline-key ubuntu@$(terraform output -raw jenkins_public_ip) 'sudo docker ps'

# SonarQube
ssh -i ~/.ssh/devops-pipeline-key ubuntu@$(terraform output -raw sonarqube_public_ip) 'sudo docker ps'

# Minikube
ssh -i ~/.ssh/devops-pipeline-key ubuntu@$(terraform output -raw minikube_public_ip) 'minikube status'
```

## Environment Management

### Start/Stop Instances (Cost Optimization)

```bash
# Stop all instances
terraform apply -var="instance_type=t2.micro" -target=aws_instance.jenkins -auto-approve
aws ec2 stop-instances --instance-ids $(terraform output -raw jenkins_instance_id)
aws ec2 stop-instances --instance-ids $(terraform output -raw sonarqube_instance_id)
aws ec2 stop-instances --instance-ids $(terraform output -raw minikube_instance_id)

# Start all instances
aws ec2 start-instances --instance-ids $(terraform output -raw jenkins_instance_id)
aws ec2 start-instances --instance-ids $(terraform output -raw sonarqube_instance_id)
aws ec2 start-instances --instance-ids $(terraform output -raw minikube_instance_id)
```

### Partial Deployments

```bash
# Deploy only Jenkins
terraform apply -target=aws_instance.jenkins

# Deploy only SonarQube
terraform apply -target=aws_instance.sonarqube

# Deploy only Minikube
terraform apply -target=aws_instance.minikube
```

### Complete Teardown

```bash
# Destroy all resources
terraform destroy

# Confirm by typing 'yes'
```

## Customization Options

### Instance Types
```hcl
# In terraform.tfvars
instance_type = "t2.micro"    # Minimal (1 vCPU, 1GB RAM) - $8.5/month
instance_type = "t2.small"    # Small (1 vCPU, 2GB RAM) - $17/month
instance_type = "t2.medium"   # Recommended (2 vCPU, 4GB RAM) - $34/month
instance_type = "t2.large"    # Large (2 vCPU, 8GB RAM) - $67/month
```

### Regions
```hcl
# Popular regions with good pricing
aws_region = "us-east-1"      # N. Virginia (usually cheapest)
aws_region = "us-west-2"      # Oregon
aws_region = "eu-west-1"      # Ireland
aws_region = "ap-southeast-1" # Singapore
```

### Network Configuration
```hcl
# Custom VPC CIDR
vpc_cidr = "172.16.0.0/16"
public_subnet_cidr = "172.16.1.0/24"
```

## Monitoring and Logging

### CloudWatch Integration
```bash
# View instance metrics
aws cloudwatch get-metric-statistics \
  --namespace AWS/EC2 \
  --metric-name CPUUtilization \
  --dimensions Name=InstanceId,Value=$(terraform output -raw jenkins_instance_id) \
  --statistics Average \
  --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%S) \
  --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
  --period 300
```

### Cost Monitoring
```bash
# Get current month costs for the project
aws ce get-cost-and-usage \
  --time-period Start=$(date +%Y-%m-01),End=$(date +%Y-%m-%d) \
  --granularity MONTHLY \
  --metrics BlendedCost \
  --group-by Type=DIMENSION,Key=SERVICE
```

## Troubleshooting

### Common Issues

1. **Terraform Init Fails**:
   ```bash
   # Clear cache and retry
   rm -rf .terraform
   terraform init
   ```

2. **AWS Permission Errors**:
   ```bash
   # Check current AWS configuration
   aws sts get-caller-identity
   aws configure list
   ```

3. **Instance Fails to Start**:
   ```bash
   # Check instance logs
   aws ec2 get-console-output --instance-id <instance-id>
   ```

4. **SSH Connection Issues**:
   ```bash
   # Check security group rules
   aws ec2 describe-security-groups --group-ids <security-group-id>
   
   # Verify key permissions
   chmod 600 ~/.ssh/devops-pipeline-key
   ```

### Debug Commands

```bash
# Terraform debugging
export TF_LOG=DEBUG
terraform apply

# AWS CLI debugging
aws --debug ec2 describe-instances

# Check Terraform state
terraform show
terraform state list
```

### Recovery Procedures

```bash
# Import existing resource (if needed)
terraform import aws_instance.jenkins i-1234567890abcdef0

# Refresh state
terraform refresh

# Force replacement of problematic resource
terraform apply -replace=aws_instance.jenkins
```

## Security Best Practices

### 1. IP Restrictions
```hcl
# Restrict access to your IP only
allowed_cidr_blocks = ["YOUR_PUBLIC_IP/32"]
```

### 2. Key Management
```bash
# Use AWS Systems Manager for secrets
aws ssm put-parameter --name "/devops-pipeline/ssh-key" --value "$(cat ~/.ssh/devops-pipeline-key)" --type SecureString
```

### 3. Resource Tagging
```hcl
# All resources include these tags
tags = {
  Project     = "devops-pipeline"
  Environment = "dev"
  Owner       = "your-email@domain.com"
  CreatedBy   = "terraform"
}
```

### 4. State File Security
```bash
# Use S3 backend for remote state (production)
terraform {
  backend "s3" {
    bucket = "your-terraform-state-bucket"
    key    = "devops-pipeline/terraform.tfstate"
    region = "us-west-2"
  }
}
```

## Cost Estimation

### Monthly Costs (us-west-2)
- **3 x t2.medium instances**: ~$102/month
- **EBS storage (20GB each)**: ~$6/month
- **Data transfer**: ~$5-15/month
- **Total estimated**: ~$113-123/month

### Cost Optimization
- Use t2.micro for development: ~$25/month
- Stop instances when not in use
- Use spot instances: 50-90% cost reduction
- Set up billing alerts

```bash
# Create billing alarm (requires AWS CLI)
aws cloudwatch put-metric-alarm \
  --alarm-name "DevOpsPipeline-BillingAlarm" \
  --alarm-description "Billing alarm for DevOps Pipeline" \
  --metric-name EstimatedCharges \
  --namespace AWS/Billing \
  --statistic Maximum \
  --period 86400 \
  --threshold 50 \
  --comparison-operator GreaterThanThreshold \
  --evaluation-periods 1
```
