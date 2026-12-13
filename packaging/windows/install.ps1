# Installe collecteur + page web (port 8088) pour l'utilisateur courant. Python 3.7+ requis (py.exe).
# Usage : .\install.ps1 -Email you@example.com -Password ...
param([Parameter(Mandatory)][string]$Email, [Parameter(Mandatory)][string]$Password)
$ErrorActionPreference = 'Stop'
$d = Join-Path $env:APPDATA 'heatzy'
New-Item -ItemType Directory -Force "$d\web" | Out-Null
Copy-Item "$PSScriptRoot\heatzy_collector.py", "$PSScriptRoot\heatzy_serve.py" $d -Force
Copy-Item "$PSScriptRoot\index.html", "$PSScriptRoot\sw.js", "$PSScriptRoot\manifest.json", "$PSScriptRoot\icon.svg" "$d\web" -Force
"HEATZY_EMAIL=$Email`r`nHEATZY_PASSWORD=$Password" | Set-Content "$d\credentials" -Encoding ASCII
icacls "$d\credentials" /inheritance:r /grant:r "$($env:USERNAME):(R,W)" | Out-Null
schtasks /Create /F /TN 'Heatzy collector' /SC ONLOGON /TR "pyw `"$d\heatzy_collector.py`"" | Out-Null
schtasks /Create /F /TN 'Heatzy web' /SC ONLOGON /TR "pyw `"$d\heatzy_serve.py`" --root `"$d\web`" --csv `"$d\heatzy_history.csv`"" | Out-Null
schtasks /Run /TN 'Heatzy collector' | Out-Null; schtasks /Run /TN 'Heatzy web' | Out-Null
Write-Host "Tableau de bord : http://localhost:8088/ (autoriser Python dans le pare-feu pour le LAN)"
