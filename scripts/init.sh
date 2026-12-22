#!/bin/bash
source /home/steam/server/functions.sh

check_server_folder_permissions

cat /branding

install_or_update_server

handle_steam_mods

handle_modio_mods

create_rotate_backup

cd $SERVER_DIR || exit

rotate_logs

term_handler() {
    LogAction "Stopping Core Keeper..."

    kill -SIGTERM "$(pidof CoreKeeperServer)"
    tail --pid="$SERVER_PID" -f 2>/dev/null
}

tail -n +1 -F "$LOG_FILE" &
TAIL_PID=$!

trap 'term_handler' SIGTERM

/home/steam/server/start.sh &
SERVER_PID=$!

wait "$SERVER_PID"

sleep 1
kill "$TAIL_PID" 2>/dev/null