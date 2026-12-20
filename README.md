# opencode-jailed

A sandboxed Docker environment that runs the opencode coding agent with filesystem, privilege, and network isolation, routing all model traffic through a token-injecting nginx gateway.

## Prerequisites

- Docker Engine with Compose v2 (`docker compose`).
- Bash (to run `build.sh`).
- A provider API token, plus its host, path, and port.

## Build and run

1. Create and edit the environment file:
   ```sh
   rm -f .env
   cp env.template .env
   $EDITOR .env
   ```
   It is recommended to run `id -g` to retrieve the local user group and set `UID` accordingly in `.env`.
2. Build the agent image:
   ```sh
   ./build.sh
   ```
3. Start the stack:
   ```sh
   docker compose up -d
   ```
4. Open a shell in the agent container:
   ```sh
   docker compose exec opencode bash
   ```

## Configuration

### Environment variables

| Name | Required | Example | Purpose |
|------|----------|---------|---------|
| `COMPOSE_PROJECT_NAME` | No | `opencode-personal` | Compose project name; prefixes created resources. |
| `BASE_IMAGE` | Yes | `ubuntu:26.10` | Docker base image used for the build; passed as a build arg to `Dockerfile`. |
| `UID` | No | `1000` | User ID for the `opencode` user created in the image; passed as a build arg to `Dockerfile`. |
| `GATEWAY_ALLOWED_CIDR` | Yes | `10.42.42.0/24` | Drives both the internal network subnet and the gateway allow-list. |
| `API_PROVIDER_HOST` | Yes | `api.deepseek.com` | Upstream provider hostname. |
| `API_PROVIDER_PATH` | Yes | `v1/` | Path prefix prepended by the gateway; include the trailing slash. |
| `API_PROVIDER_PORT` | Yes | `443` | Upstream provider port. |
| `API_PROVIDER_TOKEN` | Yes | `<>` | Provider bearer token, injected only at the gateway. |

### Custom CA certificates

Drop CA files (`*.crt` or `*.pem`) into `gateway/certs/`. At gateway start they are merged into the system trust store, and nginx verifies the upstream against that bundle. Restart the gateway to apply changes. Only public CA certificates belong here, not private keys.

### Host filesystem

The agent container has no host project mount by default. To expose a host path, copy the template and edit it:

```sh
rm -f docker-compose.override.yml
cp docker-compose.override.yml.template docker-compose.override.yml
$EDITOR docker-compose.override.yml
```

```yaml
services:
  opencode:
    volumes:
      - /host/src:/workspace/src:ro
      - /host/scratch:/workspace/scratch:rw
```

Use `:ro` for read-only access and `:rw` to let the agent write. The agent can see and act on everything under any mount, so scope mounts to the minimum needed.

### opencode configuration

Mounted read-only; edits apply after the container is restarted.

- `opencode/opencode.json` — permissions, compaction, and provider selection (the provider points at the gateway); models are defined in the override file below.
- `opencode/agents/*.md` — agent definitions (currently `Orchestrator.md`).
- `opencode/cli.json` — CLI/UI preferences (V2 unified tui/kv config).

### Model configuration

Models are not hardcoded in the repository. Define them in the gitignored `opencode.override.json`, which is loaded via `OPENCODE_CONFIG`. Copy the template and edit it:

```sh
rm -f opencode.override.json
cp opencode.override.json.template opencode.override.json
$EDITOR opencode.override.json
```

```json
{
  "$schema": "https://opencode.ai",
  "providers": {
    "gw": {
      "models": {
        "full-model-name": {
          "name": "my-model-alias"
        }
      }
    }
  }
}
```

Keys under `providers.gw.models` are upstream model names passed to the gateway; `name` is the alias shown in opencode. Restart the container to apply changes.

### Gateway

- `GATEWAY_ALLOWED_CIDR` is the only source ACL.
- Upstream TLS verification is on against the system trust bundle, including any custom CAs.
- Timeouts and `worker_connections` are tunable in `gateway/nginx/nginx.conf`.

### Build versions

The base image is configured via the required `BASE_IMAGE` environment variable (for example, `ubuntu:26.10`), which `docker-compose.yml` passes as a build arg to the `Dockerfile`. There is no built-in default, so the build fails if `BASE_IMAGE` is unset. `NODE_RELEASE` and the `@opencode/cli` version are set in the `Dockerfile`. The image tag (`ubuntu-opencode-el`) is defined in `build.sh` and referenced by `docker-compose.yml`.
