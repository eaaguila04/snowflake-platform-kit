variable "project_name" {
  description = "Upper-case project identifier (e.g., SALES_DEMO, TF_DEMO)"
  type        = string

  validation {
    condition     = can(regex("^[A-Z][A-Z0-9_]*$", var.project_name))
    error_message = "project_name must start with a letter and contain only uppercase letters, numbers, and underscores."
  }
}

variable "env_name" {
  description = "Environment prefix (DEV, TST, or PRD)"
  type        = string
  default     = "DEV"

  validation {
    condition     = contains(["DEV", "TST", "PRD"], var.env_name)
    error_message = "env_name must be DEV, TST, or PRD."
  }
}

variable "snowflake_organization_name" {
  description = "Snowflake organization name (from ORG-ACCOUNT)"
  type        = string
}

variable "snowflake_account_name" {
  description = "Snowflake account name (from ORG-ACCOUNT)"
  type        = string
}

variable "snowflake_user" {
  description = "Snowflake service or named user"
  type        = string
}

variable "snowflake_private_key" {
  description = "PEM private key (pass via TF_VAR_snowflake_private_key)"
  type        = string
  sensitive   = true
  default     = null
}
