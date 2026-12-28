#!/bin/sh
# Downloads the official NetBird release binaries and builds the webOS IPK.
# Requires: curl, tar, node/npm  (npm install -g @webos-tools/cli)
set -e
VER="${1:-0.86.1}"
BASE="https://github.com/netbirdio/netbird/releases/download/v$VER"
cd "$(dirname "$0")"
mkdir -p tmp out
curl -fsSL -o tmp/arm64.tgz "$BASE/netbird_${VER}_linux_arm64.tar.gz"
curl -fsSL -o tmp/armv6.tgz "$BASE/netbird_${VER}_linux_armv6.tar.gz"
mkdir -p tmp/arm64 tmp/armv6
tar xzf tmp/arm64.tgz -C tmp/arm64 netbird
tar xzf tmp/armv6.tgz -C tmp/armv6 netbird
cp tmp/arm64/netbird app/bin/netbird-arm64
cp tmp/armv6/netbird app/bin/netbird-armv6
chmod +x app/bin/*
# keep appinfo.json version in sync
sed -i "s/\"version\": \"[^\"]*\"/\"version\": \"$VER\"/" app/appinfo.json
sed -i "s/NetBird v[0-9][0-9.]*/NetBird v$VER/" app/index.html
ares-package --no-minify app -o out
echo "Built IPK in ./out"
