# Letterboxd-Perso : serveur HTTP (server.py) + SPA statique, base SQLite dans un volume.
FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    LB_DATA_DIR=/app/data \
    LB_LISTEN_HOST=0.0.0.0 \
    LB_LISTEN_PORT=8013

WORKDIR /app

# server.py n'a besoin que de requests (streamlit ne sert qu'a l'ancienne interface app.py)
COPY requirements.txt .
RUN grep -iE '^requests' requirements.txt > /tmp/req.txt \
    && pip install --no-cache-dir -r /tmp/req.txt \
    && rm /tmp/req.txt

RUN useradd --uid 1000 --create-home --shell /usr/sbin/nologin app \
    && mkdir -p /app/data \
    && chown app:app /app/data

COPY --chown=root:root *.py ./
COPY --chown=root:root static/ ./static/

USER app
VOLUME ["/app/data"]
EXPOSE 8013

HEALTHCHECK --interval=30s --timeout=5s --start-period=15s --retries=3 \
    CMD python -c "import os,urllib.request; urllib.request.urlopen('http://127.0.0.1:%s/api/stats' % os.environ.get('LB_LISTEN_PORT','8013'), timeout=4)" || exit 1

CMD ["python", "server.py"]
