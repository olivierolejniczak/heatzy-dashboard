# Heatzy Dashboard

Self-hosted dashboard for [Heatzy Pilote Pro](https://heatzy.com/pilote-pro) smart radiator controllers. Real-time monitoring, scheduling, and control — all from a single HTML file.

> **Unofficial project.** Not affiliated with, endorsed by or supported by Heatzy or Gizwits. "Heatzy" and "Pilote Pro" belong to their respective owners.
>
> **Works with Heatzy Pilote Pro only.** Other Heatzy products (Pilote, Pilote V1/V2, Glow, Flam, etc.) are not supported and have not been tested.

![Dashboard screenshot](screenshot.png)

## Features

- **Real-time monitoring** — Temperature, humidity, heating state, window detection for all radiators
- **Outdoor weather** — Open-Meteo integration with indoor/outdoor delta (no API key needed)
- **Schedule viewer/editor** — 48-slot (30-min) weekly grid, decoded per official Heatzy OpenAPI 3 spec
- **Mode override** — One-click mode change (Comfort/Eco/Frost/Off) with return-to-schedule
- **365-day history** — one CSV format (`heatzy_history.csv`, same columns as the collector): "Exporter historique" saves it, "Importer historique" merges it back (legacy JSON logs are still accepted)
- **PWA files included** — Web manifest and service worker
- **Per-radiator view** — Tap a card: temperature, humidity and heating periods over the selected period
- **Heating heatmaps** — Weekday x hour, all radiators (each cell lists every radiator's share) or one
- **Pie charts** — Heating time per radiator, time below the comfort setpoint, heating with an open window
- **Analyses** — Room cooling rate (°C lost per hour)
- **Room details** — Per radiator: floor, size (m), doors, windows and power, saved in the exported history and restored on import
- **One period bar** — A single period selector drives heatmaps, pies, analyses and the room view
- **Dark/light theme** — Follows the system setting, charts auto-adapt
- **Data gap visualization** — Periods without collection shown as breaks, not fake lines

## Packages

`packaging/build.sh` builds `dist/heatzy-linux.tar.gz` (systemd: collector + web on port 8088, `install.sh`), `dist/heatzy-windows.zip` (scheduled tasks, `install.ps1`, needs Python 3.7+) and the Docker image `heatzy-dashboard` (`packaging/docker/docker-compose.yml`, set `HEATZY_EMAIL` / `HEATZY_PASSWORD`). Tested: Docker, and Linux in a Debian 12 VM. **Windows is untested.** The web server (`collector/heatzy_serve.py`) has no authentication: use it on a trusted LAN only.

## How it works

A single static HTML file (`index.html`) that calls the Heatzy (Gizwits) cloud API directly from the browser. No server, no database, no dependencies beyond a modern browser.

```
┌──────────────────┐     ┌─────────────────┐     ┌──────────────┐
│ Heatzy Pilote Pro│◄───►│  Gizwits Cloud  │◄───►│  Dashboard   │
│   (radiators)    │     │  euapi.gizwits  │     │  (browser)   │
└──────────────────┘     └─────────────────┘     └──────────────┘
                                                        │
                                                 ┌──────┴───────┐
                                                 │  Open-Meteo  │
                                                 │  (weather)   │
                                                 └──────────────┘
```

## Quick start

Download the repository and open `index.html` in a modern browser, then enter your Heatzy email and password in the toolbar. No build or install step.

## History collector (Linux and Windows)

The dashboard only records while it is open. For a continuous history, run `collector/heatzy_collector.py` on an always-on machine: every 5 minutes it appends one reading per radiator to `heatzy_history.csv`, keeps 365 days, and writes through a temporary file so a crash never leaves a half-written CSV. Load that file in the dashboard with **Importer historique**. Python 3.7+, no dependencies.

Credentials are never passed on the command line: put them in a file (or in the `HEATZY_EMAIL` / `HEATZY_PASSWORD` environment variables).

```
HEATZY_EMAIL=you@example.com
HEATZY_PASSWORD=your-password
```

**Linux (systemd)**

```bash
sudo useradd --system --no-create-home heatzy
sudo install -d /opt/heatzy /etc/heatzy
sudo install -m 755 collector/heatzy_collector.py /opt/heatzy/
sudo install -m 644 collector/heatzy-collector.service /etc/systemd/system/
sudo nano /etc/heatzy/credentials          # the two lines above
sudo chown heatzy: /etc/heatzy/credentials && sudo chmod 600 /etc/heatzy/credentials
sudo systemctl daemon-reload && sudo systemctl enable --now heatzy-collector
journalctl -u heatzy-collector -f          # logs
```

The CSV is written to `/var/lib/heatzy/heatzy_history.csv`. To keep it elsewhere (e.g. on DietPi, where `/var/log` is in RAM), change `--csv` in the unit file.

**Windows (Task Scheduler)**

Install Python from python.org (it provides the `py` and `pyw` launchers), then in a command prompt:

```bat
mkdir "%APPDATA%\heatzy"
copy collector\heatzy_collector.py "%APPDATA%\heatzy\"
notepad "%APPDATA%\heatzy\credentials"
schtasks /Create /TN "Heatzy collector" /SC ONLOGON /TR "pyw \"%APPDATA%\heatzy\heatzy_collector.py\""
schtasks /Run /TN "Heatzy collector"
```

It starts at each logon and runs without a window. Everything stays in `%APPDATA%\heatzy`: the script reads `credentials` next to itself and writes `heatzy_history.csv` and `collector.log` there. Stop it with `schtasks /End /TN "Heatzy collector"`, remove it with `schtasks /Delete /TN "Heatzy collector" /F`. To watch it in a console first: `py "%APPDATA%\heatzy\heatzy_collector.py" --interval 1`.

An existing CSV is kept: older readings are loaded and the file is rewritten with the current columns.

## PWA installation (Android)

Service workers require HTTPS (or `localhost`), so serve the folder over HTTPS, then use Chrome menu → **Add to home screen**.

The manifest references `icon-192.png` and `icon-512.png`, which are not included. To create them:

```bash
magick icon.svg -resize 192x192 icon-192.png
magick icon.svg -resize 512x512 icon-512.png
```

## API reference

Based on the [official Heatzy OpenAPI 3 documentation](https://heatzy.com/blog/heatzy-openapi-3):

- **Endpoint**: `https://euapi.gizwits.com`
- **App ID**: `c70a66ff039d41b4a220e198b0fcc8b3`
- **Schedule encoding**: Each `pX_dataY` register = 2h = 4×30min slots, 2 bits each. `00`=Comfort, `01`=Eco, `10`=Frost, `11`=Off. Bits in **reverse chronological** order (LSB = first slot).

Weather data from [Open-Meteo](https://open-meteo.com/) — free, no API key, CORS enabled.

## Schedule decoding

The schedule bit mapping was reverse-engineered and confirmed against the official documentation:

| Bits | Mode | Full register example |
|------|------|-----------------------|
| `00` | Comfort | `0` (00000000) = Comfort ×4 |
| `01` | Eco | `85` (01010101) = Eco ×4 |
| `10` | Frost | `170` (10101010) = Frost ×4 |
| `11` | Off | `255` (11111111) = Off ×4 |

Bits are read **right-to-left** (LSB first = first 30-min slot chronologically).

## Project structure

```
├── index.html             # The dashboard
├── manifest.json          # PWA manifest
├── sw.js                  # Service worker
├── icon.svg               # App icon
├── collector/
│   ├── heatzy_collector.py       # History collector (Linux, Windows)
│   └── heatzy-collector.service  # systemd unit
├── LICENSE
└── README.md
```

## Requirements

- **Dashboard**: a modern browser (Chrome, Edge, Firefox). Chart.js loaded from CDN.
- **Heatzy account**: email + password (same as the Heatzy mobile app)

## Acknowledgments

- [Heatzy](https://heatzy.com/) for the Pilote Pro hardware and public API documentation
- [cyr-ius/hass-heatzy](https://github.com/cyr-ius/hass-heatzy) Home Assistant integration — invaluable cross-reference
- [OlivierZal/heatzy-api](https://github.com/OlivierZal/heatzy-api) TypeScript API — derogation mode discovery
- [Open-Meteo](https://open-meteo.com/) for the free weather API
- [Chart.js](https://www.chartjs.org/) for the charting library

## License

MIT — see [LICENSE](LICENSE).
