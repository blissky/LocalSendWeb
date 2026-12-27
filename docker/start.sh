#!/bin/bash
set -eu

case "$HTTPS_ENABLED" in
    true|false) ;;
    *) echo "HTTPS_ENABLED must be true or false" >&2; exit 1 ;;
esac
case "$ROOM_MODE" in
    ip|global) ;;
    *) echo "ROOM_MODE must be ip or global" >&2; exit 1 ;;
esac
case "$STUN_ENABLED" in
    true|false) ;;
    *) echo "STUN_ENABLED must be true or false" >&2; exit 1 ;;
esac

SERVER_IP=127.0.0.1 SERVER_PORT=3000 signaling &
signal_pid=$!
caddy run --config /etc/caddy/Caddyfile &
caddy_pid=$!

shutdown() {
    kill -TERM "$signal_pid" "$caddy_pid" 2>/dev/null || true
    wait
}

trap 'exit 0' TERM INT
trap shutdown EXIT
wait -n
exit 1
