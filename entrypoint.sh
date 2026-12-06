#!/bin/sh
# Entrypoint: generate Xray config from env vars, then run Xray.
#   PORT : container listen port. Default 8080.
#   UUID : VLESS client UUID. MUST be set in the console (env var / Secret)
#          — never commit it to the repo.
#   UPSTREAM_PROXY_HOST / UPSTREAM_PROXY_PORT (optional): when both are set,
#          all outbound traffic goes through that HTTPS proxy (TLS to the
#          proxy, then CONNECT). Used to egress via URnetwork. The proxy
#          host contains the account token, so set it via console env vars
#          / Secrets — never commit it to the repo.
set -e

PORT="${PORT:-8080}"
UUID="${UUID:-${XRAY_UUID:-}}"
UPSTREAM_PROXY_HOST="${UPSTREAM_PROXY_HOST:-}"
UPSTREAM_PROXY_PORT="${UPSTREAM_PROXY_PORT:-}"

if [ -z "$UUID" ]; then
  echo "ERROR: UUID env var is not set." >&2
  exit 1
fi

if [ -n "$UPSTREAM_PROXY_HOST" ] && [ -n "$UPSTREAM_PROXY_PORT" ]; then
  OUTBOUND=$(cat <<OUTEOF
    {
      "protocol": "http",
      "tag": "via-upstream",
      "settings": { "address": "$UPSTREAM_PROXY_HOST", "port": $UPSTREAM_PROXY_PORT },
      "streamSettings": {
        "network": "tcp",
        "security": "tls",
        "tlsSettings": { "serverName": "$UPSTREAM_PROXY_HOST", "allowInsecure": false }
      }
    }
OUTEOF
)
else
  OUTBOUND='{ "protocol": "freedom", "tag": "direct" }'
fi

cat > /etc/xray/config.json <<EOF
{
  "log": { "loglevel": "warning" },
  "inbounds": [
    {
      "listen": "0.0.0.0",
      "port": $PORT,
      "protocol": "vless",
      "settings": {
        "clients": [ { "id": "$UUID" } ],
        "decryption": "none"
      },
      "streamSettings": {
        "network": "ws",
        "wsSettings": { "path": "/ray" }
      }
    }
  ],
  "outbounds": [ $OUTBOUND ]
}
EOF

exec /usr/bin/xray run -c /etc/xray/config.json
