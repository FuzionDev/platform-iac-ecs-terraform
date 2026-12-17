# Rough monthly cost

Approximate us-east-1 on-demand prices, checked December 2026, before traffic and data transfer. Always confirm with the [AWS Pricing Calculator](https://calculator.aws/) for your region.

| Item | Unit price | Small dev | Small prod |
| --- | --- | --- | --- |
| Fargate | $0.04048 per vCPU-hour, $0.004446 per GB-hour | ~$18 (one 0.5 vCPU / 1 GB task) | ~$36 (two tasks) |
| Application Load Balancer | $0.0225 per hour + LCUs | ~$22 | ~$22+ |
| NAT gateway | $0.045 per hour + $0.045 per GB | ~$33 (one) | ~$33 to $66 (one or two) |
| RDS Postgres db.t4g.micro + 20 GB | — | ~$14 (single-AZ) | ~$30 (Multi-AZ) |
| Public IPv4 addresses | $0.005 per hour each | ~$11 | ~$15 |
| WAF | $5 per web ACL + $1 per rule + $0.60 per million requests | off | ~$10 |
| Secrets Manager, logs, ECR | $0.40 per secret, $0.50 per GB logs | ~$5 | ~$10 |
| VPC flow logs (on in prod) | $0.50 per GB ingested, $0.03 per GB stored | off | ~$2 to $5 |
| **Total** | | **~$105** | **~$155 to $190** |

## Ways to spend less

- Keep `single_nat_gateway = true` outside prod.
- Use smaller task sizes (`cpu = 256`, `memory = 512`) for low-traffic services.
- Leave `database.multi_az` off outside prod (the default).
- Share one environment for dev and staging until you need both.

AWS announced new WAF pricing from 1 February 2027 (a per-resource fee instead of per-ACL and per-rule fees). Check the WAF pricing page after that date.
