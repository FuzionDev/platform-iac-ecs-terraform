locals {
  ecr_services = {
    for name, service in var.services :
    name => service
    if service.create_ecr_repository
  }

  repository_names = {
    for name, service in local.ecr_services :
    name => coalesce(service.repository_name, "${var.name_prefix}-${name}")
  }
}

resource "aws_ecr_repository" "service" {
  for_each = local.ecr_services

  name                 = local.repository_names[each.key]
  image_tag_mutability = var.image_tag_mutability
  force_delete         = var.ecr_force_delete

  image_scanning_configuration {
    scan_on_push = true
  }

  tags = merge(var.tags, {
    Name    = local.repository_names[each.key]
    Service = each.key
  })
}

resource "aws_ecr_lifecycle_policy" "service" {
  for_each = var.lifecycle_policy_max_images == null ? {} : aws_ecr_repository.service

  repository = each.value.name

  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Keep only the latest ${var.lifecycle_policy_max_images} images"
        selection = {
          tagStatus   = "any"
          countType   = "imageCountMoreThan"
          countNumber = var.lifecycle_policy_max_images
        }
        action = {
          type = "expire"
        }
      }
    ]
  })
}
