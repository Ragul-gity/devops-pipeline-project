#!/bin/bash

# Update system
sudo apt-get update -y
sudo apt-get upgrade -y

# Install required packages
sudo apt-get install -y \
    apt-transport-https \
    ca-certificates \
    curl \
    gnupg \
    lsb-release \
    software-properties-common \
    conntrack

# Install Docker
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg
echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
sudo apt-get update -y
sudo apt-get install -y docker-ce docker-ce-cli containerd.io

# Start and enable Docker
sudo systemctl start docker
sudo systemctl enable docker

# Add ubuntu user to docker group
sudo usermod -aG docker ubuntu

# Install kubectl
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl

# Install Minikube
curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
sudo install minikube-linux-amd64 /usr/local/bin/minikube

# Install crictl
VERSION="v1.28.0"
wget https://github.com/kubernetes-sigs/cri-tools/releases/download/$VERSION/crictl-$VERSION-linux-amd64.tar.gz
sudo tar zxvf crictl-$VERSION-linux-amd64.tar.gz -C /usr/local/bin
rm -f crictl-$VERSION-linux-amd64.tar.gz

# Configure docker for minikube
sudo systemctl enable docker.service
sudo systemctl enable containerd.service

# Create minikube startup script
cat << 'EOF' > /home/ubuntu/start-minikube.sh
#!/bin/bash

# Start minikube with Docker driver
minikube start --driver=docker --cpus=2 --memory=2048 --disk-size=20g

# Enable ingress addon
minikube addons enable ingress

# Enable dashboard
minikube addons enable dashboard

# Create namespace for our application
kubectl create namespace devops-app || true

echo "Minikube started successfully!"
echo "Cluster IP: $(minikube ip)"
echo "Dashboard: minikube dashboard --url"
echo "To access from outside: kubectl proxy --address='0.0.0.0' --disable-filter=true"
EOF

chmod +x /home/ubuntu/start-minikube.sh

# Create minikube stop script
cat << 'EOF' > /home/ubuntu/stop-minikube.sh
#!/bin/bash
minikube stop
echo "Minikube stopped"
EOF

chmod +x /home/ubuntu/stop-minikube.sh

# Create minikube status script
cat << 'EOF' > /home/ubuntu/minikube-status.sh
#!/bin/bash
echo "Minikube Status:"
minikube status
echo ""
echo "Cluster Info:"
kubectl cluster-info
echo ""
echo "Nodes:"
kubectl get nodes
echo ""
echo "Pods in all namespaces:"
kubectl get pods --all-namespaces
EOF

chmod +x /home/ubuntu/minikube-status.sh

# Create kubectl proxy script for external access
cat << 'EOF' > /home/ubuntu/start-kubectl-proxy.sh
#!/bin/bash
nohup kubectl proxy --address='0.0.0.0' --disable-filter=true --port=8001 > /dev/null 2>&1 &
echo "Kubectl proxy started on port 8001"
echo "Access dashboard at: http://$(curl -s http://169.254.169.254/latest/meta-data/public-ipv4):8001/api/v1/namespaces/kubernetes-dashboard/services/http:kubernetes-dashboard:/proxy/"
EOF

chmod +x /home/ubuntu/start-kubectl-proxy.sh

# Setup firewall
sudo ufw allow 22
sudo ufw allow 6443
sudo ufw allow 8001
sudo ufw allow 30000:32767/tcp
sudo ufw allow 3000
sudo ufw --force enable

# Wait for docker to be ready
sleep 30

# Start minikube automatically
sudo -u ubuntu /home/ubuntu/start-minikube.sh

echo "Minikube setup completed!"
echo "Minikube IP: $(sudo -u ubuntu minikube ip)"
