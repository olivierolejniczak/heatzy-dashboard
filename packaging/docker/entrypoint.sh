#!/bin/sh
# HEATZY_EMAIL / HEATZY_PASSWORD (env) ; HEATZY_INTERVAL en minutes (defaut 5)
set -eu
python3 /app/heatzy_collector.py --csv /data/heatzy_history.csv --interval "${HEATZY_INTERVAL:-5}" &
exec python3 /app/heatzy_serve.py --root /app/web --csv /data/heatzy_history.csv --port 8088
