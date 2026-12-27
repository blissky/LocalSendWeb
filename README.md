# LocalSend Web App

A web app integrating WebRTC and WebSockets to share files with other LocalSend peers (browsers, or native versions).

Live: https://web.localsend.org

## Setup

Make sure to install [pnpm](https://pnpm.io).

```bash
npm install -g pnpm
```

Get dependencies

```bash
pnpm install
```

Start the development server

```bash
pnpm run dev
```

## Deployment

Generates the static website in the `dist` directory.

```bash
pnpm run generate
```

### Self-hosting

The container runs Caddy and the [LocalSend signaling server](https://github.com/localsend/localsend/tree/main/server) together. Caddy serves the web app over HTTPS and forwards `/v1/ws` to the server on loopback. The image builds the server from the revision pinned in `Containerfile` with `docker/rooms.patch` applied.

The image runs both services as UID/GID `10001:10001`. Compose drops all Linux capabilities, prevents privilege escalation and makes the root filesystem read-only. Only the `caddy-data` volume needs write access. HTTPS uses port `8443` inside the container and `8080` on the host.

**Upgrading a root-owned volume** — Back up the volume and stop the old service with `docker compose stop localsendweb`. If `/data/caddy` belongs to root, run this one-time migration from the existing Compose project before recreating the container. It preserves the CA and certificates. Skip this step for a fresh deployment.

```bash
docker run --rm --network none --read-only --cap-drop ALL --cap-add CHOWN \
  --volumes-from "$(docker compose ps -aq localsendweb)" \
  --user 0:0 --entrypoint chown debian:trixie-slim -R 10001:10001 /data/caddy
```

Run these commands alongside `docker-compose.yml` and open `https://<host>:8080`. Clients may need to trust Caddy's internal CA. Keep the `caddy-data` volume to preserve it.

```bash
docker compose pull
docker compose up -d
```

Edit the service's `environment` in `docker-compose.yml`, run `docker compose up -d` again and reload open pages. Neither setting requires rebuilding the image.

| Variable | Default | Behavior |
| --- | --- | --- |
| `ROOM_MODE` | `ip` | Group clients by IPv4 address or IPv6 /64 as seen by Caddy. Different IPv4 addresses on the same LAN are separate. Use `global` only on trusted networks where all clients may discover each other. Both modes retain per-IP limits. |
| `STUN_ENABLED` | `"false"` | Set to `"true"` to let browsers use `stun:stun.l.google.com:19302` for WebRTC connectivity. STUN does not change room membership. |

To build locally, run `docker build --tag localsend-web --file Containerfile .` and use `localsend-web` as the Compose image.

Standalone static builds outside the container still use `wss://public.localsend.org/v1/ws` by default. Set `SIGNALING_URL` to an absolute WebSocket URL during `pnpm run generate` to override it.

## Contributing

### Adding a new language

1. Add new JSON file in `i18n/locales/` directory.
2. Add the new language in `nuxt.config.ts`.
