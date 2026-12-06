output "resource_group_name" {
  value       = azurerm_resource_group.rg.name
  description = "Nombre del Grupo de Recursos desplegado en Azure"
}

output "backend_webapp_name" {
  value       = azurerm_linux_web_app.api.name
  description = "Nombre del recurso Azure App Service del Backend (para el pipeline de GitHub Actions)"
}

output "backend_api_url" {
  value       = "https://${azurerm_linux_web_app.api.default_hostname}/api"
  description = "URL base de la API REST (.NET 8) para configurar en los servicios de Flutter"
}

output "backend_swagger_url" {
  value       = "https://${azurerm_linux_web_app.api.default_hostname}/swagger"
  description = "URL pública de la documentación interactiva Swagger UI del Backend"
}

output "frontend_storage_account_name" {
  value       = azurerm_storage_account.frontend.name
  description = "Nombre de la cuenta de almacenamiento del Frontend (para GitHub Actions y despliegues)"
}

output "frontend_web_url" {
  value       = azurerm_storage_account.frontend.primary_web_endpoint
  description = "URL pública con HTTPS del Frontend en Azure Storage Static Website"
}

output "sql_server_fqdn" {
  value       = azurerm_mssql_server.sql.fully_qualified_domain_name
  description = "FQDN del servidor lógico Azure SQL (ej. sql-upninventario.database.windows.net)"
}

output "sql_database_name" {
  value       = azurerm_mssql_database.db.name
  description = "Nombre de la base de datos creada en Azure SQL"
}

output "frontdoor_endpoint_url" {
  value       = var.enable_frontdoor ? "https://${azurerm_cdn_frontdoor_endpoint.endpoint[0].host_name}" : null
  description = "URL global HTTPS de Azure Front Door con protección WAF (si enable_frontdoor = true)"
}
