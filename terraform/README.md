# Infraestructura en Azure con Terraform — Sistema de Inventario UPN

Este directorio contiene las definiciones de Infraestructura como Código (IaC) en **Terraform** con **Estado Remoto en Azure Blob Storage (`rg-terraform-state`)** para desplegar de forma centralizada la arquitectura **PaaS + Red Interna (`VNet`)** del Sistema de Inventario UPN (**Frontend Flutter Web + Backend .NET 8 + Azure SQL Database con auto-seed opcional**) en **Microsoft Azure**.

---

## 🏗️ Recursos Desplegados

* **Estado Remoto (`providers.tf`)**: Storage Account `sttfstateupninventario` en `rg-terraform-state` (compartido para todo el equipo)
* **Grupo de Recursos (`network.tf`)**: `rg-upn-inventario`
* **Red Virtual (`network.tf`)**: `vnet-<project_prefix>` (`10.0.0.0/16`) con Subred `snet-backend` (`10.0.1.0/24`), Service Endpoint `Microsoft.Sql` y delegación `Microsoft.Web/serverFarms`
* **Base de Datos (`database.tf`)**: Servidor lógico `sql-<project_prefix>`, base de datos `BD_INVENTARIO_UPN`, regla de red interna `allow-snet-backend-internal` y **carga automática opcional (`terraform_data.sql_seed`)** de las 6 tablas, 11 SPs y datos semilla
* **Backend API (`backend_app.tf`)**: Plan `asp-<project_prefix>` (`B1` Linux) y Web App `api-<project_prefix>` (`.NET 8`) integrada a `snet-backend` con cadena `CadenaSQL` preconfigurada
* **Frontend Web (`frontend_web.tf`)**: Static Web App `swa-<project_prefix>` (`Free` $0/mes con SSL/HTTPS y CDN)

---

## 📊 Especificación Técnica (`terraform-docs`)

<!-- BEGIN_TF_DOCS -->
### Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.0.0 |
| <a name="requirement_azurerm"></a> [azurerm](#requirement\_azurerm) | ~> 3.0 |

### Providers

| Name | Version |
|------|---------|
| <a name="provider_azurerm"></a> [azurerm](#provider\_azurerm) | ~> 3.0 |
| <a name="provider_terraform"></a> [terraform](#provider\_terraform) | built-in |

### Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_app_service_sku"></a> [app\_service\_sku](#input\_app\_service\_sku) | Plan de tarifa del App Service (B1: Gratis 12 meses en Azure for Students y soporta Red Virtual VNet; F1: Gratis permanente sin VNet) | `string` | `"B1"` | no |
| <a name="input_enable_sql_seed"></a> [enable\_sql\_seed](#input\_enable\_sql\_seed) | Condición opcional: si es true, ejecuta por única vez el script SQL (tablas, 11 SPs y datos semilla) al crear la base de datos | `bool` | `true` | no |
| <a name="input_enable_vnet_integration"></a> [enable\_vnet\_integration](#input\_enable\_vnet\_integration) | Habilita la integración del App Service con la subred privada y restringe Azure SQL a la red interna (Requiere SKU B1 o superior) | `bool` | `true` | no |
| <a name="input_location"></a> [location](#input\_location) | Región principal de Azure para la Red Virtual, el App Service y Azure SQL Database | `string` | `"eastus"` | no |
| <a name="input_project_prefix"></a> [project\_prefix](#input\_project\_prefix) | Prefijo único global para nombrar el App Service, el servidor SQL y el Static Web App | `string` | `"upninventario"` | no |
| <a name="input_resource_group_name"></a> [resource\_group\_name](#input\_resource\_group\_name) | Nombre del Grupo de Recursos en Microsoft Azure donde se alojará toda la arquitectura | `string` | `"rg-upn-inventario"` | no |
| <a name="input_sql_admin_password"></a> [sql\_admin\_password](#input\_sql\_admin\_password) | Contraseña del administrador de Azure SQL Server (Mínimo 12 caracteres, mayúsculas, minúsculas, números y símbolos) | `string` | n/a | yes |
| <a name="input_sql_admin_username"></a> [sql\_admin\_username](#input\_sql\_admin\_username) | Nombre del usuario administrador del servidor lógico Azure SQL (No usar nombres reservados como admin, sa o root) | `string` | `"sqladminupn"` | no |
| <a name="input_sql_database_name"></a> [sql\_database\_name](#input\_sql\_database\_name) | Nombre de la base de datos de inventario en Azure SQL | `string` | `"BD_INVENTARIO_UPN"` | no |
| <a name="input_sql_script_path"></a> [sql\_script\_path](#input\_sql\_script\_path) | Ruta al archivo SQL de inicialización (apunta por defecto a ../database/01_schema_and_seed.sql o a la ruta del repositorio Backend) | `string` | `"../database/01_schema_and_seed.sql"` | no |
| <a name="input_sql_sku_name"></a> [sql\_sku\_name](#input\_sql\_sku\_name) | SKU de Azure SQL Database (Basic: 5 DTU económico; GP_S_Gen5_1: Serverless compatible con Free Offer) | `string` | `"Basic"` | no |
| <a name="input_static_web_app_location"></a> [static\_web\_app\_location](#input\_static\_web\_app\_location) | Región de Azure para el Static Web App del Frontend (Regiones soportadas: eastus2, centralus, westus2, westeurope, eastasia) | `string` | `"eastus2"` | no |

### Outputs

| Name | Description |
|------|-------------|
| <a name="output_backend_api_url"></a> [backend\_api\_url](#output\_backend\_api\_url) | URL base de la API REST (.NET 8) para configurar en los servicios de Flutter |
| <a name="output_backend_swagger_url"></a> [backend\_swagger\_url](#output\_backend\_swagger\_url) | URL pública de la documentación interactiva Swagger UI del Backend |
| <a name="output_backend_webapp_name"></a> [backend\_webapp\_name](#output\_backend\_webapp\_name) | Nombre del recurso Azure App Service del Backend (para el pipeline de GitHub Actions) |
| <a name="output_frontend_static_webapp_name"></a> [frontend\_static\_webapp\_name](#output\_frontend\_static\_webapp\_name) | Nombre del recurso Azure Static Web App del Frontend |
| <a name="output_frontend_web_url"></a> [frontend\_web\_url](#output\_frontend\_web\_url) | URL pública con HTTPS del Frontend en Azure Static Web App |
| <a name="output_resource_group_name"></a> [resource\_group\_name](#output\_resource\_group\_name) | Nombre del Grupo de Recursos desplegado en Azure |
| <a name="output_sql_database_name"></a> [sql\_database\_name](#output\_sql\_database\_name) | Nombre de la base de datos creada en Azure SQL |
| <a name="output_sql_server_fqdn"></a> [sql\_server\_fqdn](#output\_sql\_server\_fqdn) | FQDN del servidor lógico Azure SQL (ej. sql-upninventario.database.windows.net) |
| <a name="output_static_web_app_api_key"></a> [static\_web\_app\_api\_key](#output\_static\_web\_app\_api\_key) | Token de despliegue (API Key) del Static Web App para el secret AZURE_STATIC_WEB_APPS_API_TOKEN en GitHub |
<!-- END_TF_DOCS -->
