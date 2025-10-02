#!/bin/bash

# DevOps Pipeline Kubernetes Deployment Script
# This script deploys the application to Minikube

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
NAMESPACE="devops-app"
APP_NAME="devops-pipeline-app"
REGISTRY_URL="${1:-localhost:5000}"
IMAGE_TAG="${2:-latest}"

echo -e "${BLUE}DevOps Pipeline Kubernetes Deployment${NC}"
echo "========================================="
echo "Registry: $REGISTRY_URL"
echo "Image Tag: $IMAGE_TAG"
echo "Namespace: $NAMESPACE"
echo ""

# Function to check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Check prerequisites
echo -e "${YELLOW}Checking prerequisites...${NC}"
if ! command_exists kubectl; then
    echo -e "${RED}Error: kubectl is not installed${NC}"
    exit 1
fi

if ! command_exists minikube; then
    echo -e "${RED}Error: minikube is not installed${NC}"
    exit 1
fi

# Check if Minikube is running
if ! minikube status >/dev/null 2>&1; then
    echo -e "${RED}Error: Minikube is not running${NC}"
    echo "Start Minikube with: minikube start"
    exit 1
fi

echo -e "${GREEN}Prerequisites check passed${NC}"
echo ""

# Create namespace if it doesn't exist
echo -e "${YELLOW}Creating namespace...${NC}"
kubectl apply -f namespace.yaml
echo ""

# Update deployment manifest with current image tag and registry
echo -e "${YELLOW}Updating deployment manifest...${NC}"
cp deployment.yaml deployment.yaml.backup
sed -i.tmp "s|IMAGE_TAG_PLACEHOLDER|${IMAGE_TAG}|g" deployment.yaml
sed -i.tmp "s|REGISTRY_PLACEHOLDER|${REGISTRY_URL}|g" deployment.yaml
echo "Updated image to: ${REGISTRY_URL}/${APP_NAME}:${IMAGE_TAG}"
echo ""

# Deploy ConfigMap and Secrets
echo -e "${YELLOW}Deploying ConfigMap and Secrets...${NC}"
kubectl apply -f configmap.yaml
echo ""

# Deploy the application
echo -e "${YELLOW}Deploying application...${NC}"
kubectl apply -f deployment.yaml
kubectl apply -f service.yaml
kubectl apply -f ingress.yaml
echo ""

# Enable HPA (optional)
echo -e "${YELLOW}Deploying Horizontal Pod Autoscaler...${NC}"
kubectl apply -f hpa.yaml || echo -e "${YELLOW}Warning: HPA deployment failed (metrics server might not be available)${NC}"
echo ""

# Wait for deployment to be ready
echo -e "${YELLOW}Waiting for deployment to be ready...${NC}"
kubectl rollout status deployment/${APP_NAME} -n ${NAMESPACE} --timeout=300s

if [ $? -eq 0 ]; then
    echo -e "${GREEN}Deployment successful!${NC}"
else
    echo -e "${RED}Deployment failed or timed out${NC}"
    exit 1
fi
echo ""

# Get service information
echo -e "${YELLOW}Getting service information...${NC}"
MINIKUBE_IP=$(minikube ip)
NODE_PORT=$(kubectl get service devops-pipeline-service -n ${NAMESPACE} -o jsonpath='{.spec.ports[0].nodePort}')

echo "Application Information:"
echo "======================="
echo "Namespace: ${NAMESPACE}"
echo "Minikube IP: ${MINIKUBE_IP}"
echo "Node Port: ${NODE_PORT}"
echo "Application URL: http://${MINIKUBE_IP}:${NODE_PORT}"
echo ""

# Test the application
echo -e "${YELLOW}Testing application health...${NC}"
sleep 10

if curl -f -s "http://${MINIKUBE_IP}:${NODE_PORT}/health" >/dev/null; then
    echo -e "${GREEN}✓ Application health check passed${NC}"
else
    echo -e "${RED}✗ Application health check failed${NC}"
    echo "You can check the logs with:"
    echo "kubectl logs -n ${NAMESPACE} -l app=${APP_NAME}"
fi
echo ""

# Show kubectl commands for monitoring
echo -e "${BLUE}Useful commands for monitoring:${NC}"
echo "kubectl get pods -n ${NAMESPACE}"
echo "kubectl get services -n ${NAMESPACE}"
echo "kubectl logs -n ${NAMESPACE} -l app=${APP_NAME}"
echo "kubectl describe deployment/${APP_NAME} -n ${NAMESPACE}"
echo "kubectl port-forward -n ${NAMESPACE} service/devops-pipeline-service 8080:80"
echo ""

# Restore original deployment file
mv deployment.yaml.backup deployment.yaml
rm -f deployment.yaml.tmp

echo -e "${GREEN}Deployment completed successfully!${NC}"
echo "Access your application at: http://${MINIKUBE_IP}:${NODE_PORT}"
