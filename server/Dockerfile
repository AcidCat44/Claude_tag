# Build context is the repo root (see render.yaml) so developers.txt comes along.
FROM node:20-slim
RUN apt-get update && apt-get install -y --no-install-recommends ffmpeg curl ca-certificates \
 && curl -L https://github.com/yt-dlp/yt-dlp/releases/latest/download/yt-dlp_linux -o /usr/local/bin/yt-dlp \
 && chmod +x /usr/local/bin/yt-dlp && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY server/ /app/server/
COPY developers.txt /app/developers.txt
WORKDIR /app/server
CMD ["node", "server.js"]
