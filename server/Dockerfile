FROM python:3.12-slim

WORKDIR /opt/glance-efl

RUN apt-get update && apt-get install -y --no-install-recommends git \
    && rm -rf /var/lib/apt/lists/* \
    && useradd --create-home --shell /usr/sbin/nologin glance

# Install official open-source Glance Developer Network renderer & production WSGI server
RUN pip install --no-cache-dir gunicorn "git+https://github.com/glance-led-dev/glance-dev-network.git"

COPY apps/ ./apps/
COPY server/ ./server/
RUN chown -R glance:glance /opt/glance-efl

USER glance
EXPOSE 8090

ENV PORT=8090
# Single worker with threads preserves in-memory live goal state & bounded PNG cache
CMD ["sh", "-c", "gunicorn -b 0.0.0.0:${PORT} -w 1 --threads 4 --timeout 30 server.app:app"]
