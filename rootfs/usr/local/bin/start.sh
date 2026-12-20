#!/bin/sh
set -e
PORT="${PORT:-8080}"
DOMAIN="${RENDER_EXTERNAL_HOSTNAME:-localhost}"
if [ -z "$UUID" ]; then
  UUID=$(cat /proc/sys/kernel/random/uuid)
fi
if [ -z "$FEED_TOKEN" ]; then
  FEED_TOKEN=$(head -c 16 /dev/urandom | od -An -tx1 | tr -d ' \n')
fi
export UUID FEED_TOKEN
echo "FEED_PATH=/feed-${FEED_TOKEN}"
mkdir -p /tmp/lists /etc/app/feed /tmp/app
for f in /etc/app/seeds/*.yaml; do
  b=$(basename "$f")
  [ -f "/tmp/lists/$b" ] || cp "$f" "/tmp/lists/$b"
done
sed "s/<YOUR_UUID>/$UUID/g" /etc/app/core.yaml > /tmp/app/core.yaml
sed -e "s/<YOUR_FEED_TOKEN>/$FEED_TOKEN/g" -e "s/^:8080/:$PORT/" /etc/app/edge.conf > /tmp/app/edge.conf
LINKS=""
for cc in jp kr us ca vn th mx ar ae ec hu ua ru; do
  upper=$(echo "$cc" | tr 'a-z' 'A-Z')
  LINKS="${LINKS}vless://${UUID}@${DOMAIN}:443?encryption=none&security=tls&sni=${DOMAIN}&fp=chrome&type=ws&host=${DOMAIN}&path=%2Fch%2F${cc}#${upper}-Home
"
done
printf '%s' "$LINKS" | base64 | tr -d '\n' > /etc/app/feed/list.txt
/usr/local/bin/core -d /tmp -f /tmp/app/core.yaml &
/usr/local/bin/refresh &
exec /usr/local/bin/edge run --config /tmp/app/edge.conf --adapter caddyfile
