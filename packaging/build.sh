#!/bin/sh
# Produit dist/ : heatzy-linux.tar.gz, heatzy-windows.zip, image Docker heatzy-dashboard.
set -eu
cd "$(dirname "$0")/.."
rm -rf dist && mkdir -p dist/linux dist/windows
W="index.html sw.js manifest.json icon.svg collector/heatzy_collector.py collector/heatzy_serve.py"
cp $W collector/heatzy-collector.service packaging/linux/install.sh dist/linux/
tar czf dist/heatzy-linux.tar.gz -C dist/linux .
cp $W packaging/windows/install.ps1 dist/windows/
python3 -c "import shutil;shutil.make_archive('dist/heatzy-windows','zip','dist/windows')"
rm -rf dist/linux dist/windows
docker build -q -t heatzy-dashboard -f packaging/docker/Dockerfile .
ls -l dist
