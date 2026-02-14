.PHONY: build-docker push-docker start-dev-env up down clean-dev-env

# ---- Configurable variables (override with: make VAR=value) ------------------
APP_DIR ?= .
APP_PATH_ABS := $(abspath $(APP_DIR))

APP_NAME ?= $(shell if [ -f "$(APP_PATH_ABS)/composer.json" ]; then awk -F '"' '/"name"[[:space:]]*:/ {print $$4; exit}' "$(APP_PATH_ABS)/composer.json"; fi)
APP_SLUG ?= $(word 2,$(subst /, ,$(APP_NAME)))
APP_DB_SLUG := $(subst -,_,$(APP_SLUG))

DOCKER_IMAGE_REPO ?= $(shell cat resources/docker/IMAGE-NAME)
DOCKER_IMAGE_VERSION ?= latest-amd64
DOCKER_IMAGE ?= $(DOCKER_IMAGE_REPO):$(DOCKER_IMAGE_VERSION)
ifneq ($(strip $(docker_image)),)
  DOCKER_IMAGE := $(docker_image)
endif

DEV_CONTAINER_NAME ?= $(notdir $(APP_PATH_ABS))-runtime
DEV_REDIS_CONTAINER_NAME ?= $(DEV_CONTAINER_NAME)-redis
DEV_MYSQL_CONTAINER_NAME ?= $(DEV_CONTAINER_NAME)-mysql
DEV_MYSQL_VOLUME_NAME ?= $(DEV_CONTAINER_NAME)-mysql-data
DEV_NODE_MODULES_VOLUME_NAME ?= $(DEV_CONTAINER_NAME)-node-modules
DEV_NETWORK_NAME ?= $(DEV_CONTAINER_NAME)-net
REDIS_IMAGE ?= redis:7-alpine
MYSQL_IMAGE ?= mysql:8.4
MYSQL_DATABASE ?= $(APP_DB_SLUG)_dev
MYSQL_USER ?= $(APP_DB_SLUG)
MYSQL_PASSWORD ?= $(APP_DB_SLUG)
MYSQL_ROOT_PASSWORD ?= root
MYSQL_PORT ?= 3129
APP_PORT ?= 8000
VITE_PORT ?= 5173

MEM_LIMIT ?= 4g
RUNTIME_PLATFORM ?= linux/amd64

build-docker:
	./resources/docker/build.sh

push-docker:
	./resources/docker/push.sh

start-dev-env: up
	@set -e; \
	APP_CONTAINER_ID=$$(docker ps --filter "name=^/$(DEV_CONTAINER_NAME)$$" --format '{{.ID}}' | head -n 1); \
	if [ -z "$$APP_CONTAINER_ID" ]; then \
	  echo "No running app container found. Run 'make up' again."; \
	  exit 1; \
	fi; \
	if docker exec "$$APP_CONTAINER_ID" bash -lc "test -x /app/resources/docker/init-dev-env.sh"; then \
	  docker exec "$$APP_CONTAINER_ID" bash -lc "/app/resources/docker/init-dev-env.sh"; \
	else \
	  echo "init-dev-env.sh not found; skipping."; \
	fi; \
	echo "Dev environment is ready: http://localhost:$(APP_PORT)"

up:
	@set -e; \
	command -v docker >/dev/null 2>&1 || { echo "docker is required"; exit 1; }; \
	docker version >/dev/null 2>&1 || { echo "docker engine not running"; exit 1; }; \
	if ! docker image inspect "$(DOCKER_IMAGE)" >/dev/null 2>&1; then \
	  echo "Docker image not found: $(DOCKER_IMAGE). Run 'make build-docker' or set docker_image=..."; \
	  exit 1; \
	fi; \
	ENV_FILE="$(APP_PATH_ABS)/.env"; \
	if [ -f "$(APP_PATH_ABS)/.env.example" ] && [ ! -f "$$ENV_FILE" ]; then \
	  cp "$(APP_PATH_ABS)/.env.example" "$$ENV_FILE"; \
	fi; \
	if [ -f "$$ENV_FILE" ]; then \
	  update_env() { \
	    key="$$1"; value="$$2"; \
	    if grep -qE "^#?$$key=" "$$ENV_FILE"; then \
	      perl -pi -e "s/^#?$$key=.*/$$key=$$value/" "$$ENV_FILE"; \
	    else \
	      echo "$$key=$$value" >> "$$ENV_FILE"; \
	    fi; \
	  }; \
	  update_env DB_CONNECTION mysql; \
	  update_env DB_HOST mysql; \
	  update_env DB_PORT 3306; \
	  update_env DB_DATABASE "$(MYSQL_DATABASE)"; \
	  update_env DB_USERNAME "$(MYSQL_USER)"; \
	  update_env DB_PASSWORD "$(MYSQL_PASSWORD)"; \
	fi; \
	docker network inspect "$(DEV_NETWORK_NAME)" >/dev/null 2>&1 || docker network create "$(DEV_NETWORK_NAME)" >/dev/null; \
	docker volume inspect "$(DEV_NODE_MODULES_VOLUME_NAME)" >/dev/null 2>&1 || docker volume create "$(DEV_NODE_MODULES_VOLUME_NAME)" >/dev/null; \
	CADDY_MOUNT=""; \
	if [ -f "$(APP_PATH_ABS)/Caddyfile" ]; then \
	  CADDY_MOUNT="-v $(APP_PATH_ABS)/Caddyfile:/etc/frankenphp/Caddyfile:ro"; \
	fi; \
	if ! docker ps --filter "name=^/$(DEV_REDIS_CONTAINER_NAME)$$" --format '{{.ID}}' | grep -q .; then \
	  docker rm -f "$(DEV_REDIS_CONTAINER_NAME)" >/dev/null 2>&1 || true; \
	  docker run -d --rm --name "$(DEV_REDIS_CONTAINER_NAME)" --network "$(DEV_NETWORK_NAME)" --network-alias redis \
	    $(REDIS_IMAGE) redis-server --save "" --appendonly no >/dev/null; \
	fi; \
	if ! docker ps --filter "name=^/$(DEV_MYSQL_CONTAINER_NAME)$$" --format '{{.ID}}' | grep -q .; then \
	  docker rm -f "$(DEV_MYSQL_CONTAINER_NAME)" >/dev/null 2>&1 || true; \
	  docker run -d --rm --name "$(DEV_MYSQL_CONTAINER_NAME)" --network "$(DEV_NETWORK_NAME)" --network-alias mysql \
	    -e MYSQL_ROOT_PASSWORD="$(MYSQL_ROOT_PASSWORD)" \
	    -e MYSQL_DATABASE="$(MYSQL_DATABASE)" \
	    -e MYSQL_USER="$(MYSQL_USER)" \
	    -e MYSQL_PASSWORD="$(MYSQL_PASSWORD)" \
	    $(if $(MYSQL_PORT),-p $(MYSQL_PORT):3306,) \
	    -v "$(DEV_MYSQL_VOLUME_NAME)":/var/lib/mysql \
	    $(MYSQL_IMAGE) >/dev/null; \
	fi; \
	if ! docker ps --filter "name=^/$(DEV_CONTAINER_NAME)$$" --format '{{.ID}}' | grep -q .; then \
	  docker rm -f "$(DEV_CONTAINER_NAME)" >/dev/null 2>&1 || true; \
	  docker run -d $(if $(RUNTIME_PLATFORM),--platform $(RUNTIME_PLATFORM),) $(if $(MEM_LIMIT),--memory=$(MEM_LIMIT) --memory-swap=$(MEM_LIMIT),) --rm --privileged \
	    --name "$(DEV_CONTAINER_NAME)" --network "$(DEV_NETWORK_NAME)" \
	    -u $$(id -u):$$(id -g) \
	    -e CACHE_STORE="redis" \
	    -e REDIS_HOST="redis" \
	    -v "$(APP_PATH_ABS)":/app -w /app \
	    -v "$(DEV_NODE_MODULES_VOLUME_NAME)":/app/node_modules \
	    $$CADDY_MOUNT \
	    -p $(APP_PORT):8000 \
	    -p $(VITE_PORT):$(VITE_PORT) \
	    $(DOCKER_IMAGE) bash -lc "if [ ! -x node_modules/.bin/vite ]; then echo \"Installing node dependencies\"; npm install; fi; npm run dev -- --host 0.0.0.0 --port $(VITE_PORT) --strictPort & exec frankenphp run --config /etc/frankenphp/Caddyfile --adapter caddyfile" >/dev/null; \
	fi; \
	APP_CONTAINER_ID=$$(docker ps --filter "name=^/$(DEV_CONTAINER_NAME)$$" --format '{{.ID}}' | head -n 1); \
	if [ -z "$$APP_CONTAINER_ID" ]; then \
	  echo "No running app container found. Run 'make up' again."; \
	  exit 1; \
	fi; \
	HOST_UID=$$(id -u); HOST_GID=$$(id -g); \
	docker exec -u 0 "$$APP_CONTAINER_ID" bash -lc "mkdir -p /app/node_modules /app/.npm-cache /app/.composer && chown -R $$HOST_UID:$$HOST_GID /app/node_modules /app/.npm-cache /app/.composer" >/dev/null 2>&1 || true; \
	MYSQL_ID=$$(docker ps --filter "name=^/$(DEV_MYSQL_CONTAINER_NAME)$$" --format '{{.ID}}' | head -n 1); \
	if [ -z "$$MYSQL_ID" ]; then \
	  echo "No running MySQL container found. Run 'make up' again."; \
	  exit 1; \
	fi; \
	if [ -f "$$ENV_FILE" ]; then \
	  if ! grep -qE "^APP_KEY=.+" "$$ENV_FILE"; then \
	    echo "Generating APP_KEY"; \
	    docker exec "$$APP_CONTAINER_ID" bash -lc "php artisan key:generate"; \
	  fi; \
	fi; \
	echo "Waiting for MySQL to be ready..."; \
	for i in $$(seq 1 30); do \
	  if docker exec "$(DEV_MYSQL_CONTAINER_NAME)" mysqladmin ping -h "127.0.0.1" -uroot -p"$(MYSQL_ROOT_PASSWORD)" --silent >/dev/null 2>&1; then \
	    break; \
	  fi; \
	  sleep 2; \
	done; \
	if ! docker exec "$(DEV_MYSQL_CONTAINER_NAME)" mysqladmin ping -h "127.0.0.1" -uroot -p"$(MYSQL_ROOT_PASSWORD)" --silent >/dev/null 2>&1; then \
	  echo "MySQL did not become ready in time."; \
	  exit 1; \
	fi; \
	DB_EXISTS=$$(docker exec "$(DEV_MYSQL_CONTAINER_NAME)" mysql -h "127.0.0.1" -uroot -p"$(MYSQL_ROOT_PASSWORD)" -Nse "SELECT SCHEMA_NAME FROM INFORMATION_SCHEMA.SCHEMATA WHERE SCHEMA_NAME='$(MYSQL_DATABASE)'"); \
	if [ -z "$$DB_EXISTS" ]; then \
	  echo "Creating database $(MYSQL_DATABASE)"; \
	  docker exec "$(DEV_MYSQL_CONTAINER_NAME)" mysql -h "127.0.0.1" -uroot -p"$(MYSQL_ROOT_PASSWORD)" -e "CREATE DATABASE IF NOT EXISTS $(MYSQL_DATABASE) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"; \
	fi; \
	MIGRATIONS_TABLE=$$(docker exec "$(DEV_MYSQL_CONTAINER_NAME)" mysql -h "127.0.0.1" -uroot -p"$(MYSQL_ROOT_PASSWORD)" -Nse "SELECT COUNT(*) FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_SCHEMA='$(MYSQL_DATABASE)' AND TABLE_NAME='migrations'"); \
	NEED_MIGRATE=0; \
	if [ "$$MIGRATIONS_TABLE" -eq 0 ]; then \
	  NEED_MIGRATE=1; \
	else \
	  MIGRATIONS_COUNT=$$(docker exec "$(DEV_MYSQL_CONTAINER_NAME)" mysql -h "127.0.0.1" -uroot -p"$(MYSQL_ROOT_PASSWORD)" -D "$(MYSQL_DATABASE)" -Nse "SELECT COUNT(*) FROM migrations"); \
	  if [ "$$MIGRATIONS_COUNT" -eq 0 ]; then \
	    NEED_MIGRATE=1; \
	  fi; \
	fi; \
	if [ "$$NEED_MIGRATE" -eq 1 ]; then \
	  echo "Running migrations"; \
	  docker exec "$$APP_CONTAINER_ID" bash -lc "php artisan migrate"; \
	fi; \
	echo "App:   http://localhost:$(APP_PORT)"; \
	echo "Vite:  http://localhost:$(VITE_PORT)"; \
	echo "Redis: $(DEV_REDIS_CONTAINER_NAME) (network alias: redis)"; \
	echo "MySQL: $(DEV_MYSQL_CONTAINER_NAME) (network alias: mysql)"

down:
	@set -e; \
	docker stop "$(DEV_CONTAINER_NAME)" >/dev/null 2>&1 || true; \
	docker stop "$(DEV_REDIS_CONTAINER_NAME)" >/dev/null 2>&1 || true; \
	docker stop "$(DEV_MYSQL_CONTAINER_NAME)" >/dev/null 2>&1 || true; \
	docker network rm "$(DEV_NETWORK_NAME)" >/dev/null 2>&1 || true; \
	echo "Stopped app/redis/mysql containers"

clean-dev-env: down
	@docker volume rm -f "$(DEV_MYSQL_VOLUME_NAME)" >/dev/null 2>&1 || true
	@docker volume rm -f "$(DEV_NODE_MODULES_VOLUME_NAME)" >/dev/null 2>&1 || true
	@echo "Cleaned dev environment"
