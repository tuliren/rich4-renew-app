# Browser build of the game for Fly.io (see deploy/fly/README.md).
# The ~1.5 GB art pack is not baked in: deploy/fly/entrypoint.sh downloads it once onto the Fly volume.

FROM node:22-alpine AS build
WORKDIR /src/game
COPY game/package.json game/package-lock.json ./
RUN npm ci --no-audit --no-fund
COPY game/ ./
# RICH4_NO_ASSETS=1: don't copy public/ (the art lives on the volume and is served by nginx from there)
RUN RICH4_NO_ASSETS=1 npm run build

FROM nginx:1.27-alpine
RUN apk add --no-cache curl openssl unzip
COPY --from=build /src/game/dist /app/dist
COPY deploy/fly/nginx.conf /etc/nginx/templates/default.conf.template
COPY deploy/fly/entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh && rm -f /etc/nginx/conf.d/default.conf

# Art comes from the upstream v1.3.0 Android package (its bundled assets/, pinned by the release's SHA-256). The
# separate "assets" release tar is older (v0.9.1) and lacks the v1.2–1.3 art.
ENV ASSETS_URL=https://github.com/iam567/rich4-renew-app/releases/download/v1.3.0/rich4-1.3.0.apk \
    ASSETS_SHA256=12e234f8be4050dc4342fcb3795cdd14acf11878a48686d9058b99c22471b046 \
    DATA_DIR=/data

EXPOSE 8080
ENTRYPOINT ["/entrypoint.sh"]
