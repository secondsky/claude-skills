# Package Manager Security Hardening

Per-package-manager security configuration for JavaScript/TypeScript ecosystems covering post-install scripts, protocol restrictions, deterministic installs, centralized catalogs, and tarball/lockfile inspection.

## npm (11.10+ / 12)

### Lifecycle Scripts & Fetch/Protocol Controls

```ini
# .npmrc — project-level
ignore-scripts=true
allow-git=none
min-release-age=7
```

```bash
# Global config
npm config set ignore-scripts true
npm config set allow-git none

# Strictest per-command protocol controls (May 2026+ npm 11.x / v12)
npm install \
  --ignore-scripts \
  --allow-git=none \
  --allow-file=none \
  --allow-remote=none \
  --allow-directory=none \
  <package>
```

Key 2026 npm hardening features:
- **npm v12 (GA July 2026)**: Moves toward default-off lifecycle scripts with an explicit `allowScripts` allowlist in `package.json`.
- **Protocol restrictions (May 2026+)**: `--allow-file=none`, `--allow-remote=none`, `--allow-directory=none`, and `--allow-git=none` block exotic dependency sources (local file paths, arbitrary remote tarballs, directory links, and git URLs whose `.npmrc` could re-enable scripts).
- **CLI version floor**: Older npm (`< 11.10.0`) silently ignores unknown `.npmrc` keys. Enforce `"packageManager": "npm@11.10.0"` and `devEngines` in `package.json` so CI and developers fail fast on outdated clients.

### Deterministic Installs

```bash
# CI/CD — strict lockfile adherence
npm ci
npm ci --omit=dev

# Never use `npm install` in CI
```

`npm ci`:
- Deletes `node_modules` before installing
- Requires `package-lock.json` to exist
- Fails if lockfile is out of sync with `package.json`
- Installs exact versions from the lockfile only

### Lockfile Validation & `npm audit signatures` Limitations

```bash
npm install --save-dev lockfile-lint

npx lockfile-lint \
  --path package-lock.json \
  --type npm \
  --allowed-hosts npm \
  --validate-https
```

```bash
# Verify registry ECDSA signatures on installed tarballs
npm audit signatures
```

**Important limitation of `npm audit signatures`**:
`npm audit signatures` only verifies that a tarball was signed by the npm registry at publish time. **It does NOT verify code intent, maintainer identity, or whether a CI pipeline/maintainer account was compromised** (e.g., Shai-Hulud or ChainDrop). Always pair it with cooldowns, script blocking, and tarball diffing.

## pnpm (10.21+ / 11)

### Post-Install Script Control

pnpm disables postinstall scripts by default since v10.0. Configure an explicit allowlist and fail on unreviewed scripts:

```yaml
# pnpm-workspace.yaml
allowBuilds:
  esbuild: true
  fsevents: true
  sharp: true
  core-js: false

# Hard error on unreviewed scripts (pnpm 10.3+)
strictDepBuilds: true
```

### Trust Policy (pnpm 10.21+)

Detect when a package's publish-time trust level has decreased — an early signal of account or CI compromise:

```yaml
# pnpm-workspace.yaml
trustPolicy: no-downgrade

# Allow specific known exceptions
trustPolicyExclude:
  - 'chokidar@4.0.3'
  - 'webpack@4.47.0 || 5.102.1'

# Ignore check for packages published >30 days ago (pnpm 10.27+)
trustPolicyIgnoreAfter: 43200  # minutes
```

Trust levels (strongest -> weakest):
1. Trusted Publisher (OIDC / GitHub Actions / GitLab CI)
2. Provenance (npm provenance attestation)
3. Signatures (registry signature)
4. No evidence

### Block Exotic Transitive Dependencies (pnpm 10.26+)

```yaml
# pnpm-workspace.yaml
blockExoticSubdeps: true
```

Prevents transitive dependencies from using git repositories or direct tarball URLs. Only direct dependencies in `package.json` may use exotic sources.

### Centralized Version Catalogs (`catalog:`)

Define shared dependency versions once in `pnpm-workspace.yaml` to eliminate version drift across monorepo packages and enable single-source security updates:

```yaml
# pnpm-workspace.yaml
catalog:
  react: ^19.1.0
  typescript: ^5.8.2
  zod: ^3.24.2
```

Reference in any workspace `package.json`:

```json
{
  "dependencies": {
    "react": "catalog:",
    "zod": "catalog:"
  }
}
```

### Deterministic Installs & Cooldown

```yaml
# pnpm-workspace.yaml
minimumReleaseAge: 10080  # 7 days in minutes
minimumReleaseAgeStrict: true
minimumReleaseAgeExclude:
  - '@types/react'
  - typescript
```

```bash
# Frozen lockfile (CI)
pnpm install --frozen-lockfile
```

pnpm is inherently more resistant to lockfile injection: it does not store arbitrary modifiable tarball URLs that bypass integrity checks and refuses to install lockfile entries not declared in `package.json`.

## Bun (1.3+)

### Post-Install Script Control

Bun disables postinstall scripts by default and maintains an internal default-allow list for safe native binaries. Explicitly permit additional packages via `trustedDependencies` in `package.json`:

```json
{
  "trustedDependencies": [
    "esbuild",
    "sharp"
  ]
}
```

### Deterministic Installs & Cooldown

```toml
# bunfig.toml
[install]
minimumReleaseAge = 604800  # 7 days in seconds
minimumReleaseAgeExcludes = ["@types/bun", "typescript"]
```

```bash
# Frozen lockfile mode (CI)
bun install --frozen-lockfile
```

### Bun Lockfile Limitation & Pairing

Bun uses `bun.lock` (text-based JSONC, default since v1.2) or `bun.lockb` (legacy binary). **`lockfile-lint` does not support Bun lockfile formats.**
To compensate in CI, pair `bun install --frozen-lockfile` with:
- **OSV-Scanner v2**: `osv-scanner scan --lockfile=bun.lock`
- **Socket CLI**: `socket scan create --report` (supports `bun.lock`)

## Yarn (4.10+ / 4.12+)

### Disable Lifecycle Scripts

```yaml
# .yarnrc.yml
enableScripts: false
```

Allow specific packages that require build scripts in `package.json`:

```json
{
  "dependenciesMeta": {
    "esbuild": { "built": true },
    "sharp": { "built": true }
  }
}
```

### Scoped HTTPS Registries & HTTP Blocklist

Prevent dependency confusion and plaintext registry downgrades in `.yarnrc.yml`:

```yaml
# .yarnrc.yml
unsafeHttpWhitelist: []

npmScopes:
  my-org:
    npmRegistryServer: "https://npm.pkg.github.com"
    npmAlwaysAuth: true
```

### Deterministic Installs & Cooldown

```yaml
# .yarnrc.yml
npmMinimalAgeGate: "7d"
npmPreapprovedPackages:
  - "@types/react"
  - "typescript"
```

```bash
# Validate lockfile and cache did not mutate
yarn install --immutable --immutable-cache
```

### Lockfile Validation

```bash
npx lockfile-lint \
  --path yarn.lock \
  --type yarn \
  --allowed-hosts npm yarn \
  --validate-https
```

## Deno

### Deterministic Installs & Permission Flags

```bash
# Frozen lockfile install
deno install --frozen

# Restrict runtime network/env permissions explicitly (never blanket -A in production)
deno run --allow-net=api.example.com --allow-env=PORT main.ts
```

Commit `deno.lock` to version control. Deno caches remote modules with integrity hashes verified against `deno.lock`.

## Auditable Script Allowlist with `@lavamoat/allow-scripts`

For npm or Yarn Classic projects that require some post-install scripts, use `@lavamoat/allow-scripts` to maintain an explicit, git-reviewed allowlist in `package.json`:

```bash
# Install as dev dependency
npm install --save-dev @lavamoat/allow-scripts

# Generate initial allowlist from current dependency tree
npx allow-scripts auto

# Run only allowed scripts after `npm ci --ignore-scripts`
npx allow-scripts
```

Review every `"lavamoat": { "allowScripts": { ... } }` diff in PRs just like a lockfile change.

## Tarball & Lockfile Diff Inspection Playbook

Because `--ignore-scripts` does not stop import-time payloads (e.g., `chalk`/`debug` runtime hijacks) and provenance does not prevent compromised CI pipelines (ChainDrop), inspect suspicious or major upgrades manually and in CI:

### 1. Preview & Unpack Tarball

```bash
# List all files in the published tarball without installing
npm pack <pkg>@<new-version> --dry-run

# Download and unpack into an isolated directory
mkdir -p /tmp/pkg-audit && npm pack <pkg>@<new-version> --pack-destination /tmp/pkg-audit
tar -xzf /tmp/pkg-audit/<pkg>-<new-version>.tgz -C /tmp/pkg-audit
```

### 2. Diff Published Versions

```bash
# Compare exact published contents between current and target versions
npm diff --diff=<pkg>@<old-version> --diff=<pkg>@<new-version>
```

### 3. Check `package.json` & Entrypoints

Inspect `/tmp/pkg-audit/package/package.json` for:
- Unexpected `scripts` (`preinstall`, `install`, `postinstall`, `prepare`)
- Changed `main`, `module`, `exports`, or `bin` entrypoints pointing to new/minified files
- Added `gypfile: true` or `binding.gyp` native build hooks

### 4. Scan for Obfuscation, Execution & Egress

```bash
# Scan unpacked package for dynamic execution, shell spawning, base64 payloads, and env harvesting
grep -rnE "eval\(|new Function|child_process|execSync|spawnSync|Buffer\.from\(.*base64|process\.env|https?://|net\.connect" /tmp/pkg-audit/package/
```

### 5. Diff Lockfile URLs & Integrity Hashes

When reviewing a dependency PR, verify that:
- `resolved` URLs point only to your approved registry (`https://registry.npmjs.org/...` or your internal mirror) — never unexpected third-party hosts, `git+ssh://`, or `http://`
- `integrity` uses `sha512-...` (never downgraded to `sha1-...` or omitted)
- No unexpected transitive packages were added for a minor/patch bump

## Cross-PM Cheat Sheet

| Feature | npm (11.10+ / 12) | Bun (1.3+) | pnpm (10.21+ / 11) | Yarn (4.10+ / 4.12+) | Deno |
|---------|-------------------|------------|--------------------|----------------------|------|
| Disable scripts | `ignore-scripts=true` (v12 default off) | Default off | Default off + `strictDepBuilds: true` | `enableScripts: false` | N/A |
| Script allowlist | `allowScripts` (v12) / `@lavamoat/allow-scripts` | `trustedDependencies` | `allowBuilds` | `dependenciesMeta` (`built: true`) | N/A |
| Protocol controls | `allow-git=none`, `--allow-file=none`, `--allow-remote=none` | N/A | `blockExoticSubdeps: true` | `unsafeHttpWhitelist: []` | `--allow-net=...` |
| Frozen install | `npm ci` | `--frozen-lockfile` | `--frozen-lockfile` | `--immutable --immutable-cache` | `--frozen` |
| Cooldown | `min-release-age` (days) | `minimumReleaseAge` (sec) | `minimumReleaseAge` (min) | `npmMinimalAgeGate` (`"7d"`) | N/A |
| Trust policy | `npm audit signatures` (sig only) | N/A | `trustPolicy: no-downgrade` | N/A | Lockfile integrity |
| Monorepo catalog | Workspaces | Workspaces | `catalog:` in `pnpm-workspace.yaml` | Constraints / catalogs | Workspaces |
| Lockfile lint | `lockfile-lint` | Not supported (use OSV-Scanner v2 / Socket) | `lockfile-lint` | `lockfile-lint` | N/A |
| Lockfile to commit | `package-lock.json` | `bun.lock` | `pnpm-lock.yaml` | `yarn.lock` | `deno.lock` |

## Committing Lockfiles

Always commit lockfiles to version control:

```bash
git add package-lock.json      # npm
git add bun.lock                # Bun
git add pnpm-lock.yaml          # pnpm
git add yarn.lock               # Yarn
git add deno.lock               # Deno
```

Never add lockfiles to `.gitignore`. They are the source of truth for reproducible installs.
