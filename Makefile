COMPOSE ?= docker compose
COMPOSE_LOCAL := $(COMPOSE) -f docker-compose.local.yml
COMPOSE_ENTERPRISE := $(COMPOSE) -f docker-compose.enterprise.yml

.PHONY: up down logs build up-local down-local logs-local smoke \
	enterprise-seed up-enterprise down-enterprise logs-enterprise smoke-enterprise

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

# Substitute POSTGRES_PASSWORD into the enterprise gateway seed.
enterprise-seed:
	@test -n "$${POSTGRES_PASSWORD}" || (echo "POSTGRES_PASSWORD is required (see .env.example)" >&2; exit 1)
	@sed "s/__POSTGRES_PASSWORD__/$${POSTGRES_PASSWORD}/g" \
		conf/gateway.enterprise.yaml.tpl > conf/gateway.enterprise.yaml
	@echo "wrote conf/gateway.enterprise.yaml"

up-enterprise: enterprise-seed
	$(COMPOSE_ENTERPRISE) up --build -d

down-enterprise:
	$(COMPOSE_ENTERPRISE) down -v

logs-enterprise:
	$(COMPOSE_ENTERPRISE) logs -f pulsegw-cp pulsegw-dp

smoke-enterprise:
	@test -n "$${PULSEGW_ADMIN_TOKEN}" || (echo "PULSEGW_ADMIN_TOKEN is required" >&2; exit 1)
	@curl -fsS -H "Authorization: Bearer $${PULSEGW_ADMIN_TOKEN}" \
		http://127.0.0.1:9180/admin/health | tee /dev/stderr | grep -q '"status":"ok"'
	@curl -fsS http://127.0.0.1:8080/get >/dev/null
	@curl -fsS -H "Authorization: Bearer $${PULSEGW_ADMIN_TOKEN}" \
		http://127.0.0.1:9180/admin/config | tee /dev/stderr | grep -q '"backend":"postgres"'
	@curl -fsS -H "Authorization: Bearer $${PULSEGW_ADMIN_TOKEN}" \
		http://127.0.0.1:9180/admin/config/versions | tee /dev/stderr | grep -q '"version"'
	@curl -fsS -H "Authorization: Bearer $${PULSEGW_ADMIN_TOKEN}" \
		http://127.0.0.1:9180/admin/ha | tee /dev/stderr | grep -q '"is_leader":true'
	@curl -fsS -H "Authorization: Bearer $${PULSEGW_ADMIN_TOKEN}" \
		http://127.0.0.1:9180/admin/tenants/acme | tee /dev/stderr | grep -q '"id":"acme"'
	@curl -fsS -H "Authorization: Bearer $${PULSEGW_ADMIN_TOKEN}" \
		http://127.0.0.1:9181/admin/health | tee /dev/stderr | grep -q '"status":"ok"'
	@code=$$(curl -s -o /dev/null -w '%{http_code}' -X POST \
		-H "Authorization: Bearer $${PULSEGW_ADMIN_TOKEN}" \
		-H "Content-Type: application/json" \
		-d '{}' http://127.0.0.1:9181/admin/routes); \
		test "$$code" != "200" || (echo "DP should not accept route mutations (got $$code)" >&2; exit 1)
	@echo "smoke-enterprise ok"
