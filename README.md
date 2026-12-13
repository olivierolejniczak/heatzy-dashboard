# Heatzy Dashboard

A self-hosted dashboard for [Heatzy Pilote Pro](https://heatzy.com/pilote-pro) smart radiator controllers. See every radiator at a glance, find out when and how much you heat, and change modes, setpoints and weekly schedules — from one static HTML page, plus an optional background collector that keeps a year of history.

> **Unofficial project.** Not affiliated with, endorsed by or supported by Heatzy or Gizwits. "Heatzy" and "Pilote Pro" belong to their respective owners.
>
> **Works with Heatzy Pilote Pro only.** Other Heatzy products (Pilote, Pilote V1/V2, Glow, Flam, etc.) are not supported and have not been tested.
>
> The interface is in French. The screenshots below use made-up room names, a made-up account and a made-up location.

![Dashboard](docs/dashboard.png)

## What you get

- **Live cards** — one per radiator: temperature, humidity, setpoint, heating state, current mode, window detection, and the gap with the outdoor temperature (weather from [Open-Meteo](https://open-meteo.com/), no API key).
- **Control** — change the mode (Comfort / Eco / Frost / Off, with return to the schedule), the Comfort and Eco setpoints, and edit the 48-slot weekly schedule.
- **History** — up to 365 days, kept in one CSV file (`heatzy_history.csv`). The dashboard exports and imports it; the collector writes it for you.
- **Heatmaps** — heating by weekday and hour, for all radiators together (each cell lists every radiator's share) or for one.
- **Pie charts and analyses** — heating time per radiator, time spent below the Comfort setpoint, and how fast each room loses heat (°C per hour while the heating is off).
- **Per-radiator view** — tap a card for temperature, humidity and heating periods over the period you pick, plus room details (floor, size, doors, windows, power) that are saved in the exported history.
- **One period bar** — 1 h to 1 year, driving every graph at once.
- **Works on a phone** — collapsible account panel, large tap targets, light/dark theme that follows the system.

| Heating patterns | Weekly schedule |
|---|---|
| ![Heatmaps and pie charts](docs/analysis.png) | ![Schedule editor](docs/planning.png) |

![On a phone](docs/mobile.png)

## Install

Pick what fits; they all serve the same page.

| I want… | Do this |
|---|---|
| Just try it | Open `index.html` in a browser, enter your Heatzy email and password. No install, no history beyond what the page records while open. |
| History + a page on my LAN, on a Linux box (Raspberry Pi, DietPi, a VM…) | [Linux install](#linux) |
| The same on Windows | [Windows install](#windows) |
| The same in Docker | [Docker](#docker) |
| The page as an app on my Android phone | [Android](#android) |

The collector asks the Heatzy cloud for every radiator every 5 minutes (configurable, 1–60), appends one row per reading to the CSV and keeps 365 days. It needs Python 3.7+ and nothing else.

### Linux

Build the packages with `sh packaging/build.sh` (it writes `dist/heatzy-linux.tar.gz` and `dist/heatzy-windows.zip`; its last step builds the Docker image and needs Docker). Copy and extract `heatzy-linux.tar.gz` on the machine, then as root:

```bash
HEATZY_EMAIL=you@example.com HEATZY_PASSWORD='your password' ./install.sh
```

That creates a `heatzy` system user, installs the collector and a small web server as two systemd services (`heatzy-collector`, `heatzy-web`), stores the credentials in `/etc/heatzy/credentials` (mode 600) and prints the address of the dashboard (`http://<host>:8088/`). The CSV lives in `/var/lib/heatzy/` — on DietPi, where `/var/log` is in RAM, point `--csv` in the unit file somewhere persistent. Logs: `journalctl -u heatzy-collector -f`.

### Windows

Needs Python 3.7+ from python.org (it provides the `py`/`pyw` launchers). In PowerShell, from the extracted `heatzy-windows.zip` (built by `packaging/build.sh`):

```powershell
.\install.ps1 -Email you@example.com -Password 'your password'
```

Two scheduled tasks start at each logon, without a window: the collector and the web server on port 8088. Everything stays in `%APPDATA%\heatzy`. Allow Python through the firewall if you want other devices to reach it. **This script is untested on Windows** — try it and report back.

### Docker

```bash
HEATZY_EMAIL=you@example.com HEATZY_PASSWORD='your password' \
  docker compose -f packaging/docker/docker-compose.yml up -d
```

Dashboard on port 8088, history in the `heatzy-data` volume. `HEATZY_INTERVAL` sets the collection interval in minutes.

### Android

A tiny WebView app that shows the dashboard served by your collector host. It has no collector of its own: the history stays on the host, so the phone must reach it (same Wi-Fi, or a VPN such as Tailscale).

```bash
sh android/build.sh      # needs a JDK and the Android SDK (platform android-34, build-tools 34.0.0) in ~/android-sdk, or set ANDROID_HOME
```

The APK is `android/build/heatzy-dashboard.apk`, signed with a throwaway key (fine for sideloading). On first launch it asks for the collector address (`192.168.1.10:8088`); if the page cannot be reached the dialog comes back, and a long press on the page title opens it at any time. Set `URL=http://host:8088/` when building to bake in a default. Export/import buttons are hidden in the app (no file picker in the WebView). Tested on an Android 14 emulator and on a real phone.

### Home screen / PWA

Serve the folder over HTTPS (service workers require it, `localhost` excepted) and use the browser's **Add to home screen**. The manifest references `icon-192.png` and `icon-512.png`, which are not included:

```bash
magick icon.svg -resize 192x192 icon-192.png
magick icon.svg -resize 512x512 icon-512.png
```

## How it works

```
┌───────────────────┐    ┌─────────────────┐    ┌──────────────────────┐
│ Heatzy Pilote Pro │◄──►│  Gizwits cloud  │◄──►│ Browser (index.html) │──► Open-Meteo
│    (radiators)    │    │ euapi.gizwits   │    └──────────▲───────────┘
└───────────────────┘    └────────▲────────┘               │ page + CSV
                                  │ every 5 min    ┌───────┴────────┐
                                  └────────────────┤ collector + web│
                                                   │ (heatzy_*.py)  │
                                                   └────────────────┘
```

- `index.html` is a single static file. It talks to the Heatzy cloud (Gizwits) straight from the browser for live data and commands, and loads Chart.js from a CDN.
- On start it fetches `heatzy_history.csv` from the same server if there is one, so the history is there before you log in. Without a collector, use **Importer historique** / **Exporter historique**.
- The collector and `collector/heatzy_serve.py` (a small static server that always serves the latest CSV) are plain Python, standard library only.

## Privacy and safety

- Your Heatzy password goes to the Gizwits cloud only. The collector reads it from a file or the environment, never from the command line.
- Ticking **Memoriser** stores your email **and password in clear text in the browser's local storage**. Don't on a shared computer.
- **The web server has no authentication.** Anyone who can reach port 8088 sees your CSV (room names, temperatures, heating habits) and the page. Keep it on a trusted LAN or behind a VPN; do not expose it to the internet.
- The dashboard can change modes, setpoints and schedules on your real radiators.
- The weather bar looks up your location by name through Open-Meteo and stores the result in the browser only.

## API notes

Based on the [official Heatzy OpenAPI 3 documentation](https://heatzy.com/blog/heatzy-openapi-3): endpoint `https://euapi.gizwits.com`, application id `c70a66ff039d41b4a220e198b0fcc8b3`.

Schedule encoding: each `pX_dataY` register covers 2 hours = 4 × 30-minute slots, 2 bits per slot — `00` Comfort, `01` Eco, `10` Frost, `11` Off — read from the least significant bits, i.e. in **reverse chronological** order.

| Register | Meaning |
|----------|---------|
| `0` (`00000000`) | Comfort × 4 |
| `85` (`01010101`) | Eco × 4 |
| `170` (`10101010`) | Frost × 4 |
| `255` (`11111111`) | Off × 4 |

## Project structure

```
├── index.html               # the dashboard
├── sw.js, manifest.json, icon.svg   # PWA files
├── collector/
│   ├── heatzy_collector.py  # history collector (Linux, Windows, Docker)
│   ├── heatzy_serve.py      # tiny web server: page + latest CSV
│   └── heatzy-collector.service
├── packaging/               # build.sh, linux/install.sh, windows/install.ps1, docker/
├── android/                 # WebView app + Gradle-free build.sh
├── docs/                    # README screenshots
└── LICENSE
```

## Requirements

- A Heatzy account (the email and password of the Heatzy mobile app) and a Pilote Pro.
- A modern browser (Chrome, Edge, Firefox, Safari).
- For the collector: Python 3.7+. For Android: JDK + Android SDK to build.

## Acknowledgments

- [Heatzy](https://heatzy.com/) for the Pilote Pro hardware and public API documentation
- [cyr-ius/hass-heatzy](https://github.com/cyr-ius/hass-heatzy) Home Assistant integration — invaluable cross-reference
- [OlivierZal/heatzy-api](https://github.com/OlivierZal/heatzy-api) TypeScript API — derogation mode discovery
- [Open-Meteo](https://open-meteo.com/) for the free weather API
- [Chart.js](https://www.chartjs.org/) for the charting library

## License

MIT — see [LICENSE](LICENSE).
