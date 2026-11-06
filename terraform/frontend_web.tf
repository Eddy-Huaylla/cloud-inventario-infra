# 1. Cuenta de Almacenamiento para Sitio Web Estático del Frontend (Flutter Web)
resource "azurerm_storage_account" "frontend" {
  name                     = "st${var.project_prefix}web"
  resource_group_name      = azurerm_resource_group.rg.name
  location                 = azurerm_resource_group.rg.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  account_kind             = "StorageV2"
  https_traffic_only_enabled = true
  min_tls_version          = "TLS1_2"

  static_website {
    index_document     = "index.html"
    error_404_document = "index.html"
  }
}

