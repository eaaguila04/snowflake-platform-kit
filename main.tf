locals {
  prefix   = "${var.env_name}_${var.project_name}"
  db_name  = "${local.prefix}_DB"
  wh_name  = "WH_${local.prefix}"
  eng_role = "${local.prefix}_ENGINEER"
  rdr_role = "${local.prefix}_READER"
  schemas  = ["RAW", "XFM", "MDL", "RPT", "OPS", "SECURITY"]
}

resource "snowflake_database" "project_db" {
  name    = local.db_name
  comment = "Otto-Lite project ${var.project_name} (${var.env_name}), managed by Terraform"
}

resource "snowflake_schema" "medallion" {
  for_each            = toset(local.schemas)
  database            = snowflake_database.project_db.name
  name                = each.value
  with_managed_access = true
  is_transient        = false
}

resource "snowflake_warehouse" "project_wh" {
  name                = local.wh_name
  warehouse_size      = "X-SMALL"
  auto_suspend        = 60
  auto_resume         = true
  initially_suspended = true
  comment             = "Default warehouse for ${local.prefix}"
}

resource "snowflake_account_role" "engineer" {
  name    = local.eng_role
  comment = "Full access to ${local.db_name} schemas"
}

resource "snowflake_account_role" "reader" {
  name    = local.rdr_role
  comment = "Read-only access to MDL and RPT in ${local.db_name}"
}

resource "snowflake_grant_privileges_to_account_role" "db_usage_engineer" {
  account_role_name = snowflake_account_role.engineer.name
  privileges        = ["USAGE", "CREATE SCHEMA"]
  on_account_object {
    object_type = "DATABASE"
    object_name = snowflake_database.project_db.name
  }
}

resource "snowflake_grant_privileges_to_account_role" "db_usage_reader" {
  account_role_name = snowflake_account_role.reader.name
  privileges        = ["USAGE"]
  on_account_object {
    object_type = "DATABASE"
    object_name = snowflake_database.project_db.name
  }
}

resource "snowflake_grant_privileges_to_account_role" "wh_usage_engineer" {
  account_role_name = snowflake_account_role.engineer.name
  privileges        = ["USAGE", "OPERATE"]
  on_account_object {
    object_type = "WAREHOUSE"
    object_name = snowflake_warehouse.project_wh.name
  }
}

resource "snowflake_grant_privileges_to_account_role" "wh_usage_reader" {
  account_role_name = snowflake_account_role.reader.name
  privileges        = ["USAGE"]
  on_account_object {
    object_type = "WAREHOUSE"
    object_name = snowflake_warehouse.project_wh.name
  }
}

resource "snowflake_grant_privileges_to_account_role" "reader_schemas" {
  for_each          = toset(["MDL", "RPT"])
  account_role_name = snowflake_account_role.reader.name
  privileges        = ["USAGE"]
  on_schema {
    schema_name = "\"${snowflake_database.project_db.name}\".\"${each.value}\""
  }

  depends_on = [snowflake_schema.medallion]
}
