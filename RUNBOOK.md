# Manual de Operaciones, Pipelines CI/CD y Pruebas (`RUNBOOK.md`)

Este manual detalla cómo funciona la automatización post-despliegue: la **inicialización automática opcional de SQL Server desde Terraform**, la configuración de los **Pipelines de Despliegue Continuo (CI/CD con GitHub Actions)** para Backend y Frontend, y el plan de validación.

---

## ⚡ Control Rápido del Laboratorio (1 solo comando)

> 📖 **¿Quieres ver el detalle paso a paso de cada script y su línea de tiempo?** Revisa la **[Guía Detallada de Scripts (`scripts/README.md`)](./scripts/README.md)**.

```bash
# ⚡ TODO EN UNO: bóveda remota + terraform apply + seed SQL + secretos CI/CD
./scripts/deploy-lab.sh

# --- O paso a paso ---
# 1. Inicializar bóveda de estado remoto en Azure (antes del primer terraform init)
./scripts/init-remote-state.sh

# 2. Consultar el estado de todos los recursos en Azure
./scripts/status-lab.sh

# 3. Obtener los secretos listos para los pipelines de GitHub Actions (Backend y Frontend)
./scripts/get-cicd-secrets.sh

# 4. Detener / Iniciar temporalmente el App Service
./scripts/stop-lab.sh
./scripts/start-lab.sh

# 5. Destruir toda la infraestructura + bóveda de estado al terminar (0 costos)
./scripts/destroy-lab.sh
```

---

## 🗄️ 1. Carga Única Condicional de la Base de Datos (`enable_sql_seed`)

El proyecto incluye una copia lista para Azure SQL del esquema, procedimientos almacenados y datos semilla en [`database/01_schema_and_seed.sql`](./database/01_schema_and_seed.sql) (también puedes apuntar `sql_script_path` en `terraform.tfvars` hacia `../../UPN-INVENTARIO2-BACKEND/database/01_schema_and_seed.sql`).

### ¿Cómo funciona automáticamente desde Terraform?
Cuando en tu `terraform.tfvars` tienes:
```hcl
enable_sql_seed = true
sql_script_path = "../database/01_schema_and_seed.sql"
```
Durante el `terraform apply`, el recurso `terraform_data.sql_seed` ([`terraform/database.tf`](./terraform/database.tf#L42-L64)) ejecuta automáticamente [`scripts/seed-sql.sh`](./scripts/seed-sql.sh) **por única vez** cuando se crea la base de datos:
1. Detecta tu IP pública actual y abre una regla temporal en el firewall de Azure SQL (`AllowTempTerraformSeed`).
2. Ejecuta `sqlcmd` inyectando las **6 tablas**, los **11 *Stored Procedures*** y los **datos semilla** en `BD_INVENTARIO_UPN`.
3. **Elimina inmediatamente la regla temporal de firewall** (`trap cleanup EXIT`), dejando la base de datos nuevamente cerrada y accesible solo desde la red interna `snet-backend` del App Service.

*(Si en algún despliegue no deseas que se ejecute la semilla, basta con cambiar `enable_sql_seed = false` en `terraform.tfvars`).*

---

## 🚀 2. Pipelines de Despliegue Automático (GitHub Actions CI/CD)

Para no subir manualmente ni el Backend ni el Frontend, ambos repositorios ya cuentan con su propio pipeline de **GitHub Actions** que compila y despliega automáticamente en cada `git push` a la rama `main`:

* **Pipeline del Backend (`.NET 8` → `Azure App Service`):**
  [`UPN-INVENTARIO2-BACKEND/.github/workflows/deploy-azure.yml`](../UPN-INVENTARIO2-BACKEND/.github/workflows/deploy-azure.yml)
* **Pipeline del Frontend (`Flutter Web` → `Azure Static Web App`):**
  [`UPN-INVENTARIO2/.github/workflows/deploy-azure.yml`](../UPN-INVENTARIO2/.github/workflows/deploy-azure.yml)

### Cómo conectar los Pipelines en 1 minuto tras `terraform apply`

Ejecuta desde este repositorio:

```bash
./scripts/get-cicd-secrets.sh
```

El script te imprimirá en pantalla los valores exactos para configurar en GitHub:

1. **En el repositorio GitHub del Frontend (`UPN-INVENTARIO2`):**
   * Ve a **Settings → Secrets and variables → Actions → New repository secret**:
     * **Name:** `AZURE_STATIC_WEB_APPS_API_TOKEN`
     * **Value:** *(Pega el token que te imprimió el script)*
2. **En el repositorio GitHub del Backend (`UPN-INVENTARIO2-BACKEND`):**
   * En la pestaña **Variables → New repository variable**:
     * **Name:** `AZURE_WEBAPP_NAME`
     * **Value:** `api-<tu_project_prefix>`
   * En la pestaña **Secrets → New repository secret**:
     * **Name:** `AZURE_WEBAPP_PUBLISH_PROFILE`
     * **Value:** *(Pega el bloque XML que te imprimió el script)*

¡Listo! A partir de ese momento, cada `git push` en el repositorio del Backend o del Frontend compilará y actualizará Azure automáticamente sin intervención manual.

---

## 🧪 3. Plan de Pruebas y Validación Funcional

1. **Prueba de Documentación Backend (`Swagger`):**
   * Ingresa a la URL devuelta en `backend_swagger_url` (`https://api-....azurewebsites.net/swagger`) y ejecuta `GET /api/Producto/ListarProducto` verificando que devuelva `200 OK` con los productos semilla cargados por `seed-sql.sh`.
2. **Prueba de Inicio de Sesión en el Frontend Web:**
   * Abre `frontend_web_url` (`https://swa-....azurestaticapps.net`) en Google Chrome o Microsoft Edge.
   * Inicia sesión con el usuario **`EHUAYLLA`** (o **`BGALVAN`**) y contraseña **`123456`**.
3. **Prueba de Reconocimiento de Voz sobre HTTPS:**
   * Entra a la vista **Buscar** o **Ingreso**, presiona el ícono del micrófono y dicta *"Paracetamol"* o *"10 Paracetamol"*.
