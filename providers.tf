terraform {
  required_version = ">= 1.5.0"

  cloud {
    organization = "eaaguila04-org"

    workspaces {
      name = "snowflake-platform-kit-dev"
    }
  }

  required_providers {
    snowflake = {
      source  = "snowflakedb/snowflake"
      version = "~> 2.0"
    }
  }
}

provider "snowflake" {
  organization_name = var.snowflake_organization_name
  account_name      = var.snowflake_account_name
  user              = var.snowflake_user
  role              = "PROJECT_ADMIN"
}
