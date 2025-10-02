output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.devops_vpc.id
}

output "public_subnet_id" {
  description = "ID of the public subnet"
  value       = aws_subnet.public_subnet.id
}

output "jenkins_instance_id" {
  description = "ID of the Jenkins EC2 instance"
  value       = aws_instance.jenkins.id
}

output "jenkins_public_ip" {
  description = "Public IP address of Jenkins instance"
  value       = aws_instance.jenkins.public_ip
}

output "jenkins_public_dns" {
  description = "Public DNS name of Jenkins instance"
  value       = aws_instance.jenkins.public_dns
}

output "jenkins_url" {
  description = "Jenkins access URL"
  value       = "http://${aws_instance.jenkins.public_ip}:8080"
}

output "sonarqube_instance_id" {
  description = "ID of the SonarQube EC2 instance"
  value       = aws_instance.sonarqube.id
}

output "sonarqube_public_ip" {
  description = "Public IP address of SonarQube instance"
  value       = aws_instance.sonarqube.public_ip
}

output "sonarqube_public_dns" {
  description = "Public DNS name of SonarQube instance"
  value       = aws_instance.sonarqube.public_dns
}

output "sonarqube_url" {
  description = "SonarQube access URL"
  value       = "http://${aws_instance.sonarqube.public_ip}:9000"
}

output "minikube_instance_id" {
  description = "ID of the Minikube EC2 instance"
  value       = aws_instance.minikube.id
}

output "minikube_public_ip" {
  description = "Public IP address of Minikube instance"
  value       = aws_instance.minikube.public_ip
}

output "minikube_public_dns" {
  description = "Public DNS name of Minikube instance"
  value       = aws_instance.minikube.public_dns
}

output "ssh_connection_commands" {
  description = "SSH commands to connect to instances"
  value = {
    jenkins   = "ssh -i ~/.ssh/devops-pipeline-key ubuntu@${aws_instance.jenkins.public_ip}"
    sonarqube = "ssh -i ~/.ssh/devops-pipeline-key ubuntu@${aws_instance.sonarqube.public_ip}"
    minikube  = "ssh -i ~/.ssh/devops-pipeline-key ubuntu@${aws_instance.minikube.public_ip}"
  }
}

output "instance_status" {
  description = "Status of all instances"
  value = {
    jenkins = {
      id         = aws_instance.jenkins.id
      public_ip  = aws_instance.jenkins.public_ip
      private_ip = aws_instance.jenkins.private_ip
      state      = aws_instance.jenkins.instance_state
    }
    sonarqube = {
      id         = aws_instance.sonarqube.id
      public_ip  = aws_instance.sonarqube.public_ip
      private_ip = aws_instance.sonarqube.private_ip
      state      = aws_instance.sonarqube.instance_state
    }
    minikube = {
      id         = aws_instance.minikube.id
      public_ip  = aws_instance.minikube.public_ip
      private_ip = aws_instance.minikube.private_ip
      state      = aws_instance.minikube.instance_state
    }
  }
}
