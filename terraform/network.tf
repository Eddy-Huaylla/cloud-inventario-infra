# 1. Grupo de Recursos Centralizado
resource "azurerm_resource_group" "rg" {
  name     = var.resource_group_name
  location = var.location
}

# 2. Red Virtual Privada (VNet 10.0.0.0/16)
resource "azurerm_virtual_network" "vnet" {
  name                = "vnet-${var.project_prefix}"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  address_space       = ["10.0.0.0/16"]
}

# 3. Subred del Backend con Service Endpoint Microsoft.Sql y Delegación para App Service
resource "azurerm_subnet" "snet_backend" {
  name                 = "snet-backend"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.0.1.0/24"]

  # Permite que el tráfico hacia Azure SQL viaje por la red interna de Azure sin costo adicional ($0)
  service_endpoints = ["Microsoft.Sql"]

  # Delegación requerida por Azure para conectar el App Service (VNet Integration)
  delegation {
    name = "delegation-app-service"

    service_delegation {
      name    = "Microsoft.Web/serverFarms"
      actions = ["Microsoft.Network/virtualNetworks/subnets/action"]
    }
  }

  depends_on = [azurerm_virtual_network.vnet]
}
