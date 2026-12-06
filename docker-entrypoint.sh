#!/bin/sh
set -eu

CONFIG_PATH="${PULSEGW_CONFIG:-/etc/pulsegw/gateway.yaml}"
SEED_PATH="${PULSEGW_CONFIG_SEED:-/usr/share/pulsegw/gateway.yaml.seed}"

# Named volume mounts often start empty — seed once from the image copy.
if [ ! -s "$CONFIG_PATH" ] && [ -f "$SEED_PATH" ]; then
  mkdir -p "$(dirname "$CONFIG_PATH")"
  cp "$SEED_PATH" "$CONFIG_PATH"
fi

exec /usr/local/bin/pulsegw "$@"
