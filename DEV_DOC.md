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
cp srcs/.env.example srcs/.env
```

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

Containers communicate through an isolated Docker bridge network.

Only NGINX exposes HTTPS.

Services communicate internally using service names.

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
