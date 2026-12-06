variable "resource_group_name" {
  type        = string
  default     = "rg-upn-inventario"
  description = "Nombre del Grupo de Recursos en Microsoft Azure donde se alojará toda la arquitectura"
}

variable "location" {
  type        = string
  default     = "mexicocentral"
  description = "Región de Azure para todos los recursos del laboratorio (mexicocentral: compatible con Azure for Students para App Service F1, SQL Server y Storage)"
}

variable "project_prefix" {
  type        = string
  default     = "upninventario"
  description = "Prefijo único global para nombrar el App Service, el servidor SQL y la cuenta de Storage"
}

variable "app_service_sku" {
  type        = string
  default     = "F1"
  description = "Plan de tarifa del App Service (F1: Plan Gratuito con cuota garantizada para Azure for Students; B1: Requiere cuota adicional)"
}

variable "enable_vnet_integration" {
  type        = bool
  default     = false
  description = "Habilita la integración del App Service con la subred privada (Requiere SKU B1 o superior; en F1 se usa false y seguridad por firewall de Azure)"
}

variable "sql_admin_username" {
  type        = string
  default     = "sqladminupn"
  description = "Nombre del usuario administrador del servidor lógico Azure SQL (No usar nombres reservados como admin, sa o root)"
}

variable "sql_admin_password" {
  type        = string
  sensitive   = true
  description = "Contraseña del administrador de Azure SQL Server (Mínimo 12 caracteres, mayúsculas, minúsculas, números y símbolos)"
}

variable "sql_database_name" {
  type        = string
  default     = "BD_INVENTARIO_UPN"
  description = "Nombre de la base de datos de inventario en Azure SQL"
}

variable "sql_sku_name" {
  type        = string
  default     = "Basic"
  description = "SKU de Azure SQL Database (Basic: 5 DTU económico; GP_S_Gen5_1: Serverless compatible con Free Offer)"
}

variable "enable_sql_seed" {
  type        = bool
  default     = true
  description = "Condición opcional: si es true, ejecuta por única vez el script SQL (tablas, 11 SPs y datos semilla) al crear la base de datos"
}

variable "sql_script_path" {
  type        = string
  default     = "../database/01_schema_and_seed.sql"
  description = "Ruta al archivo SQL de inicialización (apunta por defecto a ../database/01_schema_and_seed.sql o a la ruta del repositorio Backend)"
}

variable "enable_frontdoor" {
  type        = bool
  default     = false
  description = "Habilita Azure Front Door Standard con política WAF perimetral (Capa 7). Por defecto false para operar sin costo fijo; se activa en true durante evaluaciones o sustentación"
}
