#!/bin/bash
set -euo pipefail

# Pre-seed Paper 26.3 and patched server libraries into /data on first run
if [ ! -s /data/paper.jar ]; then
  echo "[standalone] Seeding Paper 26.3 into /data..."
  cp -a /opt/paper/paper.jar /data/paper.jar
  for dir in cache libraries versions; do
    if [ -d "/opt/paper/$dir" ] && [ ! -e "/data/$dir" ]; then
      cp -a "/opt/paper/$dir" "/data/$dir"
    fi
  done
fi

# Start built-in resource pack HTTP server unless disabled
if [ "${RESOURCE_PACK_SERVER_ENABLED:-true}" = "true" ]; then
  python3 /usr/local/bin/resourcepack_server.py &
fi

# Convenience: allow setting RESOURCE_PACK_HOST=<ip-or-domain> instead of full URL
if [ -z "${RESOURCE_PACK:-}" ] && [ -n "${RESOURCE_PACK_HOST:-}" ]; then
  export RESOURCE_PACK="http://${RESOURCE_PACK_HOST}:${RESOURCE_PACK_PORT:-8081}/resourcepack.zip"
elif [ -z "${RESOURCE_PACK:-}" ]; then
  export RESOURCE_PACK="http://localhost:${RESOURCE_PACK_PORT:-8081}/resourcepack.zip"
fi

# Leave SEED unset when empty so Minecraft generates a random world seed
if [ -z "${SEED:-}" ]; then
  unset SEED
fi

exec /image/scripts/start "$@"
