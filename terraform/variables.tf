variable "aws_region" {
  description = "AWS region for resources"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Name of the project"
  type        = string
  default     = "devops-pipeline"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "dev"
}

variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidr" {
  description = "CIDR block for public subnet"
  type        = string
  default     = "10.0.1.0/24"
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t2.medium"
}

variable "public_key" {
  description = "Public key for EC2 instances"
  type        = string
  default     = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQDgBIiz3msxB2+ZOU+wIcdKAllImquUL7vxJQ0HBROobxi57j7HZAGSzfs8EG4DP963mnefNdwwcc2qkv8dXiu9jpypnNmhuKwbpODoquzr6rXXCwHZOkSO9XJbSgxPZobisk+RkT9QuoZa9AmoV+rWJRQ9mEC0IRTaeXBTz/NeuOh/8QGGiKeFj1mSK8AaQQ/k6xjkz96QAAOxxocbfl1EPtFbfrGQDKB2DLIuq7ayWDo2kxac/U2zB5xIeboF1Wm4PS0FWTtk4WRo85c2xIT/DOExW8Va8rsrFG7Ck0tsDgz2nHvvzumyUNcNWRqiXZ9tnKDI1QojUfkGG/8HDOZH user@pc"
}

variable "allowed_cidr_blocks" {
  description = "CIDR blocks allowed to access resources"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}
