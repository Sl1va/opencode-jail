#!/bin/sh
set -eu

if [ ! -f /etc/ssl/certs/ca-certificates.crt ]; then
    apk add --no-cache ca-certificates
fi

if [ -d /trusted-certs ]; then
    mkdir -p /usr/local/share/ca-certificates
    added=0
    for cert in /trusted-certs/*.crt /trusted-certs/*.pem; do
        [ -f "$cert" ] || continue
        cp "$cert" "/usr/local/share/ca-certificates/$(basename "${cert%.*}").crt"
        added=1
    done
    if [ "$added" -eq 1 ]; then
        update-ca-certificates
    fi
fi

envsubst '$API_SCHEME $API_HOST $API_PATH $API_PORT $API_TOKEN $GATEWAY_ALLOWED_CIDR' \
    < /etc/nginx/nginx.conf.template \
    > /etc/nginx/nginx.conf

exec nginx -g 'daemon off;'
