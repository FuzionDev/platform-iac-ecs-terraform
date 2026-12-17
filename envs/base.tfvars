aws_region  = "us-east-1"
name        = "platform"

vpc_cidr             = "10.20.0.0/16"
availability_zones   = []
public_subnet_cidrs  = ["10.20.0.0/24", "10.20.1.0/24"]
private_subnet_cidrs = ["10.20.10.0/24", "10.20.11.0/24"]
enable_nat_gateway   = true
single_nat_gateway   = true

default_image_tag    = "latest"
default_service_name = "website"
certificate_arn      = null

route53 = {
  enabled = false
}

app_bucket_service_name = "backend"
app_bucket = {
  enabled = false
}

database_service_name = "backend"
database = {
  enabled = false
}

services = {
  website = {
    container_port        = 3000
    desired_count         = 1
    cpu                   = 256
    memory                = 512
    path_patterns         = ["/*"]
    listener_priority     = 100
    health_check_path     = "/"
    health_check_matcher  = "200-499"
    environment           = {}
    secrets               = {}
    create_ecr_repository = true
  }

  frontend = {
    container_port        = 3000
    desired_count         = 1
    cpu                   = 256
    memory                = 512
    path_patterns         = ["/app/*"]
    listener_priority     = 110
    health_check_path     = "/"
    health_check_matcher  = "200-499"
    environment           = {}
    secrets               = {}
    create_ecr_repository = true
  }

  backend = {
    container_port        = 8080
    desired_count         = 1
    cpu                   = 512
    memory                = 1024
    path_patterns         = ["/api/*"]
    listener_priority     = 120
    health_check_path     = "/health"
    health_check_matcher  = "200-399"
    environment           = {}
    secrets               = {}
    create_ecr_repository = true
  }

  admin = {
    container_port        = 3000
    desired_count         = 1
    cpu                   = 256
    memory                = 512
    path_patterns         = ["/admin/*"]
    listener_priority     = 130
    health_check_path     = "/"
    health_check_matcher  = "200-499"
    environment           = {}
    secrets               = {}
    create_ecr_repository = true
  }
}
