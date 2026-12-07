# Fly.io deployment (browser version)

Serves the Vite build of `game/` with nginx on Fly.io, for personal use.

- **App code** is built from this repo by the `Dockerfile` on every deploy.
- **Art** (≈1.5 GB) is not in the image. On first boot `deploy/fly/entrypoint.sh` downloads the upstream v1.3.0
  Android package, checks its SHA-256, and unpacks its bundled `assets/` onto the Fly volume `rich4_data` (`/data`).
  Later boots reuse it; changing `ASSETS_URL`/`ASSETS_SHA256` in the `Dockerfile` makes it fetch again.
- nginx serves `/assets/*` from the build first, then from the volume.
- **Basic auth** is on when the secrets `BASIC_AUTH_USER` and `BASIC_AUTH_PASSWORD` are set; `/health` is always open.
  Turn it off with `fly secrets unset BASIC_AUTH_USER BASIC_AUTH_PASSWORD`.
- Party mode uses the game's public relay (`wss://rich.areu.pro`). The optional `rich4-server` private server is not
  deployed: the browser version on https cannot connect to it (it uses `ws://`).
- The machine stops when idle and starts on the next request (first request after idle takes a few seconds).

## Deploy

Pushing to `master` runs `.github/workflows/fly-deploy.yml` (needs the repo secret `FLY_API_TOKEN`, a deploy token from
`fly tokens create deploy -a rich4-renew`). By hand:

```bash
fly deploy --wait-timeout 15m
```

## Custom domain

```bash
fly certs add game.example.com -a rich4-renew
```

Then add the DNS records it prints (a CNAME to `rich4-renew.fly.dev`, or A/AAAA records).
