# Inception

> *This project has been created as part of the 42 curriculum by
> mlakhdar.*

## Description

Inception is a System Administration project from the 42 curriculum
focused on building a production-like web infrastructure using Docker
and Docker Compose. Every service runs in its own Debian Bookworm
container and communicates over an isolated Docker network. Persistent
data is stored using Docker named volumes.

### Infrastructure

-   NGINX (TLS 1.2/1.3)
-   WordPress + PHP-FPM
-   MariaDB
-   Redis (bonus)
-   FTP server (bonus)
-   Adminer (bonus)
-   cAdvisor (bonus)
-   Static Website (bonus)

## Repository Layout

``` text
.
├── Makefile
├── secrets/            # password files (git-ignored, created by `make secrets`)
└── srcs
    ├── .env            # non-sensitive configuration (git-ignored)
    ├── .env.example
    ├── docker-compose.yml
    └── requirements
        ├── mariadb
        ├── nginx
        ├── wordpress
        └── bonus
            ├── adminer
            ├── cadvisor
            ├── ftp
            ├── redis
            └── static_website
```

## Architecture

``` mermaid
flowchart TD
Browser-->NGINX
NGINX-->WordPress
WordPress-->MariaDB
WordPress-->Redis
FTP-->WordPress
Adminer-->MariaDB
cAdvisor-->Docker
```

## Services

### NGINX

-   Single public entry point.
-   HTTPS only.
-   Reverse proxy for PHP-FPM.

### WordPress

-   Runs PHP-FPM.
-   Application files stored in a persistent volume.
-   Connects to MariaDB and Redis.

### MariaDB

-   Dedicated database container.
-   Persistent database volume.

### Redis

-   Object cache for WordPress.

### FTP

-   Access to the WordPress volume.

### Adminer

-   Database administration interface.

### cAdvisor

-   Docker container monitoring.

### Static Website

-   A small landing page served by NGINX at `https://mlakhdar.42.fr/portfolio/`.
-   It introduces me and links to my personal portfolio:
    [lakhdar.me](https://lakhdar.me).

## Build

``` bash
make
```

## Useful Commands

``` bash
make            # create .env, secrets and data dirs, build and start everything
make up
make down
make env        # create srcs/.env from srcs/.env.example
make secrets    # create missing password files in ./secrets
make clean      # remove containers
make fclean     # remove this project's containers, images, volumes and ~/data
make help       # list all targets
docker compose ps
docker compose logs
docker compose exec nginx bash
docker volume ls
docker network ls
```

## Data Persistence

Two Docker named volumes persist: - WordPress files - MariaDB database

## Networking

Two Docker bridge networks:

-   `inception`: nginx, wordpress and the bonus services that publish a port.
-   `backend` (`internal: true`): mariadb and redis. It has no route to the
    host or the internet, so the databases cannot be reached from outside.
    wordpress and adminer are connected to both networks.

Only NGINX is reachable from the outside on port 443 (plus FTP on 21).
Adminer and cAdvisor only listen on `127.0.0.1`.

## Security

-   HTTPS only (TLSv1.2 / TLSv1.3) through NGINX on port 443.
-   Passwords are stored as **Docker secrets** (`secrets/*.txt`), not
    environment variables, so they do not appear in `docker inspect`.
-   `.env` only holds non-sensitive configuration (domain, usernames...).
-   `secrets/` and `.env` are git-ignored: credentials are never committed.
-   Redis is protected by a password (also a Docker secret).
-   MariaDB and Redis live on an internal network, unreachable from outside.
-   Adminer and cAdvisor are bound to `127.0.0.1` only.
-   NGINX hides its version and sends security headers (HSTS, `nosniff`,
    `X-Frame-Options`, `Referrer-Policy`); hidden files (`.git`, `.htaccess`)
    are denied.
-   Dedicated containers for every service.

## Reliability & Performance

-   **Healthchecks** on every service; containers start in order
    (`depends_on: condition: service_healthy`):
    mariadb + redis → wordpress → nginx.
-   **NGINX**: gzip compression, TLS session cache, `sendfile`, keepalive,
    7-day browser cache for static assets.
-   **PHP**: OPcache enabled; uploads up to 64M.
-   **WordPress** cached in Redis, and downloaded at image build time
    (no download at first start).
-   **Smaller images**: `--no-install-recommends` and apt cache removed.

Details: see the *Hardening* section of [DEV_DOC.md](DEV_DOC.md).

## Design Choices

### Virtual Machine vs Docker

  VM                Docker
  ----------------- ---------------
  Full OS           Shared kernel
  Higher overhead   Lightweight
  Slower startup    Fast startup

### Secrets vs Environment Variables

Environment variables are convenient for configuration, but they are
visible to anyone who can run `docker inspect`, they appear in
`/proc/<pid>/environ` and they are inherited by every child process.

Docker secrets are files mounted read-only at `/run/secrets/<name>`, and
only in the containers that list them. This project uses:

- `.env` for configuration (domain, database name, usernames, Redis host).
- Docker secrets for every password; each entrypoint reads them with
  `PASS="$(cat /run/secrets/<name>)"`.

| Secret file                    | Used by            | Purpose                    |
|--------------------------------|--------------------|----------------------------|
| `secrets/db_password.txt`      | mariadb, wordpress | MariaDB user password      |
| `secrets/db_root_password.txt` | mariadb            | MariaDB root password      |
| `secrets/wp_admin_password.txt`| wordpress          | WordPress admin password   |
| `secrets/wp_user_password.txt` | wordpress          | WordPress author password  |
| `secrets/ftp_password.txt`     | ftp                | FTP user password          |
| `secrets/redis_password.txt`   | redis, wordpress   | Redis password (`requirepass`) |

### Docker Network vs Host Network

A bridge network isolates containers while allowing controlled
communication. Host networking removes isolation. This project goes one
step further with an `internal` network for the databases.

### Volumes vs Bind Mounts

Named volumes are managed by Docker and ideal for persistent application
data. Bind mounts map host directories directly and are better suited to
development.

## AI Usage

AI was used to: - Review Docker concepts. - Explain networking. -
Improve documentation. - Brainstorm architecture.

All implementation, debugging, testing, and final validation were
manually reviewed and understood.

## Learning Outcomes

-   Docker
-   Docker Compose
-   Reverse proxies
-   TLS
-   PHP-FPM
-   MariaDB
-   Container networking
-   Persistent storage
-   Linux system administration

## Resources

-   https://docs.docker.com
-   https://nginx.org
-   https://mariadb.org
-   https://wordpress.org
-   https://redis.io
-   https://www.php.net

## License

Educational project for the 42 curriculum.
