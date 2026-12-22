output "database_name" {
  value = snowflake_database.project_db.name
}

output "warehouse_name" {
  value = snowflake_warehouse.project_wh.name
}

output "engineer_role" {
  value = snowflake_account_role.engineer.name
}

output "reader_role" {
  value = snowflake_account_role.reader.name
}
