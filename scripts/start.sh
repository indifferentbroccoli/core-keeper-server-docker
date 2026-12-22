#!/bin/bash
source /home/steam/server/functions.sh

args=()

#Settings also found in ServerConfig.json
[[ -n "${GAME_ID:-}" ]] && args+=(-gameid "$GAME_ID")
[[ -n "${SERVER_PASSWORD:-}" ]] && args+=(-password "$SERVER_PASSWORD")
[[ -n "${WORLD_SLOT:-}" ]] && args+=(-world "$WORLD_SLOT")
[[ -n "${WORLD_NAME:-}" ]] && args+=(-worldname "$WORLD_NAME")
[[ -n "${WORLD_SEED:-}" ]] && args+=(-worldseed "$WORLD_SEED")
[[ -n "${WORLD_MODE:-}" ]] && args+=(-worldmode "$WORLD_MODE")
[[ -n "${MAX_PLAYERS:-}" ]] && args+=(-maxplayers $MAX_PLAYERS)

args+=(
    -port ${GAME_PORT:-27015}
    -datapath "$SAVES_DIR"
)    

LogAction "Starting server with args ${args[*]}"
$SERVER_DIR/_launch.sh "${args[@]}"