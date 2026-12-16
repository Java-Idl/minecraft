FROM alpine:3.21

RUN apk add --no-cache ca-certificates curl jq unzip

RUN tr -d '\r' <<'EOF' > /usr/local/bin/bootstrap.sh
#!/bin/sh
set -eu

JAR_PATH="/data/paper.jar"
TMP_PATH="/data/paper.jar.tmp"
API_BASE="https://fill.papermc.io/v3/projects/paper"
USER_AGENT="paper-bootstrap/1.0"
MC_VERSION="${MC_VERSION:-latest}"
PROXY_URL="${PROXY_URL:-}"
FORCE_DOWNLOAD="${FORCE_DOWNLOAD:-false}"

curl_req() {
  if [ -n "$PROXY_URL" ]; then
    curl -fsSL -A "$USER_AGENT" --retry 5 --retry-delay 2 --connect-timeout 15 --proxy "$PROXY_URL" "$@"
  else
    curl -fsSL -A "$USER_AGENT" --retry 5 --retry-delay 2 --connect-timeout 15 "$@"
  fi
}

if [ "$FORCE_DOWNLOAD" != "true" ] && [ -s "$JAR_PATH" ]; then
  if unzip -tq "$JAR_PATH" >/dev/null 2>&1; then
    echo "[bootstrap] Existing $JAR_PATH passed ZIP integrity check. Skipping download."
    exit 0
  fi
  echo "[bootstrap] Existing $JAR_PATH is corrupt or truncated. Removing."
  rm -f "$JAR_PATH"
fi

rm -f "$TMP_PATH"

if [ "$MC_VERSION" = "latest" ]; then
  PROJECT_JSON="$(curl_req "$API_BASE")"
  MC_VERSION="$(printf '%s' "$PROJECT_JSON" | jq -r '[.versions[][] | select(test("^[0-9]+\\.[0-9]+(\\.[0-9]+)?$"))] | sort_by(split(".") | map(tonumber)) | last')"
fi

if [ -z "$MC_VERSION" ] || [ "$MC_VERSION" = "null" ]; then
  echo "[bootstrap] Failed to resolve PaperMC version." >&2
  exit 1
fi

BUILDS_JSON="$(curl_req "${API_BASE}/versions/${MC_VERSION}/builds")"
BUILD_INFO="$(printf '%s' "$BUILDS_JSON" | jq -c 'sort_by(.id) | (map(select(.channel == "STABLE")) | last) // last')"

BUILD_ID="$(printf '%s' "$BUILD_INFO" | jq -r '.id')"
EXPECTED_SHA256="$(printf '%s' "$BUILD_INFO" | jq -r '.downloads["server:default"].checksums.sha256')"
DOWNLOAD_URL="$(printf '%s' "$BUILD_INFO" | jq -r '.downloads["server:default"].url')"

if [ -z "$DOWNLOAD_URL" ] || [ "$DOWNLOAD_URL" = "null" ]; then
  echo "[bootstrap] Failed to resolve download URL for Paper ${MC_VERSION}." >&2
  exit 1
fi

echo "[bootstrap] Downloading Paper ${MC_VERSION} (build ${BUILD_ID})..."
curl_req -o "$TMP_PATH" "$DOWNLOAD_URL"

echo "[bootstrap] Verifying SHA-256 checksum..."
printf '%s  %s\n' "$EXPECTED_SHA256" "$TMP_PATH" | sha256sum -c -

unzip -tq "$TMP_PATH" >/dev/null 2>&1
mv -f "$TMP_PATH" "$JAR_PATH"
echo "[bootstrap] Verified and installed $JAR_PATH"
EOF

RUN chmod +x /usr/local/bin/bootstrap.sh

ENTRYPOINT ["/bin/sh", "/usr/local/bin/bootstrap.sh"]
