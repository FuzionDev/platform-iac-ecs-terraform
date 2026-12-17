variable "name_prefix" {
  description = "Prefix used for database resource names."
  type        = string
}

variable "database" {
  description = "Database configuration."
  type = object({
    enabled                       = bool
    engine                        = optional(string, "postgres")
    engine_version                = optional(string)
    snapshot_identifier           = optional(string)
    db_name                       = optional(string, "app")
    username                      = optional(string, "app")
    instance_class                = optional(string, "db.t4g.micro")
    allocated_storage             = optional(number, 20)
    max_allocated_storage         = optional(number, 100)
    storage_type                  = optional(string, "gp3")
    storage_encrypted             = optional(bool, true)
    port                          = optional(number, 5432)
    multi_az                      = optional(bool, false)
    publicly_accessible           = optional(bool, false)
    apply_immediately             = optional(bool, false)
    deletion_protection           = optional(bool, false)
    skip_final_snapshot           = optional(bool, true)
    final_snapshot_identifier     = optional(string)
    backup_retention_period       = optional(number, 7)
    create_credentials_secret     = optional(bool, true)
    manage_master_user_password   = optional(bool, false)
    master_user_secret_kms_key_id = optional(string)
    subnet_type                   = optional(string, "private")
    allowed_cidr_blocks           = optional(list(string), [])
  })
}

variable "subnet_ids" {
  description = "Subnet IDs for the DB subnet group."
  type        = list(string)
}

variable "service_security_group_id" {
  description = "Security group allowed to reach the database."
  type        = string
}

variable "vpc_id" {
  description = "VPC ID."
  type        = string
}

variable "tags" {
  description = "Tags applied to supported resources."
  type        = map(string)
  default     = {}
}
