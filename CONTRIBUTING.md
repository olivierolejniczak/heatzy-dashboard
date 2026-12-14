# Contributing

Small hobby project, unofficial, Heatzy Pilote Pro only. Feedback and patches are welcome.

## Useful reports

- **Windows:** `packaging/windows/install.ps1` is untested. Tell us whether it worked, and what broke.
- **Other Heatzy models:** only Pilote Pro has been tested.
- **Bugs:** include browser or Android version, and what the page showed. Never paste your Heatzy email, password, device IDs or token.

## Patches

- The dashboard is one file, `index.html`, with no build step. Keep it that way.
- The collector (`collector/`) uses only the Python standard library.
- Open a pull request against `main`. One change per PR, with a short description of what and why.
- Do not commit credentials, keystores or real history CSV files.
