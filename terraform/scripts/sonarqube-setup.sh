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
    software-properties-common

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

# Configure system for SonarQube
echo 'vm.max_map_count=262144' | sudo tee -a /etc/sysctl.conf
echo 'fs.file-max=65536' | sudo tee -a /etc/sysctl.conf
sudo sysctl -p

# Set ulimits for SonarQube user
echo 'sonarqube   -   nofile   65536' | sudo tee -a /etc/security/limits.conf
echo 'sonarqube   -   nproc    4096' | sudo tee -a /etc/security/limits.conf

# Create SonarQube directory
sudo mkdir -p /opt/sonarqube
sudo chown ubuntu:ubuntu /opt/sonarqube

# Create docker-compose.yml for SonarQube
cat << 'EOF' > /opt/sonarqube/docker-compose.yml
${docker_compose}
EOF

# Wait for Docker to be ready
sleep 30

# Start SonarQube using Docker Compose
cd /opt/sonarqube
sudo docker-compose up -d

# Wait for SonarQube to start
sleep 120

# Create startup script
cat << 'EOF' > /home/ubuntu/start-sonarqube.sh
#!/bin/bash
cd /opt/sonarqube
sudo docker-compose up -d
echo "SonarQube is starting up..."
echo "Access SonarQube at: http://$(curl -s http://169.254.169.254/latest/meta-data/public-ipv4):9000"
echo "Default credentials: admin/admin"
EOF

chmod +x /home/ubuntu/start-sonarqube.sh

# Create stop script
cat << 'EOF' > /home/ubuntu/stop-sonarqube.sh
#!/bin/bash
cd /opt/sonarqube
sudo docker-compose down
echo "SonarQube stopped"
EOF

chmod +x /home/ubuntu/stop-sonarqube.sh

# Setup firewall
sudo ufw allow 22
sudo ufw allow 9000
sudo ufw --force enable

echo "SonarQube setup completed!"
echo "Access SonarQube at: http://$(curl -s http://169.254.169.254/latest/meta-data/public-ipv4):9000"
echo "Default credentials: admin/admin"
