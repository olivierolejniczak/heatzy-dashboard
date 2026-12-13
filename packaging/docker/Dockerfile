FROM python:3.12-slim
WORKDIR /app
COPY index.html sw.js manifest.json icon.svg /app/web/
COPY collector/heatzy_collector.py collector/heatzy_serve.py /app/
COPY packaging/docker/entrypoint.sh /app/
RUN useradd -r -u 10001 heatzy && mkdir /data && chown heatzy /data
USER heatzy
VOLUME /data
EXPOSE 8088
ENTRYPOINT ["/app/entrypoint.sh"]
