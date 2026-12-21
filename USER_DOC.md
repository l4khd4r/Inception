# USER_DOC.md

# User Documentation

## Purpose

This document explains how to use, manage, and verify the Inception
infrastructure as an end user or evaluator.

------------------------------------------------------------------------

# Overview

The Inception stack provides a complete web infrastructure built with
Docker.

## Available Services

  Service          Description
  ---------------- --------------------------------------------
  NGINX            HTTPS reverse proxy and public entry point
  WordPress        Website and content management system
  MariaDB          Database used by WordPress
  Redis            WordPress object cache
  FTP              Remote access to WordPress files
  Adminer          Web interface for MariaDB
  cAdvisor         Container monitoring dashboard
  Static Website   Additional static web content

------------------------------------------------------------------------

# Starting the Project

From the repository root:

``` bash
make
```

This command builds the Docker images and starts the infrastructure.

You can also use:

``` bash
make up
```

------------------------------------------------------------------------

# Stopping the Project

To stop the containers:

``` bash
make down
```

To remove the containers:

``` bash
make clean
```

To remove this project's containers, images, volumes **and the stored
data** in `~/data` (WordPress files and database):

``` bash
make fclean
```

------------------------------------------------------------------------

# Accessing the Website

## Main Website

Open your browser and navigate to:

``` text
https://mlakhdar.42.fr
```

Example:

``` text
https://mlakhdar.42.fr
```

Make sure your `/etc/hosts` file contains:

``` text
127.0.0.1 mlakhdar.42.fr
```

Replace `mlakhdar` with your own 42 login if necessary.

> Always use `https://mlakhdar.42.fr`, not `https://localhost`. WordPress
> loads its CSS/JS from the configured domain, so through `localhost` the
> page appears without styling. Accept the self-signed certificate warning
> once for `mlakhdar.42.fr`.

------------------------------------------------------------------------

# WordPress Administration Panel

Access the WordPress dashboard:

``` text
https://mlakhdar.42.fr/wp-admin
```

Log in with `WORDPRESS_ADMIN_USER` from `srcs/.env` and the password in
`secrets/wp_admin_password.txt`.

------------------------------------------------------------------------

# Adminer Access

Adminer allows database administration through the browser.

Example URL:

``` text
http://localhost:8080
```

If Adminer is exposed on a separate route or port in your
implementation, use the appropriate address.

Use the following information:

-   System: MariaDB
-   Server: mariadb
-   Username: `MARIADB_USER` in `srcs/.env`
-   Password: content of `secrets/db_password.txt`
-   Database: `MARIADB_DATABASE` in `srcs/.env`

------------------------------------------------------------------------

# FTP Access

FTP allows direct access to WordPress files.

Example connection:

``` text
Host: mlakhdar.42.fr or localhost
Port: 21
Protocol: FTP
Encryption: Explicit FTP over TLS (if configured)
Username: FTP_USER in srcs/.env
Password: content of secrets/ftp_password.txt
```

Recommended clients:

-   FileZilla
-   WinSCP
-   lftp

------------------------------------------------------------------------

# cAdvisor Monitoring

Access the monitoring interface to inspect running containers, CPU
usage, memory usage, and network statistics.


``` text
http://localhost:8081
```

cAdvisor (like Adminer) only listens on `127.0.0.1`: it is reachable from
the machine running the project, not from other computers.

------------------------------------------------------------------------

# Static Website

The bonus static website is a landing page served directly by NGINX.
It presents me and links to my personal portfolio,
[lakhdar.me](https://lakhdar.me).


``` text
https://mlakhdar.42.fr/portfolio
```


------------------------------------------------------------------------

# Credentials Management

Usernames and other settings are in `srcs/.env`. **Passwords are not in
`.env`**: they are Docker secrets, one file per password in `secrets/`.

| Secret file                    | Used by            | Purpose                    |
|--------------------------------|--------------------|----------------------------|
| `secrets/db_password.txt`      | mariadb, wordpress | MariaDB user password      |
| `secrets/db_root_password.txt` | mariadb            | MariaDB root password      |
| `secrets/wp_admin_password.txt`| wordpress          | WordPress admin password   |
| `secrets/wp_user_password.txt` | wordpress          | WordPress author password  |
| `secrets/ftp_password.txt`     | ftp                | FTP user password          |
| `secrets/redis_password.txt`   | redis, wordpress   | Redis password (`requirepass`) |

-   They are created by `make secrets` (run automatically by `make`).
-   To read one: `cat secrets/wp_admin_password.txt`
-   Inside a container they are available at `/run/secrets/<name>`.
-   To change one: edit the file, then run `make re`. This wipes the data,
    because passwords are only applied on first setup.

Never commit `.env` or `secrets/` to Git (both are git-ignored).

------------------------------------------------------------------------

# Verifying Services

## Check running containers

``` bash
docker compose -f srcs/docker-compose.yml ps
```

Expected services:

-   nginx
-   wordpress
-   mariadb
-   redis
-   ftp
-   adminer
-   cadvisor

Each one should show `Up ... (healthy)`. Services start in order:
mariadb and redis first, then wordpress, then nginx. On the very first
start WordPress needs a minute to install; `(health: starting)` is normal
during that time.

------------------------------------------------------------------------

## Check logs

All logs:

``` bash
docker compose -f srcs/docker-compose.yml logs
```

Specific service:

``` bash
docker compose -f srcs/docker-compose.yml logs nginx
```

Follow logs:

``` bash
docker compose -f srcs/docker-compose.yml logs -f
```

------------------------------------------------------------------------

# Common Tasks

## Restart a service

``` bash
docker compose -f srcs/docker-compose.yml restart wordpress
```

## Enter a container shell

``` bash
docker compose -f srcs/docker-compose.yml exec wordpress bash
```

## List volumes

``` bash
docker volume ls
```

## List networks

``` bash
docker network ls
```

------------------------------------------------------------------------

# Troubleshooting

## Website not accessible

Check:

-   NGINX container is running
-   Port 443 is exposed
-   `/etc/hosts` is configured correctly
-   TLS certificate was generated

------------------------------------------------------------------------

## WordPress setup page appears repeatedly

Check:

-   MariaDB is running
-   Database credentials are correct
-   WordPress volume permissions

------------------------------------------------------------------------

## 502 Bad Gateway

Verify:

-   PHP-FPM is running
-   NGINX FastCGI configuration is correct
-   `docker ps` shows wordpress as `(healthy)`; nginx waits for it

------------------------------------------------------------------------

## FTP cannot connect

Check:

-   FTP container status
-   Passive ports configuration
-   Firewall settings
-   User credentials

------------------------------------------------------------------------

## Redis cache not working

Verify:

-   Redis container is running and `(healthy)`
-   WordPress Redis plugin is enabled:
    `docker exec wordpress wp redis status --allow-root`
-   Redis host is set to `redis`
-   Redis requires a password (`secrets/redis_password.txt`):
    `docker exec redis redis-cli -a "$(cat secrets/redis_password.txt)" ping`

------------------------------------------------------------------------

# Useful Commands

``` bash
make
make up
make down
make clean
make re
```

------------------------------------------------------------------------

# Conclusion

This document is intended to help evaluators, administrators, and end
users quickly understand how to operate the Inception infrastructure and
verify that all services are functioning correctly.
