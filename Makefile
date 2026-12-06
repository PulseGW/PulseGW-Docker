COMPOSE ?= docker compose
COMPOSE_LOCAL := $(COMPOSE) -f docker-compose.local.yml

.PHONY: up down logs build up-local down-local logs-local smoke

up:
	$(COMPOSE) up --build -d

down:
	$(COMPOSE) down

logs:
	$(COMPOSE) logs -f pulsegw

build:
	$(COMPOSE) build

up-local:
	$(COMPOSE_LOCAL) up --build -d

down-local:
	$(COMPOSE_LOCAL) down

logs-local:
	$(COMPOSE_LOCAL) logs -f pulsegw

smoke:
	@test -n "$${PULSEGW_ADMIN_TOKEN}" || (echo "PULSEGW_ADMIN_TOKEN is required" >&2; exit 1)
	@curl -fsS -H "Authorization: Bearer $${PULSEGW_ADMIN_TOKEN}" \
		http://127.0.0.1:9180/admin/health | tee /dev/stderr | grep -q '"status":"ok"'
	@curl -fsS http://127.0.0.1:8080/get >/dev/null
	@echo "smoke ok"
