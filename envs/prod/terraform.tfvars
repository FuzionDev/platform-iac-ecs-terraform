environment = "prod"

tags = {
  Owner      = "platform"
  Repository = "platform-iac-ecs-terraform"
  Env        = "prod"
}

# Before the first prod apply:
# - set certificate_arn, public_base_url and route53 records for your domain
# - set github_deploy_enabled and github_deploy_repositories if CI deploys the services
# - deploy with unique image tags such as the git SHA: ECR tags are immutable in prod

# AWS WAF on the load balancer. Roughly $10/month plus $0.60 per million requests
# (AWS pricing as of Dec 2026; AWS announced new WAF pricing from 1 Feb 2027).
waf = {
  enabled = true
}
