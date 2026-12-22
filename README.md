<!-- markdownlint-disable-next-line -->
![marketing_assets_banner](https://github.com/user-attachments/assets/b8b4ae5c-06bb-46a7-8d94-903a04595036)
[![GitHub License](https://img.shields.io/github/license/indifferentbroccoli/core-keeper-server-docker?style=for-the-badge&color=6aa84f)](https://github.com/indifferentbroccoli/core-keeper-server-docker/blob/main/LICENSE)
[![GitHub Release](https://img.shields.io/github/v/release/indifferentbroccoli/core-keeper-server-docker?style=for-the-badge&color=6aa84f)](https://github.com/indifferentbroccoli/core-keeper-server-docker/releases)
[![GitHub Repo stars](https://img.shields.io/github/stars/indifferentbroccoli/core-keeper-server-docker?style=for-the-badge&color=6aa84f)](https://github.com/indifferentbroccoli/core-keeper-server-docker)
[![Discord](https://img.shields.io/discord/798321161082896395?style=for-the-badge&label=Discord&labelColor=5865F2&color=6aa84f)](https://discord.gg/indifferentbroccoli)
[![Docker Pulls](https://img.shields.io/docker/pulls/indifferentbroccoli/core-keeper-server-docker?style=for-the-badge&color=6aa84f)](https://hub.docker.com/r/indifferentbroccoli/core-keeper-server-docker)

Game server hosting

Fast RAM, high-speed internet

Eat lag for breakfast

[Try our Core Keeper server hosting free for 2 days!](https://indifferentbroccoli.com/core-keeper-server-hosting)

## Core Keeper Dedicated Server Docker

A Docker container for running a Core Keeper dedicated server. Server files are downloaded with [DepotDownloader](https://github.com/SteamRE/DepotDownloader), mods are downloaded from [Mod.io](https://mod.io/g/corekeeper) and [Steam Workshop](https://steamcommunity.com/app/1621690/workshop/).

## Server Requirements

| Resource | Minimum | Recommended |
|----------|---------|-------------|
| CPU      | 2cores  | 6+cores     |
| RAM      | 4GB     | 8+GB        |
| Storage  | 5GB     | 10+GB       |

## How to use

Copy the .env.example file to a new file called .env. Then use either `docker compose` or `docker run`

> [!IMPORTANT]
> The server runs as user and group 1000, not root. The folder you mount must be owned by that user, for example `sudo chown -R 1000:1000 ./core-keeper`.
> To use a different id, set `user: "1001:1001"` in docker compose or `--user 1001:1001` with docker run, and give your folder to that id instead.

### Docker compose

```yaml
services:
  core-keeper:
    platform: linux/amd64
    image: indifferentbroccoli/core-keeper-server-docker
    restart: unless-stopped
    container_name: core-keeper
    stop_grace_period: 30s
    ports:
      - 27015:27015/udp
      - 27016:27016/udp
    env_file:
      - .env
    volumes:
      - ./core-keeper:/home/steam/core-keeper
```

Then run:

```bash
docker compose up -d
```

### Docker Run

```bash
docker run -d \
    --restart unless-stopped \
    --name core-keeper \
    --stop-timeout 30 \
    -p 27015:27015/udp \
    -p 27016:27016/udp \
    --env-file .env \
    -v ./core-keeper:/home/steam/core-keeper \
    indifferentbroccoli/core-keeper-server-docker
```

## Environment Variables

| Variable                | Default                                    | Info                                                                                                     |
|-------------------------|--------------------------------------------|----------------------------------------------------------------------------------------------------------|
| WORLD_NAME              | Indifferent Broccoli Core Keeper Server    | Name of the server.                                                                                      |
| SERVER_PASSWORD         | ChangeMe                                   | Password required to join when connecting by ip. Randomized if unset.                                    |
| WORLD_SLOT              | 0                                          | World slot to load (0-29). Changing this doesn't delete the old world, but will load a different one.    |
| WORLD_SEED              |                                            | Only used when the world is first created.                                                               |
| WORLD_MODE              |                                            | Difficulty of the world. Normal, Hard, Creative or Casual                                                |
| MAX_PLAYERS             |                                            | Maximum number of players.                                                                               |
| GAME_ID                 |                                            | Set this to keep the same Game ID between restarts. 15-28 letters and numbers, without Y, y, x, 0 or O   |
| UPDATE_ON_START         | false                                      | Redownloads the game files on restart if true.                                                           |
| UPDATE_MODS_ON_START    | false                                      | Redownloads the mod files on restart if true.                                                            |
| BACKUPS_TO_KEEP         | 5                                          | Number of old backups to keep.                                                                           |
| LOG_KEEP                | 4                                          | Number of old logs to keep                                                                               |
| STEAM_MODS              |                                            | Every player needs the same mods and versions. Workshop IDs, separated by ;                              |
| MODIO_MODS              |                                            | Every player needs the same mods and versions. mod.io IDs, separated by ;  Needs both API settings below.|
| MODIO_API_URL           |                                            | Required for Mod.io Mods. API URL from [mod.io access](https://mod.io/me/access)                         |
| MODIO_API_KEY           |                                            | Required for Mod.io Mods. API Key from [mod.io access](https://mod.io/me/access)                         |

## Server Settings

Settings can be edited in the config file directly `./core-keeper/saves/ServerConfig.json`, however if they're set in the .env it will overwrite the config file. 

## Mods

Workshop or Mod.io IDs added to their respective variables will automatically download and load on start, once downloaded they will not update/download again unless `UPDATE_MODS_ON_START` is set to true. Mods Ids removed from .env will be automatically removed from the server. 

Mods can still be added/removed manually to the server in `./core-keeper/server-files/CoreKeeperServer_Data/StreamingAssets/Mods/`.

If you remove a Workshop or Mod.io mod manually and its ID is still in the .env it will be redownloaded on next restart. 

> [!WARNING]
> You should explicity declare mod dependencies, they will not download automatically.

## Mod.io API

The Mod.io API can be accessed by going to [mod.io access](https://mod.io/me/access), creating an account, and accepting the terms. At that point, you should have access to the API key where you can copy the API path and Key to your .env. 

![mod.io api](.github/assets/core-keeper-github-api.png)

## Backups

Automated backups are created on start using tar and saved to ./core-keeper/backups.

## Port Forwarding

Forward the following ports to your server:

* `27015/udp` - Game port
* `27016/udp` - Query port

## Support

For issues and questions:
* GitHub Issues: [Report an issue](https://github.com/indifferentbroccoli/core-keeper-server-docker/issues)
* Game Server Hosting: [indifferentbroccoli.com](https://indifferentbroccoli.com)
