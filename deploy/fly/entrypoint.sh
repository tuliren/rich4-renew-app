#!/bin/sh
# Prepares the art pack on the volume (first boot, or when ASSETS_SHA256 changes), sets up optional basic auth,
# then runs nginx.
set -eu

DATA_DIR=${DATA_DIR:-/data}
MARK="$DATA_DIR/assets.sha256"

if [ "$(cat "$MARK" 2>/dev/null || true)" != "$ASSETS_SHA256" ]; then
  echo "[rich4] art pack missing or outdated: downloading $ASSETS_URL"
  PKG="$DATA_DIR/package.zip"
  rm -rf "$PKG" "$DATA_DIR/staging" "$DATA_DIR/assets.tar"
  curl -fL --retry 5 --retry-delay 5 -o "$PKG" "$ASSETS_URL"
  echo "$ASSETS_SHA256  $PKG" | sha256sum -c -
  mkdir -p "$DATA_DIR/staging"
  # The Android package keeps the whole web app under assets/public/; take only the art folders.
  unzip -q "$PKG" 'assets/public/assets/hd/*' 'assets/public/assets/orig/*' 'assets/public/assets/maps/*' \
    'assets/public/assets/audio/*' 'assets/public/assets/ground/*' -d "$DATA_DIR/staging"
  rm -f "$PKG"
  rm -rf "$DATA_DIR/public.old"
  [ -d "$DATA_DIR/public" ] && mv "$DATA_DIR/public" "$DATA_DIR/public.old"
  mv "$DATA_DIR/staging/assets/public" "$DATA_DIR/public"
  rm -rf "$DATA_DIR/staging"
  rm -rf "$DATA_DIR/public.old"
  echo "$ASSETS_SHA256" > "$MARK"
  echo "[rich4] art pack ready"
fi

# Basic auth when both secrets are set (fly secrets set BASIC_AUTH_USER=… BASIC_AUTH_PASSWORD=…).
if [ -n "${BASIC_AUTH_USER:-}" ] && [ -n "${BASIC_AUTH_PASSWORD:-}" ]; then
  printf '%s:%s\n' "$BASIC_AUTH_USER" "$(openssl passwd -apr1 "$BASIC_AUTH_PASSWORD")" > /etc/nginx/htpasswd
  export AUTH_BASIC='"大富翁4"'
else
  : > /etc/nginx/htpasswd
  export AUTH_BASIC=off
fi

# nginx's image renders /etc/nginx/templates/*.template with these variables only.
export NGINX_ENVSUBST_FILTER='^(AUTH_BASIC|DATA_DIR)$'
exec /docker-entrypoint.sh nginx -g 'daemon off;'
