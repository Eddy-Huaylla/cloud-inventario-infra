# Guía de Desarrollo y Configuración del Entorno (`DEVELOPMENT.md`)

Esta guía explica cómo preparar tu entorno local, iniciar sesión en Microsoft Azure, inicializar la **Bóveda de Estado Remoto en Azure (`rg-terraform-state`)** para trabajo en equipo y ejecutar los comandos de **Terraform**.

---

## 🛠️ Requisitos Previos

* **Docker Desktop** activo en tu equipo.
* **Visual Studio Code** con la extensión **Dev Containers** (`ms-vscode-remote.remote-containers`).
* Una **Suscripción activa de Microsoft Azure** (*Azure for Students*, *Free Trial* o *Pay-As-You-Go*).

---

## 🚀 Flujo de Trabajo en el Dev Container

### 1. Iniciar el Entorno Aislado
1. Abre la carpeta `/home/web/sites/cloud/UPN-INVENTARIO2-INFRA` en **VS Code**.
2. Presiona **`Ctrl + Shift + P`** (o `F1`) y selecciona:
   ```text
   Dev Containers: Reopen in Container
   ```
3. Docker levantará el contenedor con **Terraform**, **Azure CLI (`az`)**, **`sqlcmd` (`mssql-tools18`)** y las extensiones oficiales de HashiCorp y Azure preinstaladas.

---

### 2. Autenticación en Microsoft Azure (`az login`)

En entornos **Docker / Dev Containers / WSL2**, el método recomendado y más estable es usar el flujo de código de dispositivo (**`--use-device-code`**). Esto evita que el navegador de Windows falle al intentar redirigir el token al puerto interno del contenedor (`Connection aborted / RemoteDisconnected`):

```bash
az login --use-device-code
```

1. La terminal te mostrará un código temporal y una URL:
   ```text
   To sign in, use a web browser to open the page https://microsoft.com/devicelogin and enter the code XXXXXXXX to authenticate.
   ```
2. Abre en tu navegador de Windows **[https://microsoft.com/devicelogin](https://microsoft.com/devicelogin)**.
3. Pega el código de la terminal y selecciona tu cuenta de Azure (*Azure for Students* / cuenta institucional).
4. La terminal confirmará el inicio de sesión y listará tus suscripciones asociadas.

#### Seleccionar la Suscripción Activa

Si tu cuenta tiene más de una suscripción (por ejemplo, una personal y una de estudiante), lista tus suscripciones para ver los nombres e IDs disponibles:

```bash
az account list --output table
```

Selecciona la suscripción que vas a utilizar para el laboratorio:

```bash
az account set --subscription "NOMBRE_O_ID_DE_TU_SUSCRIPCION"
```

Para verificar cuál es la suscripción actualmente activa:

```bash
az account show --output table
```

---

### 3. Inicializar la Bóveda de Estado Remoto en Azure (`rg-terraform-state`)

Al igual que en el curso de Sistemas Operativos, el estado de Terraform (`upn-inventario.tfstate`) **se guarda en la nube de Azure** (`backend "azurerm"` en [`terraform/providers.tf`](./terraform/providers.tf)) dentro del Storage Account `sttfstateupninventario`. Esto permite que **cualquier desarrollador del equipo pueda levantar o actualizar el mismo Grupo de Recursos desde su propia máquina**.

Antes de ejecutar `terraform init` por primera vez (o después de haber destruido el laboratorio con `destroy-lab.sh`), ejecuta:

```bash
./scripts/init-remote-state.sh
```

*(Este script crea automáticamente en Azure el grupo `rg-terraform-state`, el Storage Account `sttfstateupninventario` y el contenedor `tfstate`).*

---

### 4. Configuración de Variables Locales (`terraform.tfvars`)

Copia el archivo de ejemplo `terraform.tfvars.example` como `terraform.tfvars`:

```bash
cp terraform/terraform.tfvars.example terraform/terraform.tfvars
```

En `terraform/terraform.tfvars` puedes controlar también la **condición opcional de carga única de la Base de Datos (`enable_sql_seed`)**:

```hcl
resource_group_name     = "rg-upn-inventario"
location                = "eastus"
static_web_app_location = "eastus2"
project_prefix          = "upninventario2026"
app_service_sku         = "B1"
enable_vnet_integration = true
sql_admin_username      = "sqladminupn"
sql_database_name       = "BD_INVENTARIO_UPN"
sql_sku_name            = "Basic"

# Condición opcional: Inicializar tablas, SPs y datos semilla automáticamente por única vez (true / false)
enable_sql_seed         = true
sql_script_path         = "../database/01_schema_and_seed.sql"

sql_admin_password      = "UpnInventarioCloud2026!"
```

* Si `enable_sql_seed = true`: Cuando Terraform termina de crear `BD_INVENTARIO_UPN`, ejecuta automáticamente [`scripts/seed-sql.sh`](./scripts/seed-sql.sh) una sola vez, cargando [`database/01_schema_and_seed.sql`](./database/01_schema_and_seed.sql) (las 6 tablas, los 11 *Stored Procedures* y los datos semilla) y cerrando el firewall inmediatamente después.
* Si `enable_sql_seed = false`: Terraform solo crea la base de datos vacía sin ejecutar el script SQL.

---

### 5. Ejecución de Comandos Terraform (Ciclo Completo)

```bash
# 1. Asegurar que la bóveda de estado remoto exista en Azure
./scripts/init-remote-state.sh

# 2. Inicializar proveedores y conectar con el Estado Remoto en Azure
terraform -chdir=terraform init

# 3. Validar formato y sintaxis
terraform -chdir=terraform fmt
terraform -chdir=terraform validate

# 4. Previsualizar y aplicar la infraestructura en Azure
terraform -chdir=terraform plan
terraform -chdir=terraform apply
```

---

## 🧹 Control de Costos y Scripts de Administración

En la carpeta [`scripts/`](./scripts/) cuentas con 6 utilidades:

| Script | Propósito |
| :--- | :--- |
| `./scripts/init-remote-state.sh` | Crea la bóveda del estado remoto (`rg-terraform-state` / `sttfstateupninventario`) en Azure |
| `./scripts/seed-sql.sh` | Ejecutado por Terraform cuando `enable_sql_seed = true` para cargar `01_schema_and_seed.sql` |
| `./scripts/get-cicd-secrets.sh` | Muestra los tokens y perfiles listos para configurar los pipelines de GitHub Actions |
| `./scripts/status-lab.sh` | Consulta el estado actual de todos los recursos desplegados en `rg-upn-inventario` |
| `./scripts/stop-lab.sh` / `start-lab.sh` | Detiene o enciende temporalmente el App Service del Backend |
| `./scripts/destroy-lab.sh` | Destruye el 100% de la infraestructura y elimina `rg-terraform-state` para **0 costos** |
