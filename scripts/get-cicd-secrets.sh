#!/usr/bin/env bash

# Script para obtener los Secretos de Despliegue (CI/CD GitHub Actions) del Backend y Frontend
# Uso: ./scripts/get-cicd-secrets.sh

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR/../terraform" || exit 1

RG_NAME=$(terraform output -raw resource_group_name 2>/dev/null)
WEBAPP_NAME=$(terraform output -raw backend_webapp_name 2>/dev/null)
BACKEND_API_URL=$(terraform output -raw backend_api_url 2>/dev/null)
ST_WEB_NAME=$(terraform output -raw frontend_storage_account_name 2>/dev/null)

if [ -z "$RG_NAME" ] || [ -z "$WEBAPP_NAME" ]; then
  echo "⚠️ Asegúrate de haber ejecutado 'terraform apply' primero."
  exit 1
fi

echo "========================================================================"
echo "🔑 1. PARÁMETROS PARA EL REPOSITORIO FRONTEND (UPN-INVENTARIO2)"
echo "   En GitHub -> Settings -> Secrets and variables -> Actions:"
echo "========================================================================"
echo "• Variable Name : BACKEND_API_URL"
echo "• Variable Value: $BACKEND_API_URL"
echo ""
echo "• Variable Name : AZURE_STORAGE_ACCOUNT"
echo "• Variable Value: $ST_WEB_NAME"
echo ""
echo "• Secret Name   : AZURE_STORAGE_CONNECTION_STRING"
echo "• Secret Value  : (Copia toda la cadena de conexión de abajo)"
echo "------------------------------------------------------------------------"
az storage account show-connection-string \
  --resource-group "$RG_NAME" \
  --name "$ST_WEB_NAME" \
  --query connectionString \
  -o tsv 2>/dev/null || echo "⚠️ Inicia sesión con 'az login' para obtener la cadena automáticamente."
echo ""

echo "========================================================================"
echo "🔑 2. SECRETOS PARA EL REPOSITORIO BACKEND (UPN-INVENTARIO2-BACKEND)"
echo "   En GitHub -> Settings -> Secrets and variables -> Actions:"
echo "========================================================================"
echo "• Variable Name : AZURE_WEBAPP_NAME"
echo "• Variable Value: $WEBAPP_NAME"
echo ""
echo "• Secret Name   : AZURE_WEBAPP_PUBLISH_PROFILE"
echo "• Secret Value  : (Copia todo el bloque XML de abajo)"
echo "------------------------------------------------------------------------"
az webapp deployment list-publishing-profiles \
  --resource-group "$RG_NAME" \
  --name "$WEBAPP_NAME" \
  --xml
echo ""
echo "========================================================================"
