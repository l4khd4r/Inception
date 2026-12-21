# DEV_DOC.md

# Developer Documentation

## Purpose

This document explains how to build, configure, debug, and maintain the
Inception project.

## Project Overview

The infrastructure is composed of isolated Debian-based Docker
containers orchestrated with Docker Compose.

Services:

-   nginx
-   wordpress (PHP-FPM)
-   mariadb
-   redis
-   ftp
-   adminer
-   cadvisor
-   static website

------------------------------------------------------------------------

# Prerequisites

Install:

-   Docker Engine
-   Docker Compose
-   GNU Make

Recommended:

-   Debian 12 VM
-   Git

------------------------------------------------------------------------

# Repository Structure

``` text
Makefile
secrets/              # password files, git-ignored
srcs/
    .env              # configuration, git-ignored
    .env.example
    docker-compose.yml
    requirements/
```

Each service has its own Dockerfile.

------------------------------------------------------------------------

# Environment Configuration

Configuration is split in two: plain settings in `.env`, passwords in
Docker secrets.

## 1. `srcs/.env` (non-sensitive)

``` bash
make env
```

This copies `srcs/.env.example` to `srcs/.env` and sets `PROJECT_ROOT` to
your home directory. It never overwrites an existing `.env`, and `make up`
runs it automatically. Edit the file afterwards if needed.

It contains:

-   DOMAIN_NAME
-   MARIADB_DATABASE, MARIADB_USER
-   WORDPRESS_URL, WORDPRESS_TITLE
-   WORDPRESS_ADMIN_USER, WORDPRESS_ADMIN_EMAIL (the admin username must not
    contain `admin` / `administrator`)
-   WORDPRESS_USER, WORDPRESS_USER_EMAIL
-   REDIS_HOST, REDIS_PORT
-   FTP_USER

## 2. `secrets/` (passwords)

``` bash
make secrets
```

This creates one file per password (mode `600`, folder `700`). A missing
file gets a random password; if an old `*_PASSWORD=` line is still in
`.env`, its value is migrated instead. `make up` runs this automatically.

| Secret file                    | Used by            | Purpose                    |
|--------------------------------|--------------------|----------------------------|
| `secrets/db_password.txt`      | mariadb, wordpress | MariaDB user password      |
| `secrets/db_root_password.txt` | mariadb            | MariaDB root password      |
| `secrets/wp_admin_password.txt`| wordpress          | WordPress admin password   |
| `secrets/wp_user_password.txt` | wordpress          | WordPress author password  |
| `secrets/ftp_password.txt`     | ftp                | FTP user password          |
| `secrets/redis_password.txt`   | redis, wordpress   | Redis password (`requirepass`) |

In `docker-compose.yml`, the top-level `secrets:` block points to these
files, and each service lists only the secrets it needs. Inside the
container they are mounted at `/run/secrets/<name>` and read by the
entrypoint scripts:

``` bash
MARIADB_PASSWORD="$(cat /run/secrets/db_password)"
```

To change a password, edit the file and recreate the stack from scratch
(`make re`), because MariaDB and WordPress only apply passwords on first
setup.

Never commit `.env` or `secrets/` (both are in `.gitignore`).

------------------------------------------------------------------------

# Build

``` bash
make
```

This builds every image locally.

------------------------------------------------------------------------

# Start

``` bash
make up
```

or

``` bash
docker compose -f srcs/docker-compose.yml up -d
```

------------------------------------------------------------------------

# Stop

``` bash
make down
```

------------------------------------------------------------------------

# Remove Everything

``` bash
make clean     # remove the containers
make fclean    # also remove this project's images, volumes and ~/data
```

`fclean` only touches this project: other images and volumes on the
machine are left alone. The data in `~/data` belongs to root/mysql, so it
is deleted from inside a temporary container (no `sudo` needed).

------------------------------------------------------------------------

# Useful Commands

List containers

``` bash
docker compose ps
```

Logs

``` bash
docker compose logs
```

Specific logs

``` bash
docker compose logs nginx
```

Enter container

``` bash
docker compose exec nginx bash
```

Images

``` bash
docker images
```

Volumes

``` bash
docker volume ls
```

Networks

``` bash
docker network ls
```

Inspect

``` bash
docker inspect <container>
```

------------------------------------------------------------------------

# Development Workflow

1.  Modify configuration.
2.  Rebuild image if Dockerfile changes.
3.  Restart affected service.
4.  Verify logs.
5.  Test functionality.

------------------------------------------------------------------------

# Persistent Data

MariaDB uses a Docker named volume.

WordPress files use another named volume.

Deleting containers does not remove volumes.

------------------------------------------------------------------------

# Networking

Containers talk to each other by service name (Docker's internal DNS,
e.g. `wordpress:9000`, `mariadb:3306`), over two networks:

``` text
                 host :443        host 127.0.0.1:8080 / :8081     host :21
                    │                         │                      │
  ┌─ inception (bridge) ──────────────────────┼──────────────────────┼─┐
  │  nginx ──fastcgi:9000──▶ wordpress     adminer    cadvisor      ftp │
  └───────────────────────────────┼───────────┼────────────────────────┘
  ┌─ backend (bridge, internal: true) ────────┼────────────────────────┐
  │                           wordpress    adminer                     │
  │                               │  └────┬───┘                        │
  │                             redis   mariadb                        │
  └────────────────────────────────────────────────────────────────────┘
```

| Network     | Members                                   | Why                                   |
|-------------|-------------------------------------------|---------------------------------------|
| `inception` | nginx, wordpress, adminer, cadvisor, ftp  | Services that publish a port          |
| `backend`   | wordpress, adminer, mariadb, redis        | `internal: true`: no host / internet  |

Published ports:

| Port                   | Service  | Reachable from     |
|------------------------|----------|--------------------|
| `443`                  | nginx    | everywhere         |
| `21`, `30000-30009`    | ftp      | everywhere         |
| `127.0.0.1:8080`       | adminer  | this machine only  |
| `127.0.0.1:8081`       | cadvisor | this machine only  |

------------------------------------------------------------------------

# Hardening: Security & Performance

## Secrets

All passwords are Docker secrets (see *Environment Configuration*). They
never appear in `docker inspect`, in `/proc/<pid>/environ` or in git.

## Healthchecks and start order

Every service has a `healthcheck`, so `docker ps` shows `(healthy)`:

| Service   | Check                                                  |
|-----------|--------------------------------------------------------|
| mariadb   | `mariadb -h 127.0.0.1 -u$MARIADB_USER -p<secret> -e 'SELECT 1'` |
| redis     | `redis-cli -a <secret> ping` returns `PONG`            |
| wordpress | TCP connect to `127.0.0.1:9000` (php-fpm)              |
| nginx     | TCP connect to `127.0.0.1:443`                         |
| ftp       | TCP connect to `127.0.0.1:21`                          |
| adminer   | `wget http://127.0.0.1:8080/`                          |
| cadvisor  | `curl http://127.0.0.1:8080/healthz`                   |

`depends_on: condition: service_healthy` makes them start in order:

``` text
mariadb + redis (healthy) → wordpress (healthy) → nginx
mariadb (healthy)         → adminer
```

Bash's `/dev/tcp` is used where the image has no curl, so nothing extra
is installed just for the check.

MariaDB's first-setup server runs with `--skip-networking`: nothing can
connect over TCP until the users and passwords exist, so the healthcheck
(which uses TCP) can only pass on the final server.

## MariaDB

-   Temporary init server without networking (see above).
-   `/tmp/init.sql` (contains passwords) is deleted right after use.
-   Only on the `backend` network.

## Redis

-   `requirepass` set from `secrets/redis_password.txt`. `redis.conf` can't
    read files, so `tools/entrypoint.sh` builds the final config in
    `/run/redis.conf` (mode 600) at start.
-   WordPress gets it through `WP_REDIS_PASSWORD`, written to
    `wp-config.php` with `wp config set` on every start.
-   Only on the `backend` network.

## NGINX

Security:

-   TLSv1.2 / TLSv1.3 only, `ssl_prefer_server_ciphers on`.
-   `server_tokens off`: the version is not shown in headers / error pages.
-   Headers: `Strict-Transport-Security`, `X-Content-Type-Options: nosniff`,
    `X-Frame-Options: SAMEORIGIN`, `Referrer-Policy`.
-   `location ~ /\.` denies hidden files (`.git`, `.htaccess`, ...).
-   `try_files $uri =404` before passing `.php` to php-fpm: only existing
    files are executed.
-   `include mime.types`: files are sent with the right `Content-Type`.

Performance:

-   `gzip` for text, CSS, JS, JSON, SVG.
-   `ssl_session_cache`: returning clients skip the full TLS handshake.
-   `sendfile`, `tcp_nopush`, `keepalive_timeout`.
-   `expires 7d` on static assets (CSS, JS, images, fonts).
-   `client_max_body_size 64M` for media uploads.

## PHP-FPM / WordPress

-   OPcache installed (compiled PHP is kept in memory).
-   `upload_max_filesize` / `post_max_size` 64M (matches NGINX),
    `memory_limit` 256M (in `conf/www.conf`).
-   Redis object cache (redis-cache plugin).
-   WordPress is downloaded at **build time** into `/usr/src/wordpress`, in
    an early layer, and copied into the volume on first start. Startup no
    longer needs the network, and changing the package list doesn't
    re-download WordPress.

## Images

-   `--no-install-recommends` on every `apt install` (only what's needed;
    `ca-certificates` and `php-opcache` added explicitly).
-   `rm -rf /var/lib/apt/lists/*` in the same layer.
-   Compare with `docker images`.

## Quick checks

``` bash
docker ps                                            # all (healthy)
curl -skI https://mlakhdar.42.fr | grep -iE 'server|strict|x-'
curl -sk -H 'Accept-Encoding: gzip' -I https://mlakhdar.42.fr | grep -i encoding
docker exec redis redis-cli ping                     # NOAUTH: password required
docker exec wordpress wp redis status --allow-root   # Status: Connected
docker inspect mariadb | grep -i password            # nothing
```

------------------------------------------------------------------------

# Container Responsibilities

## nginx

-   TLS termination
-   Reverse proxy
-   Static files

## wordpress

-   PHP-FPM
-   WordPress installation

## mariadb

-   Database initialization
-   Persistent storage

## redis

-   Object cache

## ftp

-   File transfer

## adminer

-   Database management

## cadvisor

-   Container monitoring

------------------------------------------------------------------------

# Debugging

Restart one service

``` bash
docker compose restart wordpress
```

Follow logs

``` bash
docker compose logs -f
```

Shell

``` bash
docker compose exec mariadb bash
```

Database

``` bash
mysql -u root -p
```

------------------------------------------------------------------------

# Common Problems

## NGINX returns 502

Check:

-   PHP-FPM running
-   FastCGI configuration

## WordPress cannot connect to MariaDB

Verify:

-   credentials
-   service name
-   network

## Redis not working

Check plugin configuration.

## FTP login fails

Verify:

-   user exists
-   volume mounted
-   passive ports

------------------------------------------------------------------------

# Makefile

Typical targets:

-   make
-   make up
-   make down
-   make env
-   make secrets
-   make clean
-   make fclean
-   make re
-   make help

------------------------------------------------------------------------

# Docker Best Practices

-   One service per container.
-   No latest tags.
-   No passwords in Dockerfiles.
-   Passwords as Docker secrets, configuration as environment variables.
-   Keep containers stateless.
-   Store persistent data in Docker volumes.

------------------------------------------------------------------------

# Validation Checklist

-   Images build locally.
-   HTTPS works.
-   WordPress loads.
-   MariaDB persists.
-   Redis active.
-   FTP works.
-   Adminer connects.
-   cAdvisor reachable.
-   No hardcoded credentials.
