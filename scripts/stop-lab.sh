#!/usr/bin/env bash

# Script para DETENER temporalmente el App Service del Backend en Azure
# Obtiene el nombre del Grupo de Recursos dinámicamente desde terraform.tfvars o variable de entorno RESOURCE_GROUP

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TFVARS_FILE="$SCRIPT_DIR/../terraform/terraform.tfvars"

if [ -n "$RESOURCE_GROUP" ]; then
  RG_NAME="$RESOURCE_GROUP"
elif [ -f "$TFVARS_FILE" ]; then
  RG_NAME=$(grep -E '^\s*resource_group_name\s*=' "$TFVARS_FILE" | sed -E 's/.*=\s*"([^"]+)".*/\1/')
fi

RESOURCE_GROUP="${RG_NAME:-rg-upn-inventario}"

echo "⏹️ Deteniendo el Azure App Service en el Grupo de Recursos: $RESOURCE_GROUP..."

WEBAPP_NAME=$(az webapp list --resource-group "$RESOURCE_GROUP" --query "[0].name" -o tsv 2>/dev/null)

if [ -z "$WEBAPP_NAME" ]; then
  echo "⚠️ No se encontró ningún App Service en el Grupo de Recursos '$RESOURCE_GROUP'."
  exit 1
fi

az webapp stop --resource-group "$RESOURCE_GROUP" --name "$WEBAPP_NAME"

echo "✅ ¡El App Service '$WEBAPP_NAME' ha sido detenido!"
echo "💡 Nota: Si deseas eliminar el 100% de los recursos para 0 consumo total, ejecuta ./scripts/destroy-lab.sh"
