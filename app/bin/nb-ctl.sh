#!/bin/sh
# Control script used by the NetBird app buttons. Usage: nb-ctl.sh up|down [arm64|armv6]
# Rooted webOS only. Run start.sh <SETUP_KEY> once first to register the device.
APPDIR=/media/developer/apps/usr/palm/applications/com.netbird.webos/bin
DATA=/media/developer/netbird
ARCH="${2:-arm64}"
case "$ARCH" in arm64|armv6) ;; *) echo "Unknown arch: $ARCH"; exit 1 ;; esac
NB="$APPDIR/netbird-$ARCH"
[ -x "$NB" ] || { echo "ERROR: netbird-$ARCH not found"; exit 1; }
echo "Using netbird-$ARCH"
export NB_CONFIG="$DATA/config.json"
[ -c /dev/net/tun ] || export NB_USE_NETSTACK_MODE=true
mkdir -p "$DATA"

case "$1" in
  up)
    if [ -z "$(pidof netbird 2>/dev/null)" ]; then
      nohup "$NB" service run --log-file "$DATA/netbird.log" >/dev/null 2>&1 &
      sleep 3
    fi
    "$NB" up 2>&1
    "$NB" status 2>&1
    ;;
  down)
    "$NB" down 2>&1
    "$NB" status 2>&1
    ;;
  *) echo "Usage: $0 up|down [arm64|armv6]"; exit 1 ;;
esac
