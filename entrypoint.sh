#!/bin/bash
set -eu

EXTERNAL_GW_IP=$(getent ahostsv4 external-gateway | awk '{ print $1; exit }')
export EXTERNAL_GW_IP

envsubst '$EXTERNAL_GW_IP' </etc/proxychains.conf.in >/home/opencode/proxychains/proxychains.conf

cp /home/opencode/proxychains/lib/libproxychains4.so{,.ready}

if [ "$#" -gt 0 ]; then
  exec "$@"
fi

exec sleep infinity
