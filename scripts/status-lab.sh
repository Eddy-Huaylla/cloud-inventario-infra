#!/usr/bin/env bash

# Script para consultar el ESTADO actual de todos los recursos del laboratorio en Azure
# Obtiene el nombre del Grupo de Recursos dinámicamente desde terraform.tfvars o variable de entorno RESOURCE_GROUP

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TFVARS_FILE="$SCRIPT_DIR/../terraform/terraform.tfvars"

if [ -n "$RESOURCE_GROUP" ]; then
  RG_NAME="$RESOURCE_GROUP"
elif [ -f "$TFVARS_FILE" ]; then
  RG_NAME=$(grep -E '^\s*resource_group_name\s*=' "$TFVARS_FILE" | sed -E 's/.*=\s*"([^"]+)".*/\1/')
fi

RESOURCE_GROUP="${RG_NAME:-rg-upn-inventario}"

echo "📊 Recursos desplegados en Azure ($RESOURCE_GROUP):"
echo "----------------------------------------------------------------------"
az resource list --resource-group "$RESOURCE_GROUP" --query "[].{Nombre:name, Tipo:type, Ubicacion:location}" -o table 2>/dev/null

if [ $? -ne 0 ]; then
  echo "⚠️ No se pudo consultar el estado. Asegúrate de haber ejecutado 'az login'."
  exit 1
fi

echo ""
echo "⚙️ Estado del Backend (Azure App Service):"
az webapp list --resource-group "$RESOURCE_GROUP" --query "[].{AppService:name, Estado:state, Hostname:defaultHostName}" -o table 2>/dev/null

echo ""
echo "⚡ Estado del Frontend (Azure Storage Static Website):"
ST_NAME=$(az storage account list --resource-group "$RESOURCE_GROUP" --query "[?contains(name, 'web')].name" -o tsv 2>/dev/null)
if [ -n "$ST_NAME" ]; then
  WEB_URL=$(az storage account show --name "$ST_NAME" --resource-group "$RESOURCE_GROUP" --query "primaryEndpoints.web" -o tsv 2>/dev/null)
  echo "Storage Account : $ST_NAME"
  echo "URL Pública Web : $WEB_URL"
else
  echo "No se encontró cuenta de almacenamiento web."
fi
