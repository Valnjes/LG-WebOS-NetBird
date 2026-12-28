#!/bin/sh
# EXPERIMENTAL - rooted webOS only. Untested on hardware.
APPDIR=/media/developer/apps/usr/palm/applications/com.netbird.webos/bin
DATA=/media/developer/netbird
KEY="$1"; MGMT="$2"
[ -z "$KEY" ] && { echo "Usage: $0 <SETUP_KEY> [management-url]"; exit 1; }
case "$(uname -m)" in
  aarch64|arm64) SRC="$APPDIR/netbird-arm64" ;;
  arm*)          SRC="$APPDIR/netbird-armv6" ;;
  *) echo "Unsupported CPU: $(uname -m)"; exit 1 ;;
esac
mkdir -p "$DATA"

# Stop any running daemon so the binary can be replaced
if [ -x "$DATA/netbird" ]; then "$DATA/netbird" down >/dev/null 2>&1; fi
for p in $(pidof netbird 2>/dev/null); do kill "$p" 2>/dev/null; done
sleep 2
for p in $(pidof netbird 2>/dev/null); do kill -9 "$p" 2>/dev/null; done
sleep 1

rm -f "$DATA/netbird"
cp "$SRC" "$DATA/netbird" || { echo "ERROR: could not copy binary to $DATA"; exit 1; }
chmod +x "$DATA/netbird"
echo "Installed client version: $("$DATA/netbird" version 2>&1 | head -1)"

if [ -c /dev/net/tun ]; then echo "TUN found: normal mode"
else echo "No /dev/net/tun: userspace (netstack) mode, no system-wide routing"; export NB_USE_NETSTACK_MODE=true; fi
export NB_CONFIG="$DATA/config.json"
nohup "$DATA/netbird" service run --log-file "$DATA/netbird.log" >/dev/null 2>&1 &
sleep 3
if [ -n "$MGMT" ]; then "$DATA/netbird" up --setup-key "$KEY" --management-url "$MGMT"
else "$DATA/netbird" up --setup-key "$KEY"; fi
"$DATA/netbird" status
