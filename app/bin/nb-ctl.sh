#!/bin/sh
# Usage: nb-ctl.sh status|up|down|register KEY [URL]|nets|exit ID|noexit|latest|update|revert|boot on|off|isboot
APP=/media/developer/apps/usr/palm/applications/com.netbird.webos/bin
DATA=/media/developer/netbird
BOOT=/var/lib/webosbrew/init.d/netbird
case "$(uname -m)" in aarch64|arm64) A=arm64;; *) A=armv6;; esac
NB="$APP/netbird-$A"; [ -x "$DATA/update/netbird" ] && NB="$DATA/update/netbird"
export HOME="${HOME:-/home/root}" PATH="$PATH:/usr/sbin:/usr/bin:/sbin:/bin"
[ -c /dev/net/tun ] || export NB_USE_NETSTACK_MODE=true
mkdir -p "$DATA"
daemon() { pidof netbird >/dev/null && return; NB_CONFIG="$DATA/config.json" nohup "$NB" service run --log-file "$DATA/netbird.log" >/dev/null 2>&1 & sleep 3; }
stop() { for p in $(pidof netbird); do kill "$p"; done; sleep 2; }
latest() { curl -fsSL https://api.github.com/repos/netbirdio/netbird/releases/latest | sed -n 's/.*"tag_name": *"v\([0-9.]*\)".*/\1/p' | head -1; }
case "$1" in
  bootrun) exec >"$DATA/boot.log" 2>&1; echo "boot start $(date)"
    for i in 1 2 3 4 5 6 7 8 9 10 11 12; do sleep 10; [ -x "$NB" ] || { echo "try $i: app not mounted yet"; continue; }
      daemon; "$NB" up && { echo "connected on try $i"; sh "$APP/nb-ctl.sh" autoloop >/dev/null 2>&1 & exit 0; }; echo "try $i failed"; done ;;
  bootlog) cat "$DATA/boot.log" 2>/dev/null || echo "No boot log: the startup script has not run." ;;
  auto) if [ "$2" = on ]; then touch "$DATA/auto"; rm -f "$DATA/bad"; sh "$APP/nb-ctl.sh" autoloop >/dev/null 2>&1 & else rm -f "$DATA/auto"; fi ;;
  isauto) [ -f "$DATA/auto" ] && echo on || echo off ;;
  autoloop) P=/tmp/netbird-auto.pid; [ -f $P ] && kill -0 "$(cat $P)" 2>/dev/null && exit 0; echo $$ > $P
    while [ -f "$DATA/auto" ]; do
      V=$(latest); C=$("$APP/nb-ctl.sh" current)
      if [ -n "$V" ] && [ "$V" != "$C" ] && [ "$V" != "$(cat "$DATA/bad" 2>/dev/null)" ] && "$NB" status >/dev/null 2>&1; then
        echo "$(date) $C -> $V"; sh "$APP/nb-ctl.sh" update; fi >>"$DATA/update.log" 2>&1
      sleep 21600; done; rm -f $P ;;
  current) "$NB" version ;;
  logs) for f in boot.log update.log netbird.log; do echo "===== $f ====="
      if [ -f "$DATA/$f" ]; then tail -n 40 "$DATA/$f" | sed 's/[0-9A-Fa-f]\{8\}-[0-9A-Fa-f-]\{27\}/[hidden]/g'; else echo "(none yet)"; fi; echo; done ;;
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
    stop; mkdir -p "$DATA/update"; rm -f "$DATA/previous"; [ -x "$DATA/update/netbird" ] && cp "$DATA/update/netbird" "$DATA/previous"; OLD="$NB"; mv netbird "$DATA/update/netbird"; cd /; rm -rf "$W"
    NB="$DATA/update/netbird"; daemon
    if "$NB" up; then echo "Updated to $V"; else stop
      if [ -x "$DATA/previous" ]; then cp "$DATA/previous" "$DATA/update/netbird"; NB="$DATA/update/netbird"; else rm -rf "$DATA/update"; NB="$OLD"; fi
      daemon; "$NB" up; echo "$V could not connect, previous client restored"; echo "$V" > "$DATA/bad"; exit 1; fi ;;
  revert) rm -f "$DATA/auto"; stop; rm -rf "$DATA/update"; NB="$APP/netbird-$A"; daemon; "$NB" up ;;
  boot) if [ "$2" = on ]; then mkdir -p "${BOOT%/*}"; printf '#!/bin/sh\n(while [ ! -f %s/nb-ctl.sh ]; do sleep 5; done; sh %s/nb-ctl.sh bootrun) >/dev/null 2>&1 &\n' "$APP" "$APP" > "$BOOT"; chmod +x "$BOOT"; else rm -f "$BOOT"; fi ;;
  isboot) [ -x "$BOOT" ] && echo on || echo off ;;
esac
