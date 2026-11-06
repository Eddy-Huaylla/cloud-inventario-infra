# 1. Plan de App Service (Linux)
resource "azurerm_service_plan" "plan" {
  name                = "asp-${var.project_prefix}"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  os_type             = "Linux"
  sku_name            = var.app_service_sku
}

# 2. Azure App Service (Web API .NET 8)
resource "azurerm_linux_web_app" "api" {
  name                = "api-${var.project_prefix}"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  service_plan_id     = azurerm_service_plan.plan.id
  https_only          = true

  # Conecta el App Service a la Subred Interna snet-backend (VNet Integration)
  virtual_network_subnet_id = var.enable_vnet_integration ? azurerm_subnet.snet_backend.id : null

  site_config {
    always_on              = var.app_service_sku != "F1"
    vnet_route_all_enabled = var.enable_vnet_integration

    application_stack {
      dotnet_version = "8.0"
    }

    cors {
      allowed_origins = ["*"]
    }
  }

  app_settings = {
    "ASPNETCORE_ENVIRONMENT" = "Production"
  }

  # Inyección automática de la cadena de conexión CadenaSQL hacia Azure SQL Database
  connection_string {
    name  = "CadenaSQL"
    type  = "SQLAzure"
    value = "Server=tcp:${azurerm_mssql_server.sql.fully_qualified_domain_name},1433;Initial Catalog=${azurerm_mssql_database.db.name};Persist Security Info=False;User ID=${var.sql_admin_username};Password=${var.sql_admin_password};MultipleActiveResultSets=False;Encrypt=True;TrustServerCertificate=False;Connection Timeout=30;"
  }

  depends_on = [
    azurerm_service_plan.plan,
    azurerm_mssql_database.db
  ]
}
