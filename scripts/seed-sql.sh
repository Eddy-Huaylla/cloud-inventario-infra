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

# 1. Verificar o instalar sqlcmd automáticamente
SQLCMD_BIN=""
if command -v sqlcmd >/dev/null 2>&1; then
  SQLCMD_BIN="sqlcmd"
elif [ -x "/opt/mssql-tools18/bin/sqlcmd" ]; then
  SQLCMD_BIN="/opt/mssql-tools18/bin/sqlcmd"
elif [ -x "/opt/mssql-tools/bin/sqlcmd" ]; then
  SQLCMD_BIN="/opt/mssql-tools/bin/sqlcmd"
elif [ -x "/tmp/sqlcmd" ]; then
  SQLCMD_BIN="/tmp/sqlcmd"
else
  echo "📥 'sqlcmd' no encontrado en el sistema. Descargando binario oficial autónomo (go-sqlcmd)..."
  ARCH=$(uname -m)
  SQLCMD_ARCH="amd64"
  if [ "$ARCH" = "aarch64" ] || [ "$ARCH" = "arm64" ]; then
    SQLCMD_ARCH="arm64"
  fi

  if curl -fsSL "https://github.com/microsoft/go-sqlcmd/releases/download/v1.8.2/sqlcmd-linux-${SQLCMD_ARCH}.tar.bz2" | tar -xj -C /tmp 2>/dev/null; then
    chmod +x /tmp/sqlcmd
    SQLCMD_BIN="/tmp/sqlcmd"
    echo "✅ 'sqlcmd' descargado exitosamente en /tmp/sqlcmd"
  else
    echo "❌ Error crítico: No se pudo descargar 'sqlcmd' y no está instalado en el sistema."
    exit 1
  fi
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
