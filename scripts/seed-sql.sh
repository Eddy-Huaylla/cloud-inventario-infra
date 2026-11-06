#!/usr/bin/env bash

# Script ejecutado por Terraform (cuando enable_sql_seed = true) para inicializar por única vez
# las tablas, 11 Stored Procedures y datos semilla en Azure SQL Database.

set -e

RULE_NAME="AllowTempTerraformSeed"

echo "🗄️ Iniciando carga única de esquema y datos semilla en Azure SQL ($SQL_FQDN / $SQL_DB)..."

if [ ! -f "$SQL_SCRIPT" ]; then
  echo "❌ No se encontró el archivo SQL en: $SQL_SCRIPT"
  exit 1
fi

# 1. Verificar que sqlcmd esté disponible
SQLCMD_BIN=""
if command -v sqlcmd >/dev/null 2>&1; then
  SQLCMD_BIN="sqlcmd"
elif [ -x "/opt/mssql-tools18/bin/sqlcmd" ]; then
  SQLCMD_BIN="/opt/mssql-tools18/bin/sqlcmd"
elif [ -x "/opt/mssql-tools/bin/sqlcmd" ]; then
  SQLCMD_BIN="/opt/mssql-tools/bin/sqlcmd"
else
  echo "⚠️ 'sqlcmd' no está instalado en este entorno. Saltando carga automática (puedes ejecutar el script desde Query Editor en Azure)."
  exit 0
fi

# 2. Detectar IP pública actual y abrir firewall temporalmente en Azure SQL
PUBLIC_IP=$(curl -s https://api.ipify.org || curl -s https://ifconfig.me)
echo "🔓 Abriendo regla temporal de firewall ($RULE_NAME) para la IP $PUBLIC_IP..."

az sql server firewall-rule create \
  --resource-group "$RESOURCE_GROUP" \
  --server "$SQL_SERVER" \
  --name "$RULE_NAME" \
  --start-ip-address "$PUBLIC_IP" \
  --end-ip-address "$PUBLIC_IP" \
  --output none

# Garantizar que la regla temporal se elimine siempre al salir (incluso si ocurre un error)
cleanup() {
  echo "🔒 Cerrando regla temporal de firewall ($RULE_NAME) para mantener la BD 100% privada..."
  az sql server firewall-rule delete \
    --resource-group "$RESOURCE_GROUP" \
    --server "$SQL_SERVER" \
    --name "$RULE_NAME" \
    --output none 2>/dev/null || true
}
trap cleanup EXIT

echo "⏳ Esperando 10s a que Azure propague la regla de firewall..."
sleep 10

# 3. Ejecutar el script SQL contra BD_INVENTARIO_UPN
echo "🚀 Ejecutando $SQL_SCRIPT en $SQL_DB..."
"$SQLCMD_BIN" -C -S "tcp:${SQL_FQDN},1433" -d "$SQL_DB" -U "$SQL_USER" -P "$SQL_PASSWORD" -i "$SQL_SCRIPT"

echo "✅ ¡Base de datos '$SQL_DB' inicializada con éxito (6 tablas, 11 SPs y datos semilla)!"
