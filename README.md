# NetBird for LG webOS (experimental)
<img width="1365" height="872" alt="Clipboard_12-29-2026_01" src="https://github.com/user-attachments/assets/7960da62-cfff-4203-a5f1-28a0d5b3c4e9" />



Wrapper app that carries the official NetBird Linux ARM client for rooted LG webOS TVs.
The web UI (index.html) is only an info page; the client is started with `bin/start.sh` over SSH.

## Layout
- `app/appinfo.json`  webOS app manifest (id `com.netbird.webos`)
- `app/index.html`    info screen
- `app/bin/start.sh`  picks the right binary, starts the daemon, runs `netbird up`
- `build.sh`          downloads official NetBird binaries and builds the IPK

## Build
    npm install -g @webos-tools/cli
    ./build.sh            # or ./build.sh 0.86.1

## Install
    ares-setup-device
    ares-install out/com.netbird.webos_<version>_all.ipk -d <device>
    # on the TV (rooted), over SSH:
    sh /media/developer/apps/usr/palm/applications/com.netbird.webos/bin/start.sh <SETUP_KEY> [management-url]

## Limits
Needs a rooted TV. No autostart. Userspace mode if the TV has no /dev/net/tun.

Tested on:

LG B4 WebOS 11.2.0 (26) FW 43.22.79

## Licenses
NetBird: https://github.com/netbirdio/netbird (client code is BSD-3-Clause; the management, signal and
relay servers are AGPL-3.0). If you redistribute the binaries, include NetBird's license files
(they are in the release tarballs) and link to the source. NetBird is a trademark of its owners;
this wrapper is unofficial.
