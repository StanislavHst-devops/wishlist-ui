#!/bin/sh
set -eu

: "${API_BASE:?Set API_BASE to the API URL}"
PORT="${PORT:-10000}"
export PORT

envsubst '${API_BASE}' < /opt/ui/config.js.template > /tmp/config.js
mv /tmp/config.js /usr/share/nginx/html/config.js
envsubst '${PORT}' < /opt/ui/nginx.conf.template > /etc/nginx/conf.d/default.conf
exec nginx -g 'daemon off;'
