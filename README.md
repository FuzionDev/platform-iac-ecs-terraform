# platform-iac-ecs-terraform

Terraform for running containerised services on **AWS ECS Fargate**: network, load balancer, services, database, secrets, WAF, alarms and GitHub Actions deploys, for any number of services and environments.

Built and maintained by [FuzionDev](https://github.com/FuzionDev). We use this layout to run client products on AWS.

This is the plain Terraform edition: no Ruby or extra tooling, just `terraform` and a Makefile. If your team already uses Terraspace, see [platform-iac-ecs](https://github.com/FuzionDev/platform-iac-ecs), which covers the same stack.

## What it creates

- **Network:** VPC with public and private subnets, Internet Gateway, and a NAT gateway (one shared, or one per AZ). Or reuse an existing VPC. Optional VPC flow logs to CloudWatch, on in prod.
- **Services:** an ECS cluster and one Fargate service per entry in a `services` map (for example `website`, `frontend`, `backend`, `admin`, workers), each with its own ECR repository, task definition, IAM roles and log group.
- **Routing:** one shared Application Load Balancer with path-based rules, optional HTTPS and Route53 records.
- **Database (optional):** RDS Postgres, encrypted, private, with Terraform- or RDS-managed credentials. Prod defaults to Multi-AZ, deletion protection and a final snapshot.
- **Security:** optional AWS WAF (rate limiting plus AWS managed rules, on in prod), Secrets Manager references per service, least-privilege task roles.
- **Operations:** CloudWatch alarms (ECS CPU, RDS CPU and storage, ALB 5xx) with email alerts, and an optional monthly AWS budget.
- **Deploys:** an optional GitHub OIDC role, so your app repositories can push images and update services without long-lived AWS keys.

## Layout

```text
bootstrap/            run once per account: S3 bucket for Terraform state
modules/              alb, ecr_repositories, ecs_cluster, ecs_iam, ecs_services,
                      github_deploy_iam, log_groups, network, rds_database,
                      s3_bucket, target_groups, waf
stacks/ecs_app/       wires the modules together (the Terraform root)
envs/base.tfvars      settings shared by every environment
envs/<env>/           terraform.tfvars overrides + backend.hcl for that environment
Makefile              make plan / apply / destroy ENV=<env>
```

## Quick start

Requires Terraform 1.15+, AWS credentials and `make`.

```bash
# 1. Once per AWS account: create the state bucket
cd bootstrap
terraform init && terraform apply -var bucket_name=<your-unique-state-bucket>
cd ..

# 2. Point each environment at that bucket
cp envs/dev/backend.hcl.example envs/dev/backend.hcl   # then edit bucket and region

# 3. Describe your services in envs/base.tfvars, then
make plan ENV=dev
make apply ENV=dev
```

Add an environment by copying `envs/dev` to `envs/<name>` and changing `environment` and the state `key`.

## Configuring services

```hcl
services = {
  backend = {
    container_port       = 8080
    path_patterns        = ["/api/*"]
    listener_priority    = 120
    health_check_path    = "/health"
    health_check_matcher = "200-399"
    cpu                  = 512
    memory               = 1024
    desired_count        = 2
    environment = {
      NODE_ENV = "production"
    }
    secrets = {
      JWT_SECRET = "secret-name:my-app/backend/JWT_SECRET"
    }
  }
}
```

- With `create_ecr_repository = true` the stack creates an ECR repository and runs `<repo_url>:<image_tag>`. If you build images elsewhere, set it to `false` and provide `image_uri`.
- Secrets can be Secrets Manager ARNs or `secret-name:<name>` references. The execution role gets read access to exactly those secrets.

In prod, ECR repositories default to IMMUTABLE tags, so a pushed tag can never be overwritten. Deploy prod with unique tags (for example the git commit SHA) instead of `latest`, or set `ecr_image_tag_mutability = "MUTABLE"`.

### HTTPS and DNS

```hcl
certificate_arn = "arn:aws:acm:us-east-1:123456789012:certificate/example"
public_base_url = "https://app.example.com"

route53 = {
  enabled            = true
  hosted_zone_id     = "Z1234567890"
  alias_record_names = ["example.com", "app.example.com"]
  cname_records      = { "www.example.com" = "example.com" }
}
```

### Database

Set `database = { enabled = true }`. The service named in `database_service_name` receives `DB_HOST`, `DB_NAME` and `DB_PORT`, plus `DB_USER` and `DB_PASSWORD` when `manage_master_user_password = true`.

By default Terraform generates the password, so it ends up in Terraform state. Keep state in the encrypted bootstrap bucket, or set `manage_master_user_password = true` to let RDS manage it.

### App bucket

Set `app_bucket = { enabled = true }`. The service named in `app_bucket_service_name` receives `S3_BUCKET` and `S3_REGION`, and its task role gets access to that bucket and its KMS key.

### GitHub Actions deploys

```hcl
github_deploy_enabled      = true
github_deploy_repositories = ["your-org/your-backend", "your-org/your-frontend"]
github_deploy_branches     = ["main"]
```

Only one stack per AWS account should create the GitHub OIDC provider (`github_deploy_create_oidc_provider = true`). Others reuse it.

### WAF

```hcl
waf = {
  enabled    = true
  rate_limit = 2000   # requests per IP per 5 minutes
  count_only = false  # true = log matches without blocking
}
```

### VPC flow logs

Set `enable_flow_logs = true` (on by default in prod). VPC flow logs go to the CloudWatch log group `/vpc/<name>-<env>/flow-logs` and are kept for `flow_logs_retention_days` (30 by default). They cost about $0.50 per GB ingested, usually a few dollars a month for a small app.

## CI

- `.github/workflows/ci.yml` checks formatting, validates the stack and bootstrap, and runs Checkov (report-only). Findings that are by design in a public web template (internet-facing load balancer, HTTP before a certificate is set, outbound access to any address) are skipped inline with `#checkov:skip` comments that give the reason.
- `.github/workflows/deploy.yml` plans or applies one environment through a GitHub OIDC role. Set the repository variables `AWS_ROLE_TO_ASSUME` and `TF_STATE_BUCKET`, and add required reviewers to the `prod` environment.

## What it costs

See [docs/costs.md](docs/costs.md) for rough monthly numbers. The short version: a small dev environment with one NAT gateway is roughly $75 to $110 a month, before traffic. Most of it is fixed cost (NAT gateway, load balancer, public IPs), not your app.

## Need help?

FuzionDev sets up and runs this for startups: AWS architecture, migrations, CI/CD and resident DevOps. Reach us through the [FuzionDev GitHub profile](https://github.com/FuzionDev).

## License

MIT
