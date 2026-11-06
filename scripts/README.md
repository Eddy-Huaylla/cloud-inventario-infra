# Guía de Scripts Operativos (`scripts/`) — ¿Qué hacen y en qué momento se ejecutan?

Esta carpeta contiene los **scripts de automatización** que gestionan todo el ciclo de vida de la infraestructura en **Microsoft Azure**.

---

## ⚡ 0. Despliegue Completo en 1 Solo Comando (Recomendado)

```bash
az login --use-device-code
# (Si tienes varias suscripciones):
az account set --subscription "NOMBRE_O_ID"

./scripts/deploy-lab.sh          # Pide confirmación antes del apply
./scripts/deploy-lab.sh --yes    # Sin confirmación
```

**[`deploy-lab.sh`](./deploy-lab.sh)** orquesta automáticamente los pasos 1, 2 y 3 de la línea de tiempo:
1. Valida que hayas hecho `az login` y que exista `terraform/terraform.tfvars` (si no existe, lo crea desde el ejemplo y se detiene para que lo edites).
2. Ejecuta `init-remote-state.sh` (bóveda de estado remoto).
3. Ejecuta `terraform init` + `terraform apply` (que a su vez dispara `seed-sql.sh` si `enable_sql_seed = true`).
4. Ejecuta `get-cicd-secrets.sh` e imprime un resumen final con las URLs del Frontend, API, Swagger y SQL.

> Los scripts individuales siguen existiendo por si necesitas ejecutar un paso de forma aislada (ej. solo volver a ver los secretos).

---

## ⏱️ 1. Línea de Tiempo: ¿En qué momento se ejecuta cada script?

```mermaid
flowchart TD
    Deploy["🚀 ./scripts/deploy-lab.sh\n(1 solo comando)"]
    subgraph Orquestado["Pasos que ejecuta deploy-lab.sh"]
        Step1["1️⃣ init-remote-state.sh\nBóveda de estado remoto"]
        Step2["2️⃣ terraform init + apply"]
        Step2Auto["⚙️ seed-sql.sh\nAutomático si enable_sql_seed = true"]
        Step3["3️⃣ get-cicd-secrets.sh\nSecretos para GitHub Actions"]
        Step1 --> Step2
        Step2 --> Step2Auto
        Step2Auto --> Step3
    end
    Step4["4️⃣ USO DIARIO\nstatus-lab.sh / stop-lab.sh / start-lab.sh"]
    Step5["5️⃣ FIN DEL LABORATORIO\ndestroy-lab.sh - Deja 0 costo"]

    Deploy --> Step1
    Step3 --> Step4
    Step4 --> Step5
```

---

## 📋 2. Tabla Resumen Rápida

| Orden | Script | ¿Quién lo ejecuta? | ¿Cuándo se ejecuta? | ¿Con qué frecuencia? |
| :---: | :--- | :--- | :--- | :--- |
| **⚡** | **[`deploy-lab.sh`](./deploy-lab.sh)** | 👨‍💻 Desarrollador | Al **levantar** el laboratorio (orquesta los pasos 1, 2 y 3). | Cada vez que crees o actualices la infraestructura. |
| **1** | **[`init-remote-state.sh`](./init-remote-state.sh)** | 👨‍💻 Desarrollador | **Antes** de hacer `terraform init` por primera vez (o tras un `destroy-lab.sh`). | **1 sola vez** al crear el laboratorio. |
| **2** | **[`seed-sql.sh`](./seed-sql.sh)** | 🤖 **Terraform (Automático)** | **Durante** el `terraform apply` (justo cuando termina de crearse `BD_INVENTARIO_UPN`). | **Automático** (controlado por `enable_sql_seed = true` en `terraform.tfvars`). |
| **3** | **[`get-cicd-secrets.sh`](./get-cicd-secrets.sh)** | 👨‍💻 Desarrollador | **Inmediatamente después** del `terraform apply`. | **1 sola vez** para copiar los tokens a GitHub Actions. |
| **4** | **[`status-lab.sh`](./status-lab.sh)** | 👨‍💻 Desarrollador | **En cualquier momento** mientras el laboratorio esté desplegado. | Cada vez que quieras ver el estado o las URLs. |
| **5** | **[`stop-lab.sh`](./stop-lab.sh)** / **[`start-lab.sh`](./start-lab.sh)** | 👨‍💻 Desarrollador | **Durante el día** cuando pauses o retomes tus pruebas sin destruir la base de datos. | A demanda. |
| **6** | **[`destroy-lab.sh`](./destroy-lab.sh)** | 👨‍💻 Desarrollador | **Al terminar** tu práctica, clase o exposición. | Al cerrar el laboratorio para **costo $0.00**. |

---

## 🔍 3. Detalle Técnico de Cada Script (Paso a Paso)

### 1️⃣ [`init-remote-state.sh`](./init-remote-state.sh) — Inicializador de la Bóveda de Estado Remoto
* **¿Cuándo se ejecuta?** Es el **primer comando** que debes correr después de hacer `az login`, antes de ejecutar `terraform init`.
* **¿Por qué existe?** Terraform necesita que el Storage Account donde guardará el archivo `upn-inventario.tfstate` ya exista en Azure antes de poder conectarse a él.
* **¿Qué hace por dentro?**
  1. Crea en Azure el Grupo de Recursos `rg-terraform-state` (si no existe).
  2. Crea el Storage Account `sttfstateupninventario` (`Standard_LRS`).
  3. Crea el contenedor de blobs `tfstate` donde todos los desarrolladores del equipo compartirán el estado de Terraform.

---

### 2️⃣ [`seed-sql.sh`](./seed-sql.sh) — Inicializador de Tablas, Stored Procedures y Datos Semilla
* **¿Cuándo se ejecuta?** **No necesitas ejecutarlo manualmente.** Lo invoca automáticamente el bloque `terraform_data.sql_seed` ([`../terraform/database.tf`](../terraform/database.tf#L42-L64)) durante el `terraform apply` cuando `enable_sql_seed = true`.
* **¿Por qué existe?** Como la base de datos Azure SQL nace vacía y además está bloqueada a internet por seguridad (solo permite tráfico de la red interna `snet-backend`), este script automatiza la carga inicial sin dejar puertos abiertos.
* **¿Qué hace por dentro?**
  1. Detecta la IP pública actual de tu contenedor/PC (`api.ipify.org`).
  2. Abre una regla temporal de firewall en el servidor Azure SQL (`AllowTempTerraformSeed`) solo para tu IP.
  3. Ejecuta `sqlcmd` inyectando el archivo [`../database/01_schema_and_seed.sql`](../database/01_schema_and_seed.sql) (crea las **6 tablas**, los **11 procedimientos almacenados `usp_*`** y los **datos semilla**).
  4. **Borra inmediatamente la regla temporal de firewall** (`trap cleanup EXIT`) para que la base de datos vuelva a quedar 100% cerrada a la red interna.
* **¿Se puede ejecutar manualmente?** Sí, si algún día deseas reiniciar las tablas a su estado original sin recrear la infraestructura.

---

### 3️⃣ [`get-cicd-secrets.sh`](./get-cicd-secrets.sh) — Extractor de Secretos para Pipelines (GitHub Actions)
* **¿Cuándo se ejecuta?** Una vez que `terraform apply` terminó de crear los recursos en Azure.
* **¿Por qué existe?** Para que no tengas que entrar al Portal de Azure a buscar manualmente las llaves de despliegue para los pipelines de GitHub Actions del Frontend y del Backend.
* **¿Qué hace por dentro?**
  1. Lee los outputs de Terraform (`resource_group_name`, `backend_webapp_name`, `static_web_app_api_key`).
  2. Te muestra en pantalla el valor de **`AZURE_STATIC_WEB_APPS_API_TOKEN`** (para pegarlo en los *Secrets* de GitHub del repositorio Frontend `UPN-INVENTARIO2`).
  3. Descarga de Azure y te imprime en pantalla el XML completo de **`AZURE_WEBAPP_PUBLISH_PROFILE`** y el nombre **`AZURE_WEBAPP_NAME`** (para pegarlos en GitHub del repositorio Backend `UPN-INVENTARIO2-BACKEND`).

---

### 4️⃣ [`status-lab.sh`](./status-lab.sh) — Monitor de Estado del Laboratorio
* **¿Cuándo se ejecuta?** En cualquier momento en que quieras verificar qué recursos están activos en Azure o recordar las URLs desplegadas.
* **¿Qué hace por dentro?**
  1. Lista todos los recursos dentro de `rg-upn-inventario` (`VNet`, `SQL Server`, `SQL Database`, `Service Plan`, `App Service`, `Static Web App`).
  2. Muestra si el `App Service` del Backend está en estado `Running` o `Stopped` junto con su URL (`*.azurewebsites.net`).
  3. Muestra la URL pública del `Static Web App` del Frontend (`*.azurestaticapps.net`).

---

### 5️⃣ [`stop-lab.sh`](./stop-lab.sh) y [`start-lab.sh`](./start-lab.sh) — Pausa y Reanudación Rápida
* **¿Cuándo se ejecutan?** Cuando quieres apagar temporalmente la API del Backend (`stop-lab.sh`) y volver a prenderla más tarde (`start-lab.sh`) sin destruir la base de datos ni perder tus URLs.
* **¿Qué hacen por dentro?**
  * `stop-lab.sh`: Ejecuta `az webapp stop` sobre el App Service de `rg-upn-inventario`.
  * `start-lab.sh`: Ejecuta `az webapp start` sobre el App Service de `rg-upn-inventario`.

---

### 6️⃣ [`destroy-lab.sh`](./destroy-lab.sh) — Destrucción Total del Laboratorio ($0.00 de Costo)
* **¿Cuándo se ejecuta?** Cuando terminas tu sesión de pruebas, laboratorio o sustentación con el profesor y quieres asegurarte de que Azure **no te cobre absolutamente nada**.
* **¿Qué hace por dentro?**
  1. Muestra una advertencia de seguridad de 5 segundos por si deseas cancelar con `Ctrl + C`.
  2. Configura prioridad IPv4 para evitar cortes de red y ejecuta `terraform destroy -auto-approve` (con reintento automático en caso de microcortes).
  3. Una vez que Terraform confirma que eliminó toda la infraestructura (`rg-upn-inventario`), elimina también en segundo plano el grupo de la bóveda de estado (`rg-terraform-state`).
