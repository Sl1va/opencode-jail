#!/bin/bash
set -eu

EXTERNAL_GW_IP=$(getent ahostsv4 external-gateway | awk '{ print $1; exit }')
export EXTERNAL_GW_IP

PROVIDER_GW_IP=$(getent ahostsv4 provider-gateway | awk '{ print $1; exit }')
export PROVIDER_GW_IP

envsubst '$GATEWAY_ALLOWED_CIDR $EXTERNAL_GW_IP' </etc/proxychains.conf.in >${HOME}/proxychains/proxychains.conf
envsubst '$PROVIDER_GW_IP' <${HOME}/.config/opencode/opencode.json.in >${HOME}/.config/opencode/opencode.json

cp /home/opencode/proxychains/lib/libproxychains4.so{,.ready}

if [ "$#" -gt 0 ]; then
  exec "$@"
fi

exec sleep infinity
