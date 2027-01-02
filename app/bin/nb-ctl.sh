#!/bin/sh
# Usage: nb-ctl.sh status|up|down|register KEY [URL]|nets|exit ID|noexit|latest|update|revert|boot on|off|isboot|setup-start|setup-stop|setup-url|setup-status
APP=/media/developer/apps/usr/palm/applications/com.netbird.webos/bin
DATA=/media/developer/netbird
BOOT=/var/lib/webosbrew/init.d/netbird
case "$(uname -m)" in aarch64|arm64) A=arm64;; *) A=armv6;; esac
NB="$APP/netbird-$A"; [ -x "$DATA/update/netbird" ] && NB="$DATA/update/netbird"
export HOME="${HOME:-/home/root}" PATH="$PATH:/usr/sbin:/usr/bin:/sbin:/bin"
[ -c /dev/net/tun ] || export NB_USE_NETSTACK_MODE=true
mkdir -p "$DATA"
# every log: start over at 10 MB or after 30 days, whichever comes first
trim() { T=$(date +%s); rm -f "$DATA"/netbird-*.log "$DATA"/netbird-*.log.gz
  for F in netbird.log update.log boot.log setup-server.log; do L="$DATA/$F"; [ -f "$L" ] || continue
    [ -f "$L.since" ] || echo "$T" > "$L.since"
    if [ "$(wc -c < "$L")" -ge 10485760 ] || [ $((T - $(cat "$L.since"))) -ge 2592000 ]; then : > "$L"; echo "$T" > "$L.since"; fi; done; }
daemon() { pidof netbird >/dev/null && return; trim; NB_LOG_DISABLE_ROTATION=true NB_CONFIG="$DATA/config.json" nohup "$NB" service run --log-file "$DATA/netbird.log" >/dev/null 2>&1 & sleep 3; }
stop() { for p in $(pidof netbird); do kill "$p"; done; sleep 2; }
latest() { curl -fsSL https://api.github.com/repos/netbirdio/netbird/releases/latest | sed -n 's/.*"tag_name": *"v\([0-9.]*\)".*/\1/p' | head -1; }
# Notice on the TV when a newer NetBird Manager is released
newer() { echo "$1 $2" | awk '{split($1,a,".");split($2,b,".");for(i=1;i<=3;i++){if(a[i]+0>b[i]+0)exit 0;if(a[i]+0<b[i]+0)exit 1}exit 1}'; }
toast() { luna-send -n 1 luna://com.webos.notification/createToast "{\"sourceId\":\"com.netbird.webos\",\"message\":\"$1\"}" 2>&1; }
now() { echo "$(date '+%H:%M:%S') (TV up $(cut -d. -f1 /proc/uptime)s)"; }
# wait for the screen to be on, at most about 1 minute, then send anyway
announce() { i=0
  while [ $i -lt 12 ]; do S=$(luna-send -n 1 luna://com.webos.service.tvpower/power/getPowerState '{}' 2>/dev/null | tr -d ' ')
    case "$S" in *'"state":"Active"'*) break;; esac; i=$((i+1)); sleep 5; done
  echo "$(now) screen check: $S"
  sleep 20; echo "$(now) pop-up sent: $(toast "NetBird is connected")"; }
notice() { toast "NetBird Manager $1 has been released"; }
appcheck() { V=$(curl -fsSL https://api.github.com/repos/Valnjes/LG-WebOS-NetBird-Manager-Client/releases/latest | sed -n 's/.*"tag_name": *"v\{0,1\}\([0-9.]*\)".*/\1/p' | head -1)
  C=$(sed -n 's/.*"version": *"\([0-9.]*\)".*/\1/p' "${APP%/bin}/appinfo.json")
  [ -n "$V" ] && [ -n "$C" ] && newer "$V" "$C" && [ "$V" != "$(cat /tmp/netbird-noticed 2>/dev/null)" ] && notice "$V" >/dev/null && echo "$V" > /tmp/netbird-noticed; }
case "$1" in
  watch) P=/tmp/netbird-watch.pid; [ -f $P ] && kill -0 "$(cat $P)" 2>/dev/null && exit 0; echo $$ > $P
    trim; sleep 180; n=0; while [ -f "$APP/nb-ctl.sh" ]; do trim; [ $((n % 6)) = 0 ] && appcheck; n=$((n+1)); sleep 600; done; rm -f $P ;;
  testnotice) notice "(test)" ;;
  testconnected) announce ;;
  bootrun) exec >"$DATA/boot.log" 2>&1; echo "boot start $(date) (TV up $(cut -d. -f1 /proc/uptime)s)"
    sh "$APP/nb-ctl.sh" watch >/dev/null 2>&1 &
    for i in 1 2 3 4 5 6 7 8 9 10 11 12; do sleep 10; [ -x "$NB" ] || { echo "$(now) try $i: app not mounted yet"; continue; }
      daemon; "$NB" up && { echo "connected on try $i"; echo "connected at $(now)"; announce & sh "$APP/nb-ctl.sh" autoloop >/dev/null 2>&1 & exit 0; }; echo "$(now) try $i failed"; done ;;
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
  up) daemon; "$NB" up && toast "NetBird is connected" >/dev/null ;;
  reboot) (sleep 1; sync; reboot || /sbin/reboot || busybox reboot) >/dev/null 2>&1 & echo "Rebooting the TV…" ;;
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
  # --- Phone QR setup (local HTTP form) ---
  setup-stop)
    # kill by pid file
    if [ -f "$DATA/setup.pid" ]; then
      kill "$(cat "$DATA/setup.pid")" 2>/dev/null
      sleep 1
      kill -9 "$(cat "$DATA/setup.pid")" 2>/dev/null
      rm -f "$DATA/setup.pid"
    fi
    # kill any leftover setup-server.py
    for p in $(ps 2>/dev/null | grep '[s]etup-server.py' | awk '{print $1}'); do
      kill "$p" 2>/dev/null; kill -9 "$p" 2>/dev/null
    done
    rm -f "$DATA/setup-url" "$DATA/setup-status.json"
    echo stopped
    ;;
  setup-ip)
    IP=""
    IP=$(ip -4 route get 1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="src"){print $(i+1); exit}}')
    [ -z "$IP" ] && IP=$(ip -4 addr show 2>/dev/null | awk '/inet / && $2 !~ /^127\./ {gsub(/\/.*/,"",$2); print $2; exit}')
    [ -z "$IP" ] && IP=$(ifconfig 2>/dev/null | awk '/inet addr:/{print $2}' | sed 's/addr://' | grep -v '^127\.' | head -1)
    [ -z "$IP" ] && IP=$(ifconfig 2>/dev/null | awk '/inet / && $2 != "127.0.0.1" {print $2; exit}')
    echo "${IP:-}"
    ;;
  setup-start)
    sh "$APP/nb-ctl.sh" setup-stop >/dev/null 2>&1
    IP=$(sh "$APP/nb-ctl.sh" setup-ip)
    if [ -z "$IP" ]; then echo "NO_IP"; exit 1; fi
    PY=""
    for c in python3 python; do command -v "$c" >/dev/null 2>&1 && PY=$c && break; done
    if [ -z "$PY" ]; then echo "NO_PYTHON"; exit 1; fi
    mkdir -p "$DATA"
    export NB_SETUP_TOKEN=$(head -c 16 /dev/urandom | od -An -tx1 | tr -d ' \n')
    [ ${#NB_SETUP_TOKEN} = 32 ] || { echo START_FAILED; exit 1; }
    # try a few ports in case one is stuck
    STARTED=""
    for PORT in 8765 8766 8767 8768 8769; do
      export NB_SETUP_PORT=$PORT NB_APP=$APP NB_DATA=$DATA
      echo '{"ok":true,"phase":"waiting"}' > "$DATA/setup-status.json"
      : > "$DATA/setup-server.log"
      nohup "$PY" "$APP/setup-server.py" >"$DATA/setup-server.log" 2>&1 &
      echo $! > "$DATA/setup.pid"
      sleep 1
      if kill -0 "$(cat "$DATA/setup.pid")" 2>/dev/null; then
        # confirm it is not about to die from bind error
        sleep 1
        if kill -0 "$(cat "$DATA/setup.pid")" 2>/dev/null && ! grep -q "Address already in use" "$DATA/setup-server.log" 2>/dev/null; then
          STARTED=1
          break
        fi
        kill "$(cat "$DATA/setup.pid")" 2>/dev/null
        kill -9 "$(cat "$DATA/setup.pid")" 2>/dev/null
        rm -f "$DATA/setup.pid"
      fi
    done
    if [ -z "$STARTED" ]; then
      echo "START_FAILED"
      cat "$DATA/setup-server.log" 2>/dev/null
      exit 1
    fi
    URL="http://$IP:$PORT/?t=$NB_SETUP_TOKEN"
    echo "$URL" > "$DATA/setup-url"
    echo "$URL"
    ;;
  setup-url) cat "$DATA/setup-url" 2>/dev/null || echo "" ;;
  setup-status) cat "$DATA/setup-status.json" 2>/dev/null || echo '{"ok":true,"phase":"idle"}' ;;
esac
