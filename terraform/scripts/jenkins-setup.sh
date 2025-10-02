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
    unzip \
    wget

# Install Docker
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg
echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
sudo apt-get update -y
sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin

# Start and enable Docker
sudo systemctl start docker
sudo systemctl enable docker

# Add ubuntu user to docker group
sudo usermod -aG docker ubuntu

# Install Docker Compose
sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose

# Create Jenkins directory
sudo mkdir -p /opt/jenkins
sudo chown ubuntu:ubuntu /opt/jenkins

# Create docker-compose.yml for Jenkins
cat << 'EOF' > /opt/jenkins/docker-compose.yml
${docker_compose}
EOF

# Wait for Docker to be ready
sleep 30

# Start Jenkins using Docker Compose
cd /opt/jenkins
sudo docker-compose up -d

# Wait for Jenkins to start
sleep 60

# Create jenkins user and setup permissions
sudo mkdir -p /var/jenkins_home
sudo chown -R 1000:1000 /var/jenkins_home

# Install additional tools
sudo apt-get install -y git nodejs npm

# Create a script to get Jenkins initial admin password
cat << 'EOF' > /home/ubuntu/get-jenkins-password.sh
#!/bin/bash
echo "Jenkins Initial Admin Password:"
sudo docker exec jenkins cat /var/jenkins_home/secrets/initialAdminPassword
EOF

chmod +x /home/ubuntu/get-jenkins-password.sh

# Create startup script
cat << 'EOF' > /home/ubuntu/start-jenkins.sh
#!/bin/bash
cd /opt/jenkins
sudo docker-compose up -d
echo "Jenkins is starting up..."
echo "Access Jenkins at: http://$(curl -s http://169.254.169.254/latest/meta-data/public-ipv4):8080"
echo "To get initial admin password, run: /home/ubuntu/get-jenkins-password.sh"
EOF

chmod +x /home/ubuntu/start-jenkins.sh

# Create stop script
cat << 'EOF' > /home/ubuntu/stop-jenkins.sh
#!/bin/bash
cd /opt/jenkins
sudo docker-compose down
echo "Jenkins stopped"
EOF

chmod +x /home/ubuntu/stop-jenkins.sh

# Setup firewall
sudo ufw allow 22
sudo ufw allow 8080
sudo ufw allow 5000
sudo ufw --force enable

echo "Jenkins setup completed!"
echo "Access Jenkins at: http://$(curl -s http://169.254.169.254/latest/meta-data/public-ipv4):8080"
