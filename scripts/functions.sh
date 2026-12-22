#!/bin/bash

LogInfo()    { printf '%s\n' "$1"; }
LogWarn()    { printf '\033[1;33m%s\033[0m\n' "$1"; }
LogError()   { printf '\033[1;31m%s\033[0m\n' "$1"; }
LogSuccess() { printf '\033[1;32m%s\033[0m\n' "$1"; }
LogAction()  { printf '\033[1;36m==== %s ====\033[0m\n' "$1"; }

check_server_folder_permissions() {
    if [ -n "$(find $BASE_DIR ! -type l ! -writable -print -quit 2>/dev/null)" ]; then
        LogError "Folder core-keeper is not writable by user $(id -u):$(id -g)"
        LogError "Give the folder you mounted to that user, e.g. sudo chown -R $(id -u):$(id -g) ./core-keeper"
        exit 1
    fi
}

is_server_installed() {
    [ -f "$SERVER_DIR/CoreKeeperServer" ]
}

do_install_server() {
    LogAction "Installing server"

    local apps=(
        1007 #Steam SDK Redis
        1963720 #Core Keeper DS App ID
    )

    for app in "${apps[@]}"; do

        local args=(
            -os linux
            -osarch 64
            -dir "${SERVER_DIR}"
        )

        args+=(-app "${app}" -validate)

        LogInfo "Depot Downloader Args: ${args[*]}"

        if ! /depotdownloader/DepotDownloader "${args[@]}"; then
            LogError "Server install failed"
            return 1
        fi

    done

    chmod +x "$SERVER_DIR/_launch.sh"

    LogSuccess "Server installed"
}

install_or_update_server() {
    if [ "${UPDATE_ON_START:-false}" = "true" ] || ! is_server_installed; then
        if ! do_install_server; then
            is_server_installed || exit 1
            LogWarn "Update failed, starting the installed version"
        fi
    else
        LogWarn "UPDATE_ON_START is false, skipping server update"
    fi
}

do_download_steam_mods() {
    local args=(
        +@sSteamCmdForcePlatformType linux
        +force_install_dir "$WORKSHOP_DIR"
        +login anonymous
        +app_info_update 1
    )

    local id
    local download_count=0
    for id in "${ids[@]}"; do
        if [[ ! -d "$workshop_content_dir/$id" || "${UPDATE_MODS_ON_START:-false}" = "true" ]]; then
            args+=(+workshop_download_item 1621690 "$id" validate)
            (( download_count += 1 ))
        fi
    done

    if (( download_count > 0 )); then
        LogAction "SteamCMD: Downloading mods: ${ids[*]}"
        /opt/steamcmd/steamcmd.sh "${args[@]}" +quit || LogError "SteamCMD: Workshop mod download failed."
    fi
}

do_sync_steam_mods() {
    local id dir
    for dir in "$workshop_content_dir"/*/; do
        [[ -d "$dir" ]] || continue
        id="$(basename "$dir")"
        [[ " ${ids[*]} " == *" $id "* ]] && continue
        LogInfo "Removing unlisted steam mod $id"
        rm -rf -- "$dir"
    done
}

do_link_steam_mods() {
    local id
    for id in "${ids[@]}"; do
        if [[ -d "$workshop_content_dir/$id" ]]; then
            ln -sf "$workshop_content_dir/$id" "$MODS_DIR/$id"
        else
            LogError "SteamCMD: Mod $id failed to download"
        fi
    done
}

handle_steam_mods() {
    local workshop_content_dir="$WORKSHOP_DIR/steamapps/workshop/content/1621690"
    local ids=()
    read -ra ids <<< "${STEAM_MODS//;/ }"

    mkdir -p "$MODS_DIR" "$WORKSHOP_DIR"
    find "$MODS_DIR" -maxdepth 1 -type l -delete

    if (( ${#ids[@]} == 0 )); then
        LogInfo "No Steam mods configured"
    else
        do_download_steam_mods
    fi

    do_link_steam_mods
    do_sync_steam_mods
}

do_sync_modio_mods() {
    local id dir
    for dir in "$MODS_DIR"/modio-*/; do
        [[ -d "$dir" && ! -L $dir ]] || continue
        dir="${dir%/}"
        id="${dir##*/modio-}"
        [[ " ${ids[*]} " == *" $id "* ]] && continue
        LogInfo "Removing unlisted Mod.io mod $id"
        rm -rf -- "$dir"
    done
}

handle_modio_mods() {
    local ids=()
    read -ra ids <<< "${MODIO_MODS//;/ }"

    mkdir -p "$MODS_DIR" "$WORKSHOP_DIR"

    if (( ${#ids[@]} == 0 )); then
        LogInfo "No mod.io mods configured"
    elif [[ -z "${MODIO_API_URL:-}" || -z "${MODIO_API_KEY:-}" ]]; then
        LogError "Mod.io API URL and Key required. Refer to readme for more info."
    else
        LogAction "Mod.io: Downloading mods: ${ids[*]}"

        local mod_id
        for mod_id in "${ids[@]}"; do  
            if [[ ! -d "${MODS_DIR}/modio-$mod_id" || "${UPDATE_MODS_ON_START:-false}" = "true" ]]; then

                local api_url="$MODIO_API_URL/games/5289/mods/${mod_id}?api_key=$MODIO_API_KEY"
                local modio_download_url="$(curl -fsSL "$api_url" | jq -r '.modfile.download.binary_url // empty')"

                if [[ -n "${modio_download_url}" ]]; then
                    if curl -fsSL -o "/tmp/$mod_id.zip" "$modio_download_url"; then
                        rm -rf "${MODS_DIR}/modio-$mod_id"
                        unzip -q "/tmp/$mod_id.zip" -d "$MODS_DIR/modio-$mod_id"
                    else
                        LogInfo "Failed to download Mod.io mod $mod_id, keeping the existing copy"
                    fi
                    rm /tmp/$mod_id.zip
                else
                    LogError "Mod.io: No download found for mod $mod_id. Check the ID and API details."
                fi
            fi
        done
    fi

    do_sync_modio_mods
}

create_backup() {
    LogAction "Creating backup of save"

    if [ ! -d "$SAVES_DIR/worlds" ]; then
        LogWarn "Worlds does not exist yet, skipping backup"
        return 1
    fi

    mkdir -p $BACKUPS_DIR
    local timestamp; timestamp=$(date +%Y%m%d-%H%M%S)
    local name="backup-${timestamp}.tar.gz"
    if tar -czf "$BACKUPS_DIR/$name" -C $SAVES_DIR .; then
        LogInfo "Backup created at $name"
    else
        LogError "Backup failed"
        rm -f "$BACKUPS_DIR/$name"
        return 1
    fi
}

rotate_backups() {
    local BACKUPS_TO_KEEP=${BACKUPS_TO_KEEP:-5}
    ls -1t "$BACKUPS_DIR"/backup-*.tar.gz 2>/dev/null \
        | tail -n "+$((BACKUPS_TO_KEEP + 1))" | xargs -r rm -f --
}

create_rotate_backup() {
    create_backup
    rotate_backups
}

rotate_logs() {
    LogAction "Rotating Logs"
    if [[ -s "$LOG_FILE" ]]; then
        mv "$LOG_FILE" "$SERVER_DIR/core-keeper-$(date +%F_%H%M%S).log"
        ls -1t "$SERVER_DIR"/core-keeper-*.log | tail -n "+$((LOG_KEEP + 1))" | xargs -r rm --
    fi
    : > "$LOG_FILE"
}