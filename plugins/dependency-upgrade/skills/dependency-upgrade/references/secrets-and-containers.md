# Dev Environment Hardening: Secrets & Containers

Isolate dependency execution, harden CI runners, lock down credential files, and protect sensitive data from supply chain attacks.

## Dev Containers

Running `npm install` on a host machine exposes the entire system to malicious packages. Dev containers limit blast radius. Always pin container images to immutable `@sha256:...` digests rather than mutable tags.

### Basic Setup

Create `.devcontainer/devcontainer.json`:

```json
{
  "name": "Node.js Dev Container",
  "image": "mcr.microsoft.com/devcontainers/javascript-node:24@sha256:0000000000000000000000000000000000000000000000000000000000000000",
  "features": {
    "ghcr.io/devcontainers/features/1password:1": {}
  },
  "postCreateCommand": "npm ci",
  "customizations": {
    "vscode": {
      "extensions": ["dbaeumer.vscode-eslint"]
    }
  }
}
```

### Hardened Setup

```jsonc
{
  "name": "Node.js Hardened Dev Container",
  // Replace with the verified SHA256 digest for your base image
  "image": "mcr.microsoft.com/devcontainers/javascript-node:24@sha256:0000000000000000000000000000000000000000000000000000000000000000",
  "runArgs": [
    "--security-opt=no-new-privileges:true",
    "--cap-drop=ALL",
    "--cap-add=CHOWN",
    "--cap-add=SETUID",
    "--cap-add=SETGID"
  ],
  "containerEnv": {
    "NODE_OPTIONS": "--disable-proto=delete"
  },
  "postCreateCommand": "npm ci"
}
```

Security controls:
- **Digest-pinned base image (`@sha256:...`)** — prevents upstream tag-mutability attacks (resolve the current digest with `docker buildx imagetools inspect <image>:<tag>`).
- `no-new-privileges:true` — prevents privilege escalation.
- `--cap-drop=ALL` — drops all Linux capabilities.
- Minimal capabilities added back: `CHOWN`, `SETUID`, `SETGID` (needed for npm).
- `--disable-proto=delete` — hardens JavaScript prototype chain.

### What This Prevents

When a malicious package executes during `npm install`:
- **Without container**: Access to all files, SSH keys, env vars, other projects
- **With container**: Confined to container filesystem, no host access

## Ephemeral CI Runner Patterns

Never persist long-lived self-hosted runners across untrusted pull requests. A compromised PR install or lifecycle script can plant backdoors in `~/.bashrc`, runner hooks, or global caches that execute on subsequent release jobs.

- **GitHub Actions:** Use **GitHub-hosted ephemeral runners** (`ubuntu-latest`) or **Actions Runner Controller (ARC)** configured in ephemeral single-job mode (each pod is destroyed after one job).
- **Azure DevOps:** Use **Microsoft-hosted agents** or **Azure Managed DevOps Pools** configured for **stateless single-use VMs** (fresh VM per job, destroyed immediately on completion).
- **CI Container Jobs:** Pin `container:` images in GitHub Actions and Azure Pipelines to immutable `@sha256:...` digests.

## Linux Credential & Cache File Permissions

Lock down local and runner credential files so other local users or unprivileged processes cannot read registry tokens, and **never commit plaintext PATs** in repository-tracked `.npmrc`, `NuGet.config`, or `.pypirc` files:

```bash
# Enforce owner-only read/write (0600) on credential files
for cred_file in \
  "$HOME/.npmrc" \
  "$HOME/.netrc" \
  "$HOME/.pypirc" \
  "$HOME/.nuget/NuGet/NuGet.Config"; do
  if [ -f "$cred_file" ]; then
    chmod 600 "$cred_file"
  fi
done
```

## Post-Build Agent Cache Purging

On shared or self-hosted runners where ephemeral VMs are not yet enforced, purge global package caches in an `always()` post-build cleanup step to prevent cross-job cache poisoning and credential leakage:

```bash
# Run in an always() post-build cleanup step on shared runners
rm -rf \
  "$HOME/.npm" \
  "$HOME/.pnpm-store" \
  "$HOME/.nuget/packages" \
  "$HOME/.cache/uv" \
  "$HOME/.cargo/registry"
```

## Secrets Management

### The Problem with .env Files

Plaintext secrets in `.env` files are accessible to any code running in the process:

```bash
# DANGEROUS — plaintext secrets
DATABASE_PASSWORD=my-secret-password
API_KEY=sk-1234567890abcdef
```

Supply chain attacks can read `process.env` or scan for `.env` files on the filesystem.

### 1Password CLI Integration

```bash
# Install 1Password CLI
brew install 1password-cli

# Use secret references in .env
DATABASE_PASSWORD=op://vault/database/password
API_KEY=op://vault/project/api-key

# Run with secret injection
op run -- npm start

# With explicit env file
op run --env-file="./.env" -- node --env-file="./.env" server.js
```

Secret references are resolved at runtime with additional authentication (Touch ID on macOS). The actual secret values never exist in files.

### Infisical Integration

```bash
# Install Infisical CLI
brew install infisical

# Use secret references
DATABASE_PASSWORD=infisical://project/env/api-key

# Run with secret injection
infisical run -- npm start
```

### Bun-Specific Notes

```bash
# Bun supports .env files natively
# Use with secret manager:
op run -- bun run dev

# Bun also supports --env-file flag
op run -- bun --env-file=./.env run dev
```

## Resources

- [Do Not Use Secrets in Environment Variables](https://www.nodejs-security.com/blog/do-not-use-secrets-in-environment-variables-and-here-is-how-to-do-it-better)
- [1Password Secrets Automation](https://developer.1password.com/docs/cli/get-started/)
- [Infisical Getting Started](https://infisical.com/blog/stop-using-env-files)
- [Dev Containers with 1Password for Node.js](https://www.nodejs-security.com/blog/mitigate-supply-chain-security-with-devcontainers-and-1password-for-nodejs-local-development)
