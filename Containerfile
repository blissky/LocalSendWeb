FROM rust:1.97 AS signaling

WORKDIR /src
ADD https://github.com/localsend/localsend.git#0ec50e5829e8cdb3e8b53379b25edccbdb42f47d .
COPY docker/rooms.patch .
RUN sed -i 's/\r$//' rooms.patch && git apply rooms.patch && \
    cargo build --release --locked -p server

FROM node:24-bookworm AS builder

WORKDIR /data

COPY package.json pnpm-lock.yaml pnpm-workspace.yaml nuxt.config.ts tailwind.config.ts tsconfig.json ./
COPY app ./app
COPY i18n ./i18n
COPY public ./public

RUN corepack enable pnpm && \
    pnpm install --frozen-lockfile && \
    SIGNALING_URL=/v1/ws pnpm run generate

FROM caddy:alpine AS caddy
FROM debian:trixie-slim

ENV XDG_DATA_HOME=/data \
    HTTPS_ENABLED=true ROOM_MODE=ip STUN_ENABLED=false
RUN --mount=type=bind,from=caddy,source=/usr/bin/caddy,target=/tmp/caddy \
    install -m 0755 /tmp/caddy /usr/bin/caddy && \
    install -d -m 0700 -o 10001 -g 10001 /data/caddy
COPY --from=signaling /src/target/release/server /usr/local/bin/signaling
COPY --from=signaling /src/LICENSE /usr/share/doc/signaling/LICENSE
COPY --from=builder /data/.output/public /usr/share/caddy
COPY docker/Caddyfile /etc/caddy/Caddyfile
COPY docker/start.sh /start.sh
RUN sed -i 's/\r$//' /start.sh && bash -n /start.sh

USER 10001:10001
RUN test -w /data/caddy && caddy adapt --config /etc/caddy/Caddyfile > /dev/null && \
    HTTPS_ENABLED=false caddy adapt --config /etc/caddy/Caddyfile > /dev/null
EXPOSE 443
ENTRYPOINT ["/bin/bash", "/start.sh"]
