#!/bin/sh
# Vexlo entrypoint: generate Xray config from env vars, then run Xray.
#   PORT : port the container listens on (Vexlo routes its HTTPS edge to the
#          "exposed port" confirmed at deploy time). Default 8080.
#   UUID : VLESS client UUID. MUST be set in the Vexlo console
#          (Project > Environment Variables) — never commit it to the repo.
set -e

PORT="${PORT:-8080}"
UUID="${UUID:-${XRAY_UUID:-}}"

if [ -z "$UUID" ]; then
  echo "ERROR: UUID env var is not set. Set UUID in the Vexlo console (Project > Environment Variables)." >&2
  exit 1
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
  "outbounds": [ { "protocol": "freedom", "tag": "direct" } ]
}
EOF

exec /usr/bin/xray run -c /etc/xray/config.json
