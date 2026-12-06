# PulseGW Docker

Docker images and Compose stacks for [PulseGW](https://github.com/PulseGW/PulseGW) and [PulseGW-Admin](https://github.com/PulseGW/PulseGW-Admin).

## Quick start

```bash
cp .env.example .env
# Required — no insecure default token
echo "PULSEGW_ADMIN_TOKEN=$(openssl rand -hex 32)" >> .env
echo "REDIS_PASSWORD=$(openssl rand -hex 16)" >> .env
echo "PULSEGW_DEMO_API_KEY=$(openssl rand -hex 16)" >> .env
docker compose up --build
```

| Port | Service |
|------|---------|
| `8080` | PulseGW proxy |
| `9180` | PulseGW Admin API |
| `8081` | Admin UI |

```bash
source .env
curl -H "Authorization: Bearer $PULSEGW_ADMIN_TOKEN" http://127.0.0.1:9180/admin/health
curl http://127.0.0.1:8080/get
curl -H "X-API-Key: $PULSEGW_DEMO_API_KEY" http://127.0.0.1:8080/headers
```

Admin UI: http://127.0.0.1:8081 — paste `$PULSEGW_ADMIN_TOKEN`.

## Local workspace build

When this repo sits next to `PulseGW` and `PulseGW-Admin` (Cursor multi-root workspace):

```bash
docker compose -f docker-compose.local.yml up --build
# or
make up-local
```

## Enterprise demo pack

Postgres config persist + split control/data plane + Redis rate-limit + demo tenant quotas.

```bash
cp .env.example .env
echo "PULSEGW_ADMIN_TOKEN=$(openssl rand -hex 32)" >> .env
echo "REDIS_PASSWORD=$(openssl rand -hex 16)" >> .env
echo "POSTGRES_PASSWORD=$(openssl rand -hex 16)" >> .env
echo "PULSEGW_DEMO_API_KEY=$(openssl rand -hex 16)" >> .env
set -a && source .env && set +a
make up-enterprise
make smoke-enterprise
```

| Port | Service |
|------|---------|
| `8080` | Data-plane proxy |
| `9180` | Control-plane Admin API |
| `9181` | Data-plane observability Admin |
| `8081` | Admin UI |

Seed config: [`conf/gateway.enterprise.yaml.tpl`](conf/gateway.enterprise.yaml.tpl) → `make enterprise-seed` writes `conf/gateway.enterprise.yaml` (gitignored). Schema for `pulsegw_config_versions` is created automatically on CP start.

Optional multi-CP HA: uncomment `admin.ha` in the seed and mount a shared volume at `lease_path`.

## Images

| Dockerfile | Purpose |
|------------|---------|
| `Dockerfile` | Gateway from Git (`PULSEGW_GIT_REF`) |
| `Dockerfile.local` | Gateway from local `../PulseGW` context |
| `Dockerfile.admin` | Admin UI from Git |
| `Dockerfile.admin.local` | Admin UI from local `../PulseGW-Admin` |

Published images (on `v*` tags, sources checked out at the **same tag**):

- `ghcr.io/keremzytn/pulsegw:0.1.0` (also `:latest` on tag builds)
- `ghcr.io/keremzytn/pulsegw-admin:0.1.0`

Manual republish:

```bash
gh workflow run publish.yml -R PulseGW/PulseGW-Docker \
  -f tag=0.1.0 -f source_ref=v0.1.0
```

`PulseGW-Admin` is private, so the publish workflow needs a repository secret `GH_PAT` (classic PAT with `repo` scope) to check out the Admin source. Without it only the public gateway image can be built.

## Config

Default gateway config: [`conf/gateway.yaml`](conf/gateway.yaml).

- Admin listens on `0.0.0.0:9180` (required inside containers).
- Demo upstream is Compose service `httpbin`.
- Override by mounting another YAML onto `/etc/pulsegw/gateway.yaml`.
- Enterprise seed: [`conf/gateway.enterprise.yaml.tpl`](conf/gateway.enterprise.yaml.tpl).

## Make targets

```bash
make up                 # git-based compose
make up-local           # sibling source trees
make up-enterprise      # Postgres + split CP/DP demo
make smoke              # health + /get
make smoke-enterprise   # persist backend + tenants + DP surface
make down / make down-local / make down-enterprise
```

## License

Apache-2.0
