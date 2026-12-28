#!/bin/sh
# Usage: nb-ctl.sh status|up|down|register KEY [URL]|nets|exit ID|noexit|latest|update|revert|boot on|off|isboot
APP=/media/developer/apps/usr/palm/applications/com.netbird.webos/bin
DATA=/media/developer/netbird
BOOT=/var/lib/webosbrew/init.d/netbird
case "$(uname -m)" in aarch64|arm64) A=arm64;; *) A=armv6;; esac
NB="$APP/netbird-$A"; [ -x "$DATA/update/netbird" ] && NB="$DATA/update/netbird"
export NB_CONFIG="$DATA/config.json"
[ -c /dev/net/tun ] || export NB_USE_NETSTACK_MODE=true
mkdir -p "$DATA"
daemon() { pidof netbird >/dev/null && return; nohup "$NB" service run --log-file "$DATA/netbird.log" >/dev/null 2>&1 & sleep 3; }
stop() { for p in $(pidof netbird); do kill "$p"; done; sleep 2; }
latest() { curl -fsSL https://api.github.com/repos/netbirdio/netbird/releases/latest | sed -n 's/.*"tag_name": *"v\([0-9.]*\)".*/\1/p' | head -1; }
case "$1" in
  status) "$NB" status --json ;;
  up) daemon; "$NB" up ;;
  down) "$NB" down ;;
  register) daemon; "$NB" down >/dev/null 2>&1
    if [ -n "$3" ]; then "$NB" up --setup-key "$2" --management-url "$3"; else "$NB" up --setup-key "$2"; fi ;;
  nets) "$NB" networks list ;;
  exit) "$NB" networks select --append "$2" ;;
  noexit) "$NB" networks deselect "$2" ;;
  latest) latest ;;
  update) V=$(latest); [ -n "$V" ] || { echo "Cannot reach GitHub"; exit 1; }
    T=netbird_${V}_linux_$A.tar.gz; U=https://github.com/netbirdio/netbird/releases/download/v$V
    W="$DATA/dl"; rm -rf "$W"; mkdir -p "$W"; cd "$W" || exit 1
    curl -fsSL -o "$T" "$U/$T" && curl -fsSL -o sums "$U/netbird_${V}_checksums.txt" || { echo "Download failed"; exit 1; }
    grep " $T\$" sums | sha256sum -c - >/dev/null || { echo "Checksum wrong, nothing changed"; exit 1; }
    tar xzf "$T" netbird && ./netbird version >/dev/null || { echo "New client does not run, nothing changed"; exit 1; }
    stop; mkdir -p "$DATA/update"; mv netbird "$DATA/update/netbird"; cd /; rm -rf "$W"
    NB="$DATA/update/netbird"; daemon; "$NB" up; echo "Updated to $V" ;;
  revert) stop; rm -rf "$DATA/update"; NB="$APP/netbird-$A"; daemon; "$NB" up ;;
  boot) if [ "$2" = on ]; then mkdir -p "${BOOT%/*}"; printf '#!/bin/sh\nsh %s/nb-ctl.sh up >/dev/null 2>&1 &\n' "$APP" > "$BOOT"; chmod +x "$BOOT"; else rm -f "$BOOT"; fi ;;
  isboot) [ -x "$BOOT" ] && echo on || echo off ;;
esac
