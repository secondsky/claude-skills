# Cooldown Period Configuration Guide

Detailed configuration for delaying installation of newly published packages across all major package managers, ecosystems, and CI/CD tools.

## Why a Cooldown Period?

Newly released packages may contain malicious code that the community discovers within hours or days. A cooldown period prevents installing versions before they've been vetted.

> **CRITICAL RULE: Cooldowns apply to routine version updates ONLY — NEVER delay security updates.**
> Always allow security/CVE patches to bypass cooldowns or trigger immediately via dedicated vulnerability alerts. Never place `minimumReleaseAge` or a delayed `schedule` inside Renovate's `vulnerabilityAlerts` block.

**Recommended minimum: 7 days** — balances security with developer productivity.

| Period | Risk Level | Use Case |
|--------|-----------|----------|
| 3 days | Aggressive | Catches most typosquatting; may miss delayed discoveries |
| 7 days | Recommended | Good balance; catches most supply chain incidents |
| 14 days | Conservative | Critical/production systems |
| 21 days | Paranoid | Matches Snyk's built-in default |

## Package Manager Configuration

### npm (11.10+ / 12)

```ini
# .npmrc — project-level
min-release-age=7
min-release-age-exclude[]=@types/react
min-release-age-exclude[]=typescript
```

```bash
# Global config (all projects on machine)
npm config set min-release-age 7

# Per-command with dynamic date
npm install express --before="$(date -v -7d)"

# Per-command with specific ISO date
npm install express --before=2026-12-05
```

**Client-version floor gotcha (critical)**:
- Older npm versions (`< 11.10.0`) **silently ignore unknown `.npmrc` keys** like `min-release-age` and `min-release-age-exclude[]`.
- Enforce a minimum npm CLI floor in `package.json` using `packageManager` and `devEngines` so developers and CI fail fast if running an older client:
  ```json
  {
    "packageManager": "npm@11.10.0",
    "devEngines": {
      "packageManager": {
        "name": "npm",
        "version": ">=11.10.0",
        "onFail": "error"
      }
    }
  }
  ```
- **Renovate `--before` interaction**: When Renovate runs `npm` to update `package-lock.json` with `minimumReleaseAge`, it passes `--before=<timestamp>` internally. Ensure your `.npmrc` `min-release-age` does not conflict with security-patch PRs that intentionally bypass cooldowns.

### pnpm (10.16+ / 11)

```yaml
# pnpm-workspace.yaml
minimumReleaseAge: 10080  # 7 days (in minutes)
minimumReleaseAgeStrict: true  # Fail if no version satisfies the age gate (pnpm 10.22+)

# Packages that bypass the cooldown
minimumReleaseAgeExclude:
  - '@types/react'
  - typescript
```

The `minimumReleaseAge` value is in **minutes**:
- 3 days = `4320`
- 7 days = `10080`
- 14 days = `20160`
- 21 days = `30240`

**Client-version floor gotcha**: Older pnpm (`< 10.16.0`) ignores `minimumReleaseAge`. Pin `"packageManager": "pnpm@10.27.0"` (or `11.x`) in `package.json` and use Corepack or `manage-package-manager-versions=true` (pnpm's default).

### Bun (1.3+)

```toml
# bunfig.toml
[install]
# Only install versions published at least 7 days ago
minimumReleaseAge = 604800  # seconds (7 days)

# Packages that bypass the cooldown
minimumReleaseAgeExcludes = ["@types/bun", "typescript"]
```

The `minimumReleaseAge` value is in **seconds**:
- 3 days = `259200`
- 7 days = `604800`
- 14 days = `1209600`
- 21 days = `1814400`

**Client-version floor gotcha**: Bun `< 1.3.0` ignores `minimumReleaseAge`. Pin Bun version in CI (`oven-sh/setup-bun` with explicit `bun-version`) and `.bun-version`.

### Yarn (4.10+ / 4.12+)

```yaml
# .yarnrc.yml
# Only consider versions published at least 7 days ago
npmMinimalAgeGate: "7d"

# Packages that bypass the age gate (descriptors or glob patterns)
npmPreapprovedPackages:
  - "@types/react"
  - "typescript"
```

- Yarn 4.12+ accepts human-readable durations (`"3d"`, `"7d"`, `"1w"`, `"14d"`, `"21d"`) and defaults to `"1d"`.
- Yarn 4.10+ accepts an integer in **minutes** (e.g., `10080` for 7 days).
- Bypass for a single emergency security command with `--no-time-gate` on `yarn add` / `yarn up`.
- **Client-version floor gotcha**: Set `yarnPath` in `.yarnrc.yml` or `"packageManager": "yarn@4.12.0"` so all environments run the exact Yarn Berry version.

### Python `uv`

`uv` supports `exclude-newer` in `pyproject.toml`, `uv.toml`, or via CLI (`--exclude-newer`):

```toml
# pyproject.toml (or uv.toml)
[tool.uv]
# Relative duration (supported in modern uv) or fixed RFC 3339 timestamp
exclude-newer = "7 days"

# Per-package overrides (e.g., allow same-day security or internal packages)
[tool.uv.exclude-newer-package]
certifi = "0 days"
```

- Accepts relative durations (`"7 days"`, `"1 week"`, `"P7D"`) or RFC 3339 timestamps (`"2026-12-05T00:00:00Z"`).
- `exclude-newer-package` lets you exempt specific packages (similar to `minimumReleaseAgeExclude`).
- **Client-version floor gotcha**: Relative durations require a recent `uv` release (`>= 0.9.x`); older `uv` versions only accept RFC 3339 timestamps. Pin `uv` in CI (`astral-sh/setup-uv` with `version`) and `required-version` in `[tool.uv]`.

### Python `pip` (26.1+)

`pip` 26.1+ natively supports `--uploaded-prior-to` (and `PIP_UPLOADED_PRIOR_TO` env var) with ISO-8601 durations or dates:

```bash
# CLI flag (ISO-8601 duration: 7 days)
pip install --uploaded-prior-to P7D -r requirements.txt

# Environment variable (recommended for CI / Dev Containers)
export PIP_UPLOADED_PRIOR_TO=P7D
```

```ini
# pip.conf / pip.ini
[global]
uploaded-prior-to = P7D
```

- **Client-version floor gotcha**: `pip < 26.1` does not recognize `--uploaded-prior-to` and will fail with an unknown-option error. Enforce `pip>=26.1` in build images or use `uv` where possible.

### .NET / NuGet

NuGet's native `nuget.config` does not have a built-in client-side publish-age flag. Enforce cooldowns via:
1. **Private feed upstream promotion gates** (recommended for enterprise .NET): Configure Azure Artifacts, Artifactory, or ProGet upstream sources to promote packages into a `@Release` / vetted view only after 7 days (while allowing immediate promotion for security advisories).
2. **Renovate `minimumReleaseAge`** for `nuget` PRs (works natively against NuGet.org and Azure Artifacts feeds).

## CI/CD Tool Configuration

### Dependabot v2

```yaml
# .github/dependabot.yml
version: 2
updates:
  - package-ecosystem: "npm"
    directory: "/"
    schedule:
      interval: "weekly"
    # Wait 7 days after a new version is published before creating a PR
    cooldown:
      default-days: 7
      semver-major-days: 14
      semver-minor-days: 7
      semver-patch-days: 3
      exclude:
        - "@types/*"
        - "typescript"
    open-pull-requests-limit: 5
```

**Dependabot v2 cooldown rules & caveats**:
- **Valid range**: `1`–`90` days for `default-days`, `semver-major-days`, `semver-minor-days`, and `semver-patch-days`.
- **`include` / `exclude` limit**: Maximum of **150 items** combined per `updates` entry.
- **`github-actions` non-SemVer caveat**: For `package-ecosystem: "github-actions"`, actions commonly use commit SHAs or non-SemVer tags (like `v4`). Dependabot **only applies `default-days`** to `github-actions` — `semver-major-days`, `semver-minor-days`, and `semver-patch-days` do not apply.
- **Security updates**: Dependabot security update PRs automatically bypass `cooldown` so CVE fixes are never delayed.

### Renovate Bot

```json
{
  "$schema": "https://docs.renovatebot.com/renovate-schema.json",
  "extends": ["config:recommended"],
  "minimumReleaseAge": "7 days",
  "internalChecksFilter": "strict",
  "vulnerabilityAlerts": {
    "enabled": true,
    "labels": ["security"],
    "minimumReleaseAge": null
  },
  "packageRules": [
    {
      "matchUpdateTypes": ["minor", "patch"],
      "automerge": true,
      "minimumReleaseAge": "7 days"
    },
    {
      "matchUpdateTypes": ["major"],
      "automerge": false,
      "minimumReleaseAge": "14 days",
      "labels": ["major-update"]
    }
  ]
}
```

**Why `internalChecksFilter: "strict"` is required**:
Without `"internalChecksFilter": "strict"`, Renovate may create a PR immediately while `minimumReleaseAge` is still pending, leaving a noisy open PR with a failing/pending internal check that can confuse reviewers or trigger branch-protection churn. `"strict"` tells Renovate to **hold PR creation** until the release-age check passes.

**Never delay security updates**: Setting `"minimumReleaseAge": null` inside `vulnerabilityAlerts` ensures CVE fix PRs are opened immediately without waiting for the 7-day cooldown.

### Snyk

Snyk includes a built-in 21-day cooldown for automated routine upgrade PRs (and immediate PRs for security vulnerabilities). Adjust in Snyk's project upgrade settings if needed.

## Unit Conversion Reference

| Tool | Config Key | Unit | 3 Days | 7 Days | 14 Days | 21 Days |
|------|-----------|------|--------|--------|---------|---------|
| npm | `min-release-age` | Days | `3` | `7` | `14` | `21` |
| pnpm | `minimumReleaseAge` | Minutes | `4320` | `10080` | `20160` | `30240` |
| Bun | `minimumReleaseAge` | Seconds | `259200` | `604800` | `1209600` | `1814400` |
| Yarn (4.12+) | `npmMinimalAgeGate` | Duration string | `"3d"` | `"7d"` | `"14d"` | `"21d"` |
| Yarn (4.10+) | `npmMinimalAgeGate` | Minutes (int) | `4320` | `10080` | `20160` | `30240` |
| `uv` | `exclude-newer` | Duration string | `"3 days"` | `"7 days"` | `"14 days"` | `"21 days"` |
| `pip` (26.1+) | `--uploaded-prior-to` | ISO-8601 duration | `P3D` | `P7D` | `P14D` | `P21D` |
| Dependabot | `cooldown.default-days` | Days (1–90) | `3` | `7` | `14` | `21` |
| Renovate | `minimumReleaseAge` | Human duration | `"3 days"` | `"7 days"` | `"14 days"` | `"21 days"` |

## Cooldown Exclusions

Some packages should bypass the cooldown because they are closely tied to the toolchain and need rapid updates:

### Common Exclusions

| Package | Reason |
|---------|--------|
| `@types/react` | Type definitions must match React version |
| `@types/node` | Type definitions must match Node version |
| `typescript` | Build tooling; often needs same-day patches |
| `@types/bun` | Bun type definitions must match runtime version |
| `esbuild` | Build tool; security patches need fast rollout |
| `@cloudflare/workers-types` | Platform types must match runtime |

### Configuring Exclusions

**npm** (`.npmrc`, npm CLI 11.10+):
```ini
min-release-age=7
min-release-age-exclude[]=@types/react
min-release-age-exclude[]=typescript
min-release-age-exclude[]=esbuild
```

**Bun** (`bunfig.toml`):
```toml
minimumReleaseAgeExcludes = ["@types/bun", "typescript", "esbuild"]
```

**pnpm** (`pnpm-workspace.yaml`):
```yaml
minimumReleaseAgeExclude:
  - '@types/react'
  - typescript
  - esbuild
```

**Yarn** (`.yarnrc.yml`):
```yaml
npmPreapprovedPackages:
  - "@types/react"
  - "typescript"
  - "esbuild"
```

**`uv`** (`pyproject.toml`):
```toml
[tool.uv.exclude-newer-package]
certifi = "0 days"
```

## Verifying Cooldown Is Active

```bash
# npm — verify CLI version floor (>= 11.10.0) and setting
npm --version
npm config get min-release-age

# pnpm — verify workspace config
pnpm --version
grep minimumReleaseAge pnpm-workspace.yaml

# Bun — verify bunfig.toml is loaded
bun --version
grep minimumReleaseAge bunfig.toml

# Yarn — verify config
yarn --version
grep npmMinimalAgeGate .yarnrc.yml

# uv — verify config
uv --version
grep exclude-newer pyproject.toml uv.toml 2>/dev/null
```
