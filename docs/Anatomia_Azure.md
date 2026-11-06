# Anatomía de los Recursos en Azure (`rg-upn-inventario`)

Al desplegar el Sistema de Inventario UPN en **Microsoft Azure** mediante Terraform, el Portal de Azure mostrará múltiples componentes interconectados dentro del Grupo de Recursos. En la computación en la nube, una arquitectura moderna es un "rompecabezas" donde cada pieza cumple un rol de cómputo, almacenamiento o seguridad.

A continuación se detalla el significado, propósito y costo de cada recurso desplegado:

---

### 1. `vnet-<project_prefix>` (Red Virtual - Azure VNet) 🌐
* **Qué es:** La "red privada interna" del sistema en la nube (`10.0.0.0/16`).
* **Para qué sirve:** Contiene la subred `snet-backend` (`10.0.1.0/24`) con el *Service Endpoint* `Microsoft.Sql` y la delegación `Microsoft.Web/serverFarms`. Permite que el Backend `.NET 8` se comunique con la base de datos SQL sin exponer el tráfico a internet público.
* **Costo:** **100% Gratis siempre.**

### 2. `asp-<project_prefix>` (App Service Plan) 🖥️
* **Qué es:** El procesador (vCPU) y la memoria (RAM) subyacentes asignados por Azure en Linux.
* **Para qué sirve:** Es el motor físico/virtual que sostiene al `App Service`. En el plan **`B1 (Basic)`**, habilita la capacidad de conectarse a la Red Virtual Privada (`VNet Integration`) y mantener la API encendida (`Always On`).
* **Costo:** **Gratis por 12 meses (750 horas/mes)** con cuenta *Azure for Students* (o $0 permanente si se cambia a `F1 Free`).

### 3. `api-<project_prefix>` (Azure App Service — Web App) ⚙️
* **Qué es:** El servicio PaaS que aloja y publica la API REST en **.NET 8**.
* **Para qué sirve:** Expone los endpoints (`/api/Logueo`, `/api/Combos`, `/api/Producto`, `/api/Inventario`) y la documentación interactiva **Swagger UI** (`/swagger`) bajo un dominio seguro con certificado SSL/HTTPS gratuito (`https://api-....azurewebsites.net`). Además, recibe inyectada automáticamente por Terraform la cadena de conexión `CadenaSQL`.
* **Costo:** **Incluido gratis** dentro del *App Service Plan*.

### 4. `sql-<project_prefix>` (Servidor Lógico de Azure SQL) 🛡️
* **Qué es:** El "guardián administrativo" de las bases de datos SQL.
* **Para qué sirve:** Gestiona el usuario administrador (`sqladminupn`), la versión mínima de cifrado (`TLS 1.2`) y la **Regla de Red Virtual (`allow-snet-backend-internal`)**, bloqueando cualquier intento de conexión desde internet y autorizando únicamente a la subred `snet-backend` del App Service.
* **Costo:** **100% Gratis siempre.**

### 5. `BD_INVENTARIO_UPN` (Azure SQL Database) 🗄️
* **Qué es:** La base de datos relacional PaaS en SQL Server.
* **Para qué sirve:** Almacena físicamente las **6 tablas** (`Area`, `Unidad`, `TipoMovimiento`, `Usuario`, `Producto`, `Inventario`) y ejecuta los **11 procedimientos almacenados (`usp_*`)** que controlan el kardex y el stock.
* **Costo:** En SKU `Basic` (5 DTU, 2 GB) cuesta ~$0.16 USD/día (~$4.90 USD/mes), o **$0.00 USD/mes** activando la *Free Offer Serverless* de Azure.

### 6. `swa-<project_prefix>` (Azure Static Web App) ⚡
* **Qué es:** El servidor web global con CDN para el Frontend compilado en **Flutter Web** (`build/web/`).
* **Para qué sirve:** Entrega la interfaz gráfica al navegador del usuario bajo un dominio con **certificado HTTPS gratuito** (`https://swa-....azurestaticapps.net`). Este certificado HTTPS es indispensable para que Chrome y Edge permitan activar el micrófono del módulo de reconocimiento de voz (`speech_to_text`).
* **Costo:** **100% Gratis para siempre ($0.00 USD/mes)** en el plan `Free` (incluye 100 GB de ancho de banda y SSL).

### 7. `sttfstateupninventario` en `rg-terraform-state` (Cuenta de Almacenamiento / Estado Remoto) 📦
* **Qué es:** La "Bóveda" compartida del estado de Terraform (`upn-inventario.tfstate`).
* **Para qué sirve:** Almacena en Azure Blob Storage la memoria de todos los recursos creados por Terraform. Permite que cualquier integrante del equipo ejecute `terraform plan` o `terraform apply` desde su propia computadora contra el mismo Grupo de Recursos sin pisar ni duplicar la infraestructura.

### 8. `NetworkWatcher_<region>` 👁️
* **Qué es:** Un servicio nativo de diagnóstico de red de Microsoft Azure.
* **Para qué sirve:** Azure lo crea automáticamente cuando detecta una Red Virtual (`VNet`) en la región para monitorear la salud de los enlaces internos a nivel de centro de datos.
* **Costo:** **Sin costo adicional.**
