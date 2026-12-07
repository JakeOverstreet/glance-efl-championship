FROM python:3.12-slim

WORKDIR /opt/glance-efl

RUN apt-get update && apt-get install -y --no-install-recommends git \
    && rm -rf /var/lib/apt/lists/*

# Install official open-source Glance Developer Network renderer from GitHub
RUN pip install --no-cache-dir "git+https://github.com/glance-led-dev/glance-dev-network.git"

COPY apps/ ./apps/
COPY server/ ./server/

EXPOSE 8090

ENV PORT=8090
CMD ["python", "server/app.py"]
