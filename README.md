# NetBird Manager Client for LG webOS

Manager app that carries the official NetBird Linux ARM client for rooted LG webOS TVs.

<img width="3576" height="1264" alt="image" src="https://github.com/user-attachments/assets/b98adfd9-b56a-48ad-bc44-6efb33e4bfaf" />
<img width="3618" height="1634" alt="image" src="https://github.com/user-attachments/assets/0ff7afff-8209-461f-8383-7245286d533c" />


## Features
- Connect and disconnect from the TV remote
- Device list with direct or relayed connections, and exit node selection
- Register with a setup key (no SSH needed)
- Start on boot (takes about 2 minutes)
- Update button, and optional auto-update (experimental)
- Log viewer on screen

## Changelog

### 1.1.6
- Combined All/Online filters into a single Clients button

### 1.1.5
- Remote BACK button closes the advanced settings popup

### 1.1.4
- Advanced settings (gear) now open as a centered panel in the middle of the screen

### 1.1.3
- Fixed device list: "All" now shows offline peers as well (when the client reports them)
- Fixed broken focus frame around device cards
- More robust parsing of NetBird status JSON (old and new field names)

### 1.1.2
- Action buttons (Register, Start on boot, etc.) stacked vertically for easier remote navigation
- Setup key and Management URL fields only open the on-screen keyboard when OK is pressed
- Quality of life improvements and bug fixes

### 1.1.1
- Messages and logs now appear in a scrollable box on the right
- New "Log files" button for the boot, update and NetBird logs

### 1.1.0
- Optional auto-update of the NetBird client (experimental, off by default)
- Restores the previous client if a new one cannot connect

### 1.0.1
- Start on boot waits and retries until the TV is ready
- New boot log

### 1.0.0
- New NetBird Manager screen: status, on/off switch, device list and exit nodes
- Setup key registration, start on boot and update button

### 0.86.1
- Updated the NetBird client to 0.86.1

## Layout
- `app/appinfo.json`  webOS app manifest (id `com.netbird.webos`)
- `app/index.html`    manager screen
- `app/bin/nb-ctl.sh` actions behind the buttons (status, update, start on boot)
- `app/bin/start.sh`  picks the right binary, starts the daemon, runs `netbird up`
- `build.sh`          downloads official NetBird binaries and builds the IPK

## Build
    npm install -g @webos-tools/cli
    ./build.sh            # or ./build.sh 0.86.1 (sets the NetBird client version)

## Install
    ares-setup-device
    ares-install out/com.netbird.webos_<version>_all.ipk -d <device>
Then open the app and register under the gear button, or over SSH:

    sh /media/developer/apps/usr/palm/applications/com.netbird.webos/bin/start.sh <SETUP_KEY> [management-url]

## Limits
Needs a rooted TV with Homebrew Channel.

Tested on:

LG B4 WebOS 11.2.0 (26) FW 43.22.79

## Licenses
NetBird: https://github.com/netbirdio/netbird (client code is BSD-3-Clause; the management, signal and
relay servers are AGPL-3.0). If you redistribute the binaries, include NetBird's license files
(they are in the release tarballs) and link to the source. NetBird is a trademark of its owners;
this wrapper is unofficial.

## Built with help from Claude (Anthropic) and Grok (xAI)
