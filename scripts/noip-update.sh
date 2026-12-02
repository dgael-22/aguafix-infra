#!/bin/bash
# Actualiza el hostname de No-IP con la IP pública actual de la EC2.
# Lee NOIP_USERNAME, NOIP_PASSWORD y NOIP_HOSTNAME de /etc/aguafix/noip.env
# Documentación del protocolo: https://www.noip.com/integrate/request
set -uo pipefail

# shellcheck disable=SC1091
source /etc/aguafix/noip.env

log() {
  echo "[noip] $*"
  logger -t noip-update "$*" 2>/dev/null || true
}

# IP pública desde el servicio de metadatos (IMDSv2)
get_public_ip() {
  local token
  token=$(curl -fsS --max-time 5 -X PUT "http://169.254.169.254/latest/api/token" \
    -H "X-aws-ec2-metadata-token-ttl-seconds: 300") || return 1
  curl -fsS --max-time 5 -H "X-aws-ec2-metadata-token: $token" \
    "http://169.254.169.254/latest/meta-data/public-ipv4"
}

IP=""
for attempt in $(seq 1 12); do
  IP=$(get_public_ip) && [ -n "$IP" ] && break
  log "Todavía no hay IP pública (intento $attempt/12)"
  sleep 10
done

if [ -z "$IP" ]; then
  log "No se pudo obtener la IP pública"
  exit 1
fi

for attempt in $(seq 1 5); do
  RESPONSE=$(curl -sS --max-time 30 \
    -u "$NOIP_USERNAME:$NOIP_PASSWORD" \
    -A "AguaFix-EC2-Updater/1.0" \
    "https://dynupdate.no-ip.com/nic/update?hostname=$NOIP_HOSTNAME&myip=$IP") || RESPONSE="error-de-red"

  case "$RESPONSE" in
    good*|nochg*)
      log "Hostname actualizado a $IP ($RESPONSE)"
      exit 0
      ;;
    nohost*|badauth*|badagent*|'!donator'*|abuse*)
      # Errores que no se arreglan reintentando: revisar usuario, contraseña o hostname
      log "No-IP rechazó la actualización: $RESPONSE"
      exit 1
      ;;
    *)
      log "Respuesta '$RESPONSE' (intento $attempt/5); se reintenta"
      sleep $((attempt * 30))
      ;;
  esac
done

log "No se pudo actualizar No-IP después de 5 intentos"
exit 1
