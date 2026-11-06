# 1. Servidor Lógico de Azure SQL
resource "azurerm_mssql_server" "sql" {
  name                         = "sql-${var.project_prefix}"
  resource_group_name          = azurerm_resource_group.rg.name
  location                     = azurerm_resource_group.rg.location
  version                      = "12.0"
  administrator_login          = var.sql_admin_username
  administrator_login_password = var.sql_admin_password
  minimum_tls_version          = "1.2"
}

# 2. Base de Datos Relacional (BD_INVENTARIO_UPN)
resource "azurerm_mssql_database" "db" {
  name                 = var.sql_database_name
  server_id            = azurerm_mssql_server.sql.id
  collation            = "SQL_Latin1_General_CP1_CI_AS"
  sku_name             = var.sql_sku_name
  max_size_gb          = 2
  zone_redundant       = false
  storage_account_type = "Local"
}

# 3. Regla de Red Interna (Autoriza únicamente el tráfico proveniente de la subred snet-backend)
resource "azurerm_mssql_virtual_network_rule" "allow_backend_subnet" {
  count     = var.enable_vnet_integration ? 1 : 0
  name      = "allow-snet-backend-internal"
  server_id = azurerm_mssql_server.sql.id
  subnet_id = azurerm_subnet.snet_backend.id

  depends_on = [azurerm_subnet.snet_backend]
}

# 4. Regla alternativa de Firewall para Servicios de Azure (Solo se activa si enable_vnet_integration = false, ej. en plan F1)
resource "azurerm_mssql_firewall_rule" "allow_azure_services" {
  count            = var.enable_vnet_integration ? 0 : 1
  name             = "AllowAllWindowsAzureIps"
  server_id        = azurerm_mssql_server.sql.id
  start_ip_address = "0.0.0.0"
  end_ip_address   = "0.0.0.0"
}

# 5. Inicialización Opcional por Única Vez de Esquema, SPs y Datos Semilla (Controlado por var.enable_sql_seed)
resource "terraform_data" "sql_seed" {
  count = var.enable_sql_seed ? 1 : 0

  triggers_replace = [
    azurerm_mssql_database.db.id
  ]

  provisioner "local-exec" {
    command = "bash ${path.module}/../scripts/seed-sql.sh"
    environment = {
      RESOURCE_GROUP = azurerm_resource_group.rg.name
      SQL_SERVER     = azurerm_mssql_server.sql.name
      SQL_FQDN       = azurerm_mssql_server.sql.fully_qualified_domain_name
      SQL_DB         = azurerm_mssql_database.db.name
      SQL_USER       = var.sql_admin_username
      SQL_PASSWORD   = var.sql_admin_password
      SQL_SCRIPT     = "${path.module}/${var.sql_script_path}"
    }
  }

  depends_on = [
    azurerm_mssql_database.db
  ]
}
