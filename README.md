# Infraestructura Cloud en Azure — Sistema de Inventario UPN

![Terraform](https://img.shields.io/badge/IaC-Terraform-purple)
![Azure](https://img.shields.io/badge/Cloud-Microsoft%20Azure-blue)
![DotNet](https://img.shields.io/badge/Backend-.NET%208%20Web%20API-512BD4)
![Flutter](https://img.shields.io/badge/Frontend-Flutter%20Web-02569B)
![Docker](https://img.shields.io/badge/DevContainer-Docker-cyan)

Este repositorio contiene la **Infraestructura como Código (IaC)** centralizada en **Terraform**, los scripts de automatización y las guías operativas para el despliegue del **Sistema de Inventario UPN** (**Frontend Flutter Web + Backend .NET 8 + Azure SQL Database**) sobre **Microsoft Azure**.

---

## 🏛️ Arquitectura del Sistema en Azure

El proyecto despliega un único **Grupo de Recursos (`rg-upn-inventario`)** que integra servicios **PaaS** y una **Red Virtual Privada (`10.0.0.0/16`)** para aislar la base de datos:

```mermaid
flowchart LR
    subgraph Clientes["👥 Usuarios"]
        Browser["🌐 Navegador Web\nChrome / Edge"]
        Mobile["📱 App Android\n.apk"]
    end

    subgraph RG["📦 Resource Group: rg-upn-inventario"]
        SWA["⚡ Azure Static Web App\nFrontend Flutter Web\nPlan Free - HTTPS"]
        API["⚙️ Azure App Service\nBackend .NET 8 API\nPlan B1 Linux"]
        subgraph VNet["🔒 Azure Virtual Network: 10.0.0.0/16"]
            Subnet["Subred: snet-backend\n10.0.1.0/24\nService Endpoint Microsoft.Sql"]
            API --- Subnet
        end
        Subnet ==>|"Tráfico 100% Interno - Puerto 1433"| SQL[("🗄️ Azure SQL Database\nBD_INVENTARIO_UPN")]
    end

    Browser -->|"1. Carga Web - HTTPS 443"| SWA
    Browser -->|"2. Consume API - HTTPS 443"| API
    Mobile -->|"Consume API - HTTPS 443"| API
```

| Recurso en Azure | archivo Terraform | Plan / SKU | Función Principal |
| :--- | :--- | :--- | :--- |
| **Red Virtual (`VNet`)** | [`terraform/network.tf`](./terraform/network.tf) | Gratis | Subred `snet-backend` (`10.0.1.0/24`) con Service Endpoint `Microsoft.Sql` |
| **Azure SQL Database** | [`terraform/database.tf`](./terraform/database.tf) | `Basic` / Serverless | Base de datos `BD_INVENTARIO_UPN` (6 tablas + 11 *Stored Procedures*) |
| **Azure App Service** | [`terraform/backend_app.tf`](./terraform/backend_app.tf) | `B1` Linux (`.NET 8`) | Publica la API REST y Swagger con `CadenaSQL` inyectada automáticamente |
| **Azure Static Web App** | [`terraform/frontend_web.tf`](./terraform/frontend_web.tf) | `Free` ($0/mes) | Aloja el Frontend Flutter Web (`build/web`) con HTTPS para el micrófono |

---

## 📚 Documentación del Proyecto

| Documento | Descripción |
| :--- | :--- |
| 🚀 **[DEVELOPMENT.md](./DEVELOPMENT.md)** | Guía de desarrollo: Requisitos, uso del Dev Container, `az login`, configuración de `terraform.tfvars` y ciclo de comandos Terraform. |
| 📖 **[RUNBOOK.md](./RUNBOOK.md)** | Manual de operaciones: Carga automática de SQL en Azure, conexión de pipelines CI/CD (`GitHub Actions`) y plan de pruebas. |
| 📜 **[scripts/README.md](./scripts/README.md)** | **Guía de Scripts:** Qué hace exactamente cada uno de los 6 scripts en `scripts/` y en qué momento del ciclo de vida se ejecutan. |
| 🧩 **[docs/Anatomia_Azure.md](./docs/Anatomia_Azure.md)** | Explicación detallada de cada recurso creado en el Portal de Azure y su análisis de costos. |
| 📊 **[terraform/README.md](./terraform/README.md)** | Especificación técnica de variables de entrada (`Inputs`) y salidas (`Outputs`) de Terraform. |

---

## ⚡ Inicio Rápido (Quick Start)

1. Abre este repositorio en el **Dev Container** (*Reopen in Container*).
2. Autentícate en Microsoft Azure (usando device code para evitar desconexiones en contenedores/WSL2):
   ```bash
   az login --use-device-code
   ```
   *(Si tienes varias suscripciones, selecciona la activa con `az account set --subscription "NOMBRE_O_ID"`).*
> ⚡ **Atajo:** Los pasos 3 y 4 se pueden ejecutar en un solo comando con `./scripts/deploy-lab.sh` (bóveda remota + `terraform apply` + carga SQL + secretos CI/CD). Ver [`scripts/README.md`](./scripts/README.md).

3. Inicializa la bóveda de **Estado Remoto en Azure (`rg-terraform-state`)** y crea tu archivo `terraform.tfvars`:
   ```bash
   ./scripts/init-remote-state.sh
   cp terraform/terraform.tfvars.example terraform/terraform.tfvars
   ```
4. Despliega toda la infraestructura (incluyendo la carga automática opcional de `01_schema_and_seed.sql` en Azure SQL):
   ```bash
   # Opción A (Entrando a terraform/):
   cd terraform
   terraform init
   terraform apply

   # Opción B (Desde la raíz del proyecto):
   terraform -chdir=terraform init
   terraform -chdir=terraform apply
   ```
5. Al finalizar tus pruebas o exposición, destruye todos los recursos para asegurar **$0.00 de costo**:
   ```bash
   ./scripts/destroy-lab.sh
   ```
