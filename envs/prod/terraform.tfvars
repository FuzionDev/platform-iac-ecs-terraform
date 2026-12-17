environment = "prod"

tags = {
  Owner      = "platform"
  Repository = "platform-iac-ecs-terraform"
  Env        = "prod"
}

# Before the first prod apply:
# - set certificate_arn, public_base_url and route53 records for your domain
# - set github_deploy_enabled and github_deploy_repositories if CI deploys the services
