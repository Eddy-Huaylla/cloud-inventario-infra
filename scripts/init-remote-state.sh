#!/usr/bin/env bash

# Script para inicializar la Bóveda del Estado Remoto de Terraform en Azure Blob Storage
# Crea el Grupo de Recursos 'rg-terraform-state', el Storage Account 'sttfstateupninventario' y el contenedor 'tfstate'

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TFVARS_FILE="$SCRIPT_DIR/../terraform/terraform.tfvars"

STATE_RG="rg-terraform-state"
STATE_STORAGE="sttfstateupninventario"
STATE_CONTAINER="tfstate"

# Extrae la región configurada en terraform.tfvars si existe, de lo contrario usa northcentralus
if [ -n "$LOCATION" ]; then
  TARGET_LOCATION="$LOCATION"
elif [ -f "$TFVARS_FILE" ] && grep -qE '^\s*location\s*=' "$TFVARS_FILE"; then
  TARGET_LOCATION=$(grep -E '^\s*location\s*=' "$TFVARS_FILE" | head -n1 | sed -E 's/.*=\s*"([^"]+)".*/\1/')
else
  TARGET_LOCATION="northcentralus"
fi

LOCATION="$TARGET_LOCATION"

echo "📦 Verificando Bóveda de Estado Remoto en Azure ($STATE_RG / $STATE_STORAGE en región '$LOCATION')..."

# 1. Crear Grupo de Recursos para el Estado si no existe
az group create --name "$STATE_RG" --location "$LOCATION" --output none

# 2. Crear Storage Account si no existe
if ! az storage account show --name "$STATE_STORAGE" --resource-group "$STATE_RG" >/dev/null 2>&1; then
  echo "⚙️ Creando Storage Account '$STATE_STORAGE' en '$LOCATION'..."
  az storage account create \
    --name "$STATE_STORAGE" \
    --resource-group "$STATE_RG" \
    --location "$LOCATION" \
    --sku Standard_LRS \
    --encryption-services blob \
    --output none
fi

# 3. Obtener llave del Storage Account y crear el contenedor 'tfstate'
ACCOUNT_KEY=$(az storage account keys list --resource-group "$STATE_RG" --account-name "$STATE_STORAGE" --query '[0].value' -o tsv)

az storage container create \
  --name "$STATE_CONTAINER" \
  --account-name "$STATE_STORAGE" \
  --account-key "$ACCOUNT_KEY" \
  --output none

echo "✅ ¡Bóveda de Estado Remoto lista en Azure!"
echo "👉 Ahora puedes ejecutar: terraform -chdir=terraform init"
