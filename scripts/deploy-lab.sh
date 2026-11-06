#!/usr/bin/env bash

# Despliegue Completo del Laboratorio en 1 solo comando
# Ejecuta en orden:
#   1. init-remote-state.sh  -> Crea/verifica la bóveda de estado remoto en Azure (rg-terraform-state)
#   2. terraform init/apply  -> Crea toda la infraestructura (VNet, SQL, App Service, Static Web App)
#      2.1 seed-sql.sh       -> (Automático dentro del apply si enable_sql_seed = true)
#   3. get-cicd-secrets.sh   -> Muestra los secretos para configurar GitHub Actions
#
# Uso:
#   ./scripts/deploy-lab.sh            # Pide confirmación antes del apply
#   ./scripts/deploy-lab.sh --yes      # Sin confirmación (auto-approve)

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TF_DIR="$SCRIPT_DIR/../terraform"
TFVARS_FILE="$TF_DIR/terraform.tfvars"

AUTO_APPROVE=""
if [ "$1" = "--yes" ] || [ "$1" = "-y" ]; then
  AUTO_APPROVE="-auto-approve"
fi

echo "=================================================="
echo "🚀 DESPLIEGUE COMPLETO DEL LABORATORIO UPN INVENTARIO"
echo "=================================================="

# 0. Validaciones previas
if ! az account show >/dev/null 2>&1; then
  echo "❌ No has iniciado sesión en Azure."
  echo "👉 Ejecuta: az login --use-device-code"
  echo "👉 Si tienes varias suscripciones, selecciona la activa con: az account set --subscription \"NOMBRE_O_ID\""
  exit 1
fi

ACTIVE_SUB=$(az account show --query "{Name:name, Id:id}" -o tsv 2>/dev/null)
echo "📋 Suscripción activa de Azure: $ACTIVE_SUB"

if [ ! -f "$TFVARS_FILE" ]; then
  cp "$TF_DIR/terraform.tfvars.example" "$TFVARS_FILE"
  echo "⚠️ No existía terraform/terraform.tfvars. Se creó a partir del ejemplo."
  echo "👉 Edita terraform/terraform.tfvars (project_prefix y sql_admin_password) y vuelve a ejecutar este script."
  exit 1
fi

# Prioridad IPv4 para evitar timeouts con Azure dentro de Docker
if command -v sudo >/dev/null 2>&1; then
  sudo sh -c 'grep -q "precedence ::ffff:0:0/96  100" /etc/gai.conf 2>/dev/null || echo "precedence ::ffff:0:0/96  100" >> /etc/gai.conf' 2>/dev/null || true
fi

# 1. Bóveda de Estado Remoto
echo ""
echo "──────────────────────────────────────────────────"
echo "1️⃣  [Paso 1/3] Verificando bóveda de estado remoto..."
echo "──────────────────────────────────────────────────"
bash "$SCRIPT_DIR/init-remote-state.sh"

# 2. Terraform init + apply (incluye seed-sql.sh automático)
echo ""
echo "──────────────────────────────────────────────────"
echo "2️⃣  [Paso 2/3] Desplegando infraestructura con Terraform..."
echo "    (Si enable_sql_seed = true, se ejecutará seed-sql.sh automáticamente)"
echo "──────────────────────────────────────────────────"
terraform -chdir="$TF_DIR" init -input=false
terraform -chdir="$TF_DIR" apply $AUTO_APPROVE

# 3. Secretos para CI/CD
echo ""
echo "──────────────────────────────────────────────────"
echo "3️⃣  [Paso 3/3] Secretos para los pipelines de GitHub Actions..."
echo "──────────────────────────────────────────────────"
bash "$SCRIPT_DIR/get-cicd-secrets.sh"

# Resumen final
echo ""
echo "=================================================="
echo "✅ ¡LABORATORIO DESPLEGADO CON ÉXITO!"
echo "=================================================="
echo "🌐 Frontend (Web) : $(terraform -chdir="$TF_DIR" output -raw frontend_web_url)"
echo "⚙️  API Backend    : $(terraform -chdir="$TF_DIR" output -raw backend_api_url)"
echo "📖 Swagger UI     : $(terraform -chdir="$TF_DIR" output -raw backend_swagger_url)"
echo "🗄️  SQL Server     : $(terraform -chdir="$TF_DIR" output -raw sql_server_fqdn)"
echo ""
echo "👉 Siguiente paso: publica el Backend (.NET 8) y Frontend (Flutter Web) con los scripts o GitHub Actions."
echo "🧹 Al terminar: ./scripts/destroy-lab.sh"
