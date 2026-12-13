#!/bin/sh
# Installe collecteur + page web (port 8088) comme services systemd. A lancer en root.
# Usage : HEATZY_EMAIL=... HEATZY_PASSWORD=... ./install.sh
set -eu
cd "$(dirname "$0")"
: "${HEATZY_EMAIL:?}" "${HEATZY_PASSWORD:?}"
id heatzy >/dev/null 2>&1 || useradd -r -s /usr/sbin/nologin heatzy
install -d -o heatzy /opt/heatzy/web /etc/heatzy
install -m 755 heatzy_collector.py heatzy_serve.py /opt/heatzy/
install -m 644 index.html sw.js manifest.json icon.svg /opt/heatzy/web/
umask 077; printf 'HEATZY_EMAIL=%s\nHEATZY_PASSWORD=%s\n' "$HEATZY_EMAIL" "$HEATZY_PASSWORD" > /etc/heatzy/credentials
chown heatzy /etc/heatzy/credentials
install -m 644 heatzy-collector.service /etc/systemd/system/
cat > /etc/systemd/system/heatzy-web.service <<'UNIT'
[Unit]
Description=Heatzy dashboard (LAN)
After=network-online.target
[Service]
User=heatzy
ExecStart=/usr/bin/python3 /opt/heatzy/heatzy_serve.py --root /opt/heatzy/web --csv /var/lib/heatzy/heatzy_history.csv --port 8088
Restart=on-failure
[Install]
WantedBy=multi-user.target
UNIT
systemctl daemon-reload
systemctl enable --now heatzy-collector heatzy-web
echo "Tableau de bord : http://$(hostname -I | cut -d' ' -f1):8088/"
