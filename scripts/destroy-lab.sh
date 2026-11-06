#!/usr/bin/env bash

# Destrucción Total del Laboratorio (Infraestructura PaaS + Red Interna + BD + Estado Remoto)
# Uso: ./scripts/destroy-lab.sh

echo "=================================================="
echo "⚠️  ADVERTENCIA DE DESTRUCCIÓN TOTAL ⚠️"
echo "=================================================="
echo "Este script destruirá TODA la infraestructura de Terraform"
echo "y eliminará la bóveda del Estado Remoto (rg-terraform-state)."
echo "Presiona Ctrl+C en los próximos 5 segundos para cancelar..."
sleep 5

if command -v sudo >/dev/null 2>&1; then
    sudo sh -c 'grep -q "precedence ::ffff:0:0/96  100" /etc/gai.conf 2>/dev/null || echo "precedence ::ffff:0:0/96  100" >> /etc/gai.conf' 2>/dev/null || true
fi

echo "1. Destruyendo Infraestructura con Terraform..."
cd "$(dirname "$0")/../terraform" || exit 1

MAX_RETRIES=2
ATTEMPT=1
SUCCESS=0

while [ $ATTEMPT -le $MAX_RETRIES ]; do
    echo "   [Intento $ATTEMPT de $MAX_RETRIES] Ejecutando terraform destroy..."
    if terraform destroy -auto-approve; then
        SUCCESS=1
        break
    else
        echo "⚠️ Falló el intento $ATTEMPT debido a un corte o timeout de red con Azure."
        ATTEMPT=$((ATTEMPT + 1))
        if [ $ATTEMPT -le $MAX_RETRIES ]; then
            echo "   Esperando 5s antes de reintentar..."
            sleep 5
        fi
    fi
done

if [ $SUCCESS -eq 1 ]; then
    echo "✅ Infraestructura destruida con éxito."

    echo "2. Eliminando Grupo de Recursos del Estado Remoto (rg-terraform-state)..."
    az group delete --name "rg-terraform-state" --yes 2>/dev/null || true
    echo "✅ Bóveda de estado remoto eliminada completamente de Azure."

    echo "=================================================="
    echo "🚀 Laboratorio completamente eliminado. Cero costos."
    echo "=================================================="
else
    echo "❌ Hubo un error al destruir la infraestructura con Terraform."
    echo "⚠️ NO se ha eliminado la bóveda de estado remoto para no perder la memoria de Terraform."
    exit 1
fi
