# NetBird Manager Client for LG webOS

Manager app that bundles the official NetBird Linux ARM client for rooted LG webOS TVs.

![NetBird Manager screen](screenshots/main.png)

![Advanced settings](screenshots/settings.png)

## Features

- Connect and disconnect from the TV remote
- Device list with direct or relayed connections, and exit-node selection
- Register with a setup key (no SSH needed)
- **Setup via phone:** scan a QR code and enter the setup key in your phone browser (same Wi‑Fi; requires Python 2 or 3 on the TV)
- Start on boot and optional auto-update toggles right on the main screen (boot can take about 2 minutes; auto-update is experimental)
- On-screen log viewer
- Device details (press OK on a device)
- App and NetBird client versions shown right beside the **NetBird Manager** title
- Pop-up notice for new NetBird Manager releases (with Start on boot on, or after opening the app)

## Requirements

- Rooted LG webOS TV with Homebrew Channel
- Python 2 or 3 on the TV (only required for phone QR setup)

## Tested on

| TV | Model | webOS | Notes |
|----|--------|--------|--------|
| LG B4 | OLED65B49LA | webOS 26 (11.2.0), FW 43.22.72 | Author |
| LG SM8600 | 49SM8600PLA | webOS 4.10.0, FW 05.50.00 | Author |

## Changelog

### 1.3.8
- Fixed closing the **Log viewer** or **Setup via phone (QR)** pop-up so **Settings** stays open and keeps focus on the button you pressed (prevents the synthetic `history.back()` event from cascading and closing Settings)
- Fixed the header version badge staying stuck on `v1.3.5` after the first status refresh (`APP_VER` now matches the installed version)

### 1.3.7
- **Show boot log** and **Log files** now open in a large centered pop-up viewer matching **Settings** and **Setup via phone (QR)** — scroll with **Up/Down**, switch to **Close** at the bottom or with **Left/Right**, and press **BACK** to return right back to Settings

### 1.3.6
- Fixed **TV Reboot** and its confirmation button (**OK = reboot the TV**) so both display the same crisp white focus border as all other buttons
- Made pressing **OK** to confirm reboot reliable (handles `keyCode`/`which`/`Enter`/`OK` directly, re-focuses after paint on slower TVs, shortens the double-tap guard from `600ms` to `250ms`, and runs `sync; reboot` in the background with `/sbin/reboot` and `busybox reboot` fallbacks)

### 1.3.5
- **Setup via phone (QR)** now opens in its own centered pop-up modal so the entire QR code, link, and instructions are visible and focused immediately without scrolling

### 1.3.4
- Restyled to match **TV Shield**’s layout (status badge, single-row toolbar, 3-card summary row, and list panel) while keeping the NetBird orange color scheme
- Shows the app version and NetBird client version right beside the **NetBird Manager** title
- Replaced `Element.closest` with a webOS 4-compatible helper for smoother background refresh

### 1.3.3
- Moved **Start on boot** and **Auto-update** onto the main screen beside **Clients** and **Exit nodes**
- Active toggles now highlight in orange to match the rest of the interface

### 1.3.2
- Fixed a missing character in "Wi-Fi"
- The phone button now says "Register TV"

### 1.3.1
- Fixed phone setup on webOS 4 (its Python lacks some modules)

### 1.3.0
- New icon
- New design matching TV Shield, in orange

### 1.2.7
- Minor tweaks

### 1.2.6
- The "connected" notice now arrives within about 1 to 2 minutes of connecting

### 1.2.5
- Log files start over at 10 MB or after 30 days (checked every 10 minutes)

### 1.2.4
- Fixed: Back on the reboot question no longer leaves the screen stuck

### 1.2.3
- The "connected" notice waits until the screen is on
- Boot log shows start and connection times

### 1.2.2
- Notice on the TV when NetBird connects
- Red **TV Reboot** button in the advanced settings, with a confirmation

### 1.2.1
- Pop-up notice on the TV when a new NetBird Manager is released
- Press OK on a device to see its details

### 1.2.0
- Fixed spacing, device cards and the settings icon on older TVs (webOS 4)
- Phone setup now also works with Python 2

### 1.1.9
- Phone setup needs a one-time code (part of the QR code) and stops after 5 minutes
- The QR code is now made on the TV, without an outside service
- Phone setup no longer closes other programs using its ports

### 1.1.8
- Phone QR setup: free stuck ports and try alternate ports if 8765 is busy

### 1.1.7
- Setup via phone: scan a QR code and enter the setup key in your phone browser (same Wi‑Fi)
- Required Python 3 on the TV at that time (often available via Entware / Homebrew tooling)

### 1.1.6
- Combined All / Online filters into a single **Clients** button

### 1.1.5
- Remote **BACK** button closes the advanced settings popup

### 1.1.4
- Advanced settings (gear) open as a centered panel in the middle of the screen

### 1.1.3
- Fixed device list so offline peers can appear when the client reports them
- Fixed broken focus frame around device cards
- More robust parsing of NetBird status JSON (old and new field names)

### 1.1.2
- Action buttons (Register, Start on boot, etc.) stacked vertically for easier remote navigation
- Setup key and Management URL fields only open the on-screen keyboard when OK is pressed
- Quality-of-life improvements and bug fixes

### 1.1.1
- Messages and logs appear in a scrollable box on the right
- New **Log files** button for boot, update, and NetBird logs

### 1.1.0
- Optional auto-update of the NetBird client (experimental, off by default)
- Restores the previous client if a new one cannot connect

### 1.0.1
- Start on boot waits and retries until the TV is ready
- New boot log

### 1.0.0
- New NetBird Manager screen: status, on/off switch, device list, and exit nodes
- Setup key registration, start on boot, and update button

### 0.86.1
- Updated the NetBird client to 0.86.1

## Layout

| Path | Purpose |
|------|---------|
| `app/appinfo.json` | webOS app manifest (`com.netbird.webos`) |
| `app/index.html` | Manager UI |
| `app/bin/nb-ctl.sh` | Actions behind the buttons (status, register, update, boot, phone setup, …) |
| `app/bin/start.sh` | Installs the binary, starts the daemon, runs `netbird up` |
| `app/qrcode.js` | QR code generator ([qrcode-generator](https://github.com/kazuhikoarase/qrcode-generator), MIT) |
| `app/bin/setup-server.py` | Local HTTP form for phone QR setup |
| `build.sh` | Downloads official NetBird binaries and builds the IPK |

## Build

```bash
npm install -g @webos-tools/cli
./build.sh              # or: ./build.sh 0.86.1  (NetBird client version)
```

The package is written to `out/`. The app version comes from `app/appinfo.json`.

## Install

Download `com.netbird.webos_1.3.7_all.ipk` from [Releases](https://github.com/Valnjes/LG-WebOS-NetBird-Manager-Client/releases) and install it via **Homebrew Channel** or `ares-install`:

```bash
ares-setup-device
ares-install com.netbird.webos_1.3.7_all.ipk -d <device>
```

Then open the app and register under **Settings** (on-screen, or via **Setup via phone (QR)**), or over SSH:

```bash
sh /media/developer/apps/usr/palm/applications/com.netbird.webos/bin/start.sh <SETUP_KEY> [management-url]
```

### Phone QR setup

1. TV and phone must be on the **same Wi‑Fi**.
2. Open **Settings** → **Setup via phone (QR)** to pop up the QR code.
3. Scan the QR code, enter your setup key on the phone, submit. Press **Close** or **BACK** to dismiss the pop-up.
4. **Python 2 or 3** must be available on the TV (`python3` or `python` in `PATH`).

The code in the QR link works while phone setup is running, for up to 5 minutes. The page uses plain HTTP, so use it only on a network you trust.

## Good to know

- Start on boot and auto-update are off until you turn them on.
- Logs are on screen under **Log files**, and on the TV in `/media/developer/netbird/`. Check them for private details before sharing.
- Updating or registering briefly disconnects NetBird, so keep local network access to the TV.
- Before uninstalling, turn **Start on boot** and **Auto-update** off. Settings stay in `/media/developer/netbird/`.

## Licenses

- This wrapper: GPL-3.0, see [LICENSE](LICENSE).
- NetBird: see [LICENSE.NETBIRD](LICENSE.NETBIRD).

NetBird: https://github.com/netbirdio/netbird  

Client code is BSD-3-Clause; the management, signal, and relay servers are AGPL-3.0. If you redistribute the binaries, include NetBird’s license files (they are in the release tarballs) and link to the source. NetBird is a trademark of its owners; this wrapper is unofficial.

## Credits

Built with help from Claude (Anthropic), Grok (xAI), and Gemini (Google).
