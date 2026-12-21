NAME        = inception
COMPOSE     = srcs/docker-compose.yml
COMPOSE_CMD = docker compose -f $(COMPOSE)

export PROJECT_ROOT := $(HOME)
export PORTFOLIO_DIR := $(CURDIR)/srcs/requirements/bonus/static_website

SECRETS_DIR = $(CURDIR)/secrets
ENV_FILE    = srcs/.env
# secret file name : variable in .env it is migrated from (if present)
SECRETS     = db_password:MARIADB_PASSWORD \
            db_root_password:MARIADB_ROOT_PASSWORD \
            wp_admin_password:WORDPRESS_ADMIN_PASSWORD \
            wp_user_password:WORDPRESS_USER_PASSWORD \
            ftp_password:FTP_PASSWORD \
            redis_password:REDIS_PASSWORD

DATA_DIR    = $(PROJECT_ROOT)/data
WP_DATA     = $(DATA_DIR)/wordpress
DB_DATA     = $(DATA_DIR)/mariadb

all: up

up: env directories secrets
	$(COMPOSE_CMD) up -d --build

build:
	$(COMPOSE_CMD) build

start:
	$(COMPOSE_CMD) start

stop:
	$(COMPOSE_CMD) stop

down:
	$(COMPOSE_CMD) down

logs:
	$(COMPOSE_CMD) logs -f

ps:
	$(COMPOSE_CMD) ps

restart: down up

directories:
	mkdir -p $(WP_DATA)
	mkdir -p $(DB_DATA)

# Create srcs/.env from srcs/.env.example (never overwrites an existing one).
# PROJECT_ROOT is set to the current user's home, so it works on any machine.
env:
	@if [ -f $(ENV_FILE) ]; then \
		echo "$(ENV_FILE) already exists, not touching it"; \
	else \
		sed 's|^PROJECT_ROOT=.*|PROJECT_ROOT=$(HOME)|' $(ENV_FILE).example > $(ENV_FILE); \
		chmod 600 $(ENV_FILE); \
		echo "created $(ENV_FILE) from $(ENV_FILE).example"; \
	fi

# Create one file per password in ./secrets (never committed).
# Reuses the old value from .env if it is still there, otherwise generates a random one.
secrets:
	@mkdir -p $(SECRETS_DIR) && chmod 700 $(SECRETS_DIR)
	@for pair in $(SECRETS); do \
		name=$${pair%%:*}; var=$${pair##*:}; file=$(SECRETS_DIR)/$$name.txt; \
		if [ ! -s $$file ]; then \
			val=$$(grep -s "^$$var=" $(ENV_FILE) | cut -d= -f2-); \
			[ -n "$$val" ] || val=$$(openssl rand -base64 18 | tr -d '/+='); \
			printf '%s' "$$val" > $$file; chmod 600 $$file; \
			echo "created secrets/$$name.txt"; \
		fi; \
	done

clean:
	$(COMPOSE_CMD) down --remove-orphans

# Remove only this project's containers, images, volumes and host data
# (data files belong to root/mysql, so delete them from inside a container: no sudo needed)
fclean: clean
	$(COMPOSE_CMD) down --rmi all --volumes --remove-orphans
	@if [ -d $(DATA_DIR) ]; then \
		docker run --rm -v $(DATA_DIR):/data debian:bookworm sh -c 'rm -rf /data/*'; \
		rmdir $(DATA_DIR) 2>/dev/null || true; \
	fi

re: fclean all

help:
	@echo "make / make up   build and start all services"
	@echo "make env         create srcs/.env from srcs/.env.example"
	@echo "make secrets     create missing password files in ./secrets"
	@echo "make build       build images only"
	@echo "make start|stop  start / stop existing containers"
	@echo "make down        stop and remove containers"
	@echo "make logs        follow logs"
	@echo "make ps          list containers"
	@echo "make restart     down + up"
	@echo "make clean       remove containers"
	@echo "make fclean      remove containers, images, volumes and $(DATA_DIR)"
	@echo "make re          fclean + up"

.PHONY: all up build start stop down logs ps restart directories env secrets clean fclean re help
