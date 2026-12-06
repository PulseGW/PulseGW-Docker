#!/bin/sh
# Seed shared config volume then exec pulsegw.
# Works with both full Dockerfiles (entrypoint+seed) and bare binary images.
set -eu

ROLE="${1:?role required (control|data)}"
CONFIG_PATH="${PULSEGW_CONFIG:-/etc/pulsegw/gateway.yaml}"
SEED_PATH="${PULSEGW_CONFIG_SEED:-/seed/gateway.yaml}"

mkdir -p "$(dirname "$CONFIG_PATH")"

if [ ! -s "$CONFIG_PATH" ]; then
  if [ ! -f "$SEED_PATH" ]; then
    echo "enterprise-entrypoint: missing seed $SEED_PATH" >&2
    exit 1
  fi
  cp "$SEED_PATH" "$CONFIG_PATH"
  echo "enterprise-entrypoint: seeded $CONFIG_PATH from $SEED_PATH"
fi

# Wait for a sibling to seed the shared volume (data plane).
i=0
while [ ! -s "$CONFIG_PATH" ]; do
  i=$((i + 1))
  if [ "$i" -gt 60 ]; then
    echo "enterprise-entrypoint: timed out waiting for $CONFIG_PATH" >&2
    exit 1
  fi
  sleep 1
done

case "$ROLE" in
  control)
    exec /usr/local/bin/pulsegw \
      --role control \
      --config "$CONFIG_PATH" \
      --config-watch-secs 0
    ;;
  data)
    exec /usr/local/bin/pulsegw \
      --role data \
      --config "$CONFIG_PATH" \
      --config-watch-secs "${PULSEGW_CONFIG_WATCH_SECS:-2}"
    ;;
  *)
    echo "enterprise-entrypoint: unknown role $ROLE" >&2
    exit 1
    ;;
esac
