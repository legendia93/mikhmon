#!/bin/bash
# Deploy Mikhmon v3 + v4 (Docker build → push → server up)
# Usage: ./scripts/deploy.sh <version>
# Example: ./scripts/deploy.sh v67.b1
#
# Akan build & push image untuk kedua versi dengan tag yang sama,
# lalu deploy ke server lewat SSH.

set -e

VERSION=$1
REGISTRY="10.10.17.6:5000"
SERVER_USER="root"
SERVER_HOST="10.10.17.6"
SERVER_DIR="/opt/mikhmon"

SCRIPT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
LOCAL_COMPOSE="$SCRIPT_DIR/docker-compose-production.yml"
V3_DIR="$SCRIPT_DIR/Mikhmonv3.20-ros67"
V4_DIR="$SCRIPT_DIR/Mikhmonv4b2-ros67"

if [ -z "$VERSION" ]; then
  echo "Usage: ./scripts/deploy.sh <version>"
  echo "Example: ./scripts/deploy.sh v67.b1"
  exit 1
fi

echo "============================================"
echo "  Mikhmon Deploy: v3 + v4"
echo "  Version : $VERSION"
echo "  Target  : $SERVER_HOST:$SERVER_DIR"
echo "============================================"

echo ""
echo ">>> [1/5] Updating docker-compose-production.yml → $VERSION..."
sed -i "s|image: $REGISTRY/mikhmon-v3:.*|image: $REGISTRY/mikhmon-v3:$VERSION|" "$LOCAL_COMPOSE"
sed -i "s|image: $REGISTRY/mikhmon-v4:.*|image: $REGISTRY/mikhmon-v4:$VERSION|" "$LOCAL_COMPOSE"

echo ""
echo ">>> [2/5] Building mikhmon-v3:$VERSION..."
docker build -t $REGISTRY/mikhmon-v3:$VERSION "$V3_DIR"
if [ $? -ne 0 ]; then echo "Build v3 failed."; exit 1; fi

echo ""
echo ">>> [3/5] Building mikhmon-v4:$VERSION..."
docker build -t $REGISTRY/mikhmon-v4:$VERSION "$V4_DIR"
if [ $? -ne 0 ]; then echo "Build v4 failed."; exit 1; fi

echo ""
echo ">>> [4/5] Pushing images to registry..."
docker push $REGISTRY/mikhmon-v3:$VERSION
docker push $REGISTRY/mikhmon-v4:$VERSION

echo ""
echo ">>> [5/5] Deploying to server..."
scp "$LOCAL_COMPOSE" $SERVER_USER@$SERVER_HOST:$SERVER_DIR/docker-compose.yml
ssh $SERVER_USER@$SERVER_HOST "
  set -e &&
  mkdir -p $SERVER_DIR/data-v3 $SERVER_DIR/data-v4 $SERVER_DIR/config-v3 $SERVER_DIR/config-v4 &&

  # Seed persisted config files from image if they don't exist on host.
  # Bind-mounting a missing file makes Docker create a directory, breaking the mount.
  if [ ! -f $SERVER_DIR/config-v3/config.php ]; then
    docker run --rm $REGISTRY/mikhmon-v3:$VERSION cat /var/www/html/include/config.php > $SERVER_DIR/config-v3/config.php
  fi
  if [ ! -f $SERVER_DIR/config-v3/quickbt.php ]; then
    docker run --rm $REGISTRY/mikhmon-v3:$VERSION cat /var/www/html/include/quickbt.php > $SERVER_DIR/config-v3/quickbt.php
  fi
  if [ ! -f $SERVER_DIR/config-v4/config.php ]; then
    docker run --rm $REGISTRY/mikhmon-v4:$VERSION cat /var/www/html/config/config.php > $SERVER_DIR/config-v4/config.php
  fi
  chown -R www-data:www-data $SERVER_DIR/config-v3 $SERVER_DIR/config-v4 &&

  cd $SERVER_DIR &&
  docker compose pull &&
  docker compose up -d --force-recreate &&
  echo '[OK] mikhmon-v3 & mikhmon-v4 up at $VERSION'
"
if [ $? -ne 0 ]; then echo "Deploy failed."; exit 1; fi

echo ""
echo "============================================"
echo "  Done! Mikhmon $VERSION is live."
echo ""
echo "  v3 → https://v3.sekainet.my.id"
echo "  v4 → https://v4.sekainet.my.id"
echo ""
echo "  Cloudflared route (di dashboard):"
echo "    v3.sekainet.my.id → http://mikhmon-v3:80"
echo "    v4.sekainet.my.id → http://mikhmon-v4:80"
echo ""
echo "  Next: commit"
echo "    git add docker-compose-production.yml"
echo "    git commit -m \"deploy: $VERSION\""
echo "============================================"
