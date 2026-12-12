# Interactive Security Setup Flow

Use this 3-tier questionnaire when setting up tailored supply-chain security configuration from scratch. If the user wants recommended defaults right away, skip this flow and apply: 7-day cooldown, post-install scripts blocked, frozen lockfiles in CI, `lockfile-lint`, and Dependabot or Renovate with a 7-day cooldown (never delaying security updates).

## Tier 1: Required Decisions

Ask these 4 questions before generating any configuration files:

### 1. Ecosystem(s) (Multi-Select)

"Which language ecosystems and package managers does this project use?"

| Answer | Primary Config / Templates | Reference Guide |
|--------|---------------------------|-----------------|
| **JS/TS — Bun** | `templates/bunfig-security.tmpl` (`bunfig.toml`) | `references/package-manager-security.md` |
| **JS/TS — npm** | `templates/npmrc-security.tmpl` (`.npmrc`) | `references/package-manager-security.md` |
| **JS/TS — pnpm** | `templates/pnpm-workspace-security.tmpl` (`pnpm-workspace.yaml`) | `references/package-manager-security.md` |
| **JS/TS — Yarn** | `templates/yarnrc-security.tmpl` (`.yarnrc.yml`) | `references/package-manager-security.md` |
| **JS/TS — Deno** | `deno.json` + `deno.lock` (`--frozen`) | `references/package-manager-security.md` |
| **Python (`uv` / `pip`)** | `pyproject.toml` (`exclude-newer`), `pip.conf` (`uploaded-prior-to`) | `references/cooldown-config-guide.md` |
| **.NET (NuGet)** | `Directory.Packages.props`, `nuget.config` (`packageSourceMapping`, `NuGetAudit`) | `references/cooldown-config-guide.md` |
| **Go** | `go.mod` / `go.sum`, `govulncheck` | `references/testing-strategy.md` |
| **Rust (Cargo)** | `Cargo.lock`, `cargo-audit`, `cargo-deny` (`deny.toml`) | `references/testing-strategy.md` |
| **Java/JVM (Gradle / Maven)** | `gradle/verification-metadata.xml`, Maven Enforcer | `references/testing-strategy.md` |
| **Containers / IaC** | Digest-pinned base images, Trivy `>= 0.72.0`, `osv-scanner` | `references/supply-chain-security.md` |

### 2. DevOps Platform

"Where is this repository hosted and built?"

| Answer | CI / Bot Mapping |
|--------|-----------------|
| **GitHub** | `.github/dependabot.yml` (`templates/dependabot-security.tmpl`) or `renovate.json` (`templates/renovate-security.tmpl`), SHA-pinned GitHub Actions (`templates/socket-scan-ci.tmpl`, `templates/socket-fix-ci.tmpl`), `dependency-review-action` |
| **Azure DevOps** | `renovate.json` (`templates/renovate-security.tmpl`), hardened `azure-pipelines.yml` (`extends` template, `SOCKET_CLI_API_TOKEN` secret, GASADO) |
| **Both** | `renovate.json` as single polyglot bot + platform-hardened CI templates for both |

### 3. Cooldown Days

"How many days should newly published packages age before install? (Applies to routine version updates only — security patches always bypass cooldown.)"

| Option | Days | Use Case |
|--------|------|----------|
| Aggressive | `3` | Catches most typosquatting |
| **Recommended** | **`7`** | Good balance for most projects |
| Conservative | `14` | Critical / production systems |
| Paranoid | `21` | Matches Snyk's built-in default |
| Custom | `N` | User specifies |

Maps to `references/cooldown-config-guide.md` and updates the cooldown value in the selected PM template (`npmrc-security.tmpl`, `bunfig-security.tmpl`, `pnpm-workspace-security.tmpl`, `yarnrc-security.tmpl`) and bot template (`dependabot-security.tmpl`, `renovate-security.tmpl`).

### 4. Script / Build Execution Policy

"How should lifecycle scripts (`postinstall`, `preinstall`, native build hooks) be handled?"

| Option | Behavior & Mapping |
|--------|-------------------|
| **Block all (recommended)** | `ignore-scripts=true` + `allow-git=none` (`templates/npmrc-security.tmpl`), default off (Bun/pnpm), `enableScripts: false` (`templates/yarnrc-security.tmpl`) |
| Explicit allowlist | Block by default, allow vetted packages via `trustedDependencies` (Bun), `allowBuilds` + `strictDepBuilds: true` (`templates/pnpm-workspace-security.tmpl`), `dependenciesMeta` (Yarn), or `@lavamoat/allow-scripts` (npm) |
| Review only | Warn via `npq` / Socket CLI without hard-blocking |

## Tier 2: Security Tooling & CI (Offer as Batch)

"Which of these security and automation features would you like to configure? Select any that apply."

### 5. Automation Bot

| Answer | Generates / Action |
|--------|-------------------|
| **Renovate (recommended for polyglot & AzDO)** | `renovate.json` from `templates/renovate-security.tmpl` (`minimumReleaseAge`, `internalChecksFilter: "strict"`, unthrottled `vulnerabilityAlerts`) |
| Dependabot | `.github/dependabot.yml` from `templates/dependabot-security.tmpl` (cooldown `1`–`90` days, `github-actions` non-SemVer caveat handled) |
| Snyk | Built-in 21-day cooldown; configure via Snyk dashboard |
| Socket Fix | `.github/workflows/socket-fix.yml` from `templates/socket-fix-ci.tmpl` (`socket fix --autopilot --minimum-release-age 7d`) |

### 6. Automerge & Grouping Policy

| Option | Behavior |
|--------|----------|
| None | All dependency PRs require manual review |
| **Grouped Minor+Patch (recommended)** | Group non-breaking updates; guard `0.x` packages (`!/^0/`) out of automerge; require passing CI status checks before merge |
| All with approval | Auto-merge after required code-owner / team approval |

Maps to `packageRules` in `templates/renovate-security.tmpl` and `groups` in `templates/dependabot-security.tmpl`. See `references/staged-upgrades.md`.

### 7. Pre-Install & CI Auditing

| Option | Free? | Mapping |
|--------|-------|---------|
| **Socket CLI** | Free wrapper; token for CI | `templates/socket-scan-ci.tmpl` / AzDO `socket ci` (`references/socket-cli-guide.md`) |
| **`npq`** | Yes | Local pre-install auditor (`references/supply-chain-security.md`) |
| **OSV-Scanner v2** | Yes | `osv-scanner scan -r .` / `--lockfile=bun.lock` (`references/socket-cli-guide.md`) |
| **GASADO (AzDO)** | Paid / GHAS | GitHub Advanced Security for Azure DevOps dependency scanning |

### 8. Lockfile & Pipeline Hardening

| Option | Behavior |
|--------|----------|
| **Yes (recommended)** | Frozen lockfiles in CI (`npm ci`, `--frozen-lockfile`, `--immutable`, `--frozen`), `lockfile-lint` (npm/pnpm/Yarn; pair Bun with `osv-scanner`), plus GitHub Actions hardening (`zizmor`, `pinact` SHA-pinning, StepSecurity Harden-Runner egress filtering) or Azure Pipelines required `extends` template |
| No | Skip |

### 9. Vulnerability Triage & License Gate

| Option | Behavior |
|--------|----------|
| **Yes (recommended)** | Prioritize CVEs by CISA KEV + EPSS + OpenVEX reachability (`references/testing-strategy.md`); add `dependency-review-action` (GitHub) or `cargo-deny` (Rust) to block copyleft/unapproved licenses |
| No | Skip |

## Tier 3: Advanced Options (Opt-In)

"Would you like to configure any advanced hardening options?"

- **10. Hardened Dev Containers** — Generate `.devcontainer/devcontainer.json` with non-root user, capability drops, and secrets isolation from `templates/devcontainer-security.tmpl` (see `references/secrets-and-containers.md`).
- **11. Secrets Manager & OIDC** — Configure **1Password CLI** (`op run`), **Infisical**, or **Cloud OIDC Workload Identity Federation (WIF)** to eliminate static CI secrets (see `references/secrets-and-containers.md` and `references/supply-chain-security.md`).
- **12. Ecosystem-Specific Advanced Controls**:
  - **pnpm**: `trustPolicy: no-downgrade`, `blockExoticSubdeps: true`, and `catalog:` in `templates/pnpm-workspace-security.tmpl` (`references/package-manager-security.md`).
  - **.NET**: Central Package Management (`Directory.Packages.props`), `packageSourceMapping`, and `NuGetAudit` (`NuGetAuditMode=all`).
  - **Gradle**: `gradle/verification-metadata.xml` checksum/signature verification.
- **13. Attestation / SLSA Verification** — Verify published artifacts and containers in CI using `gh attestation verify`, `cosign verify`, or `pypi-attestations` (`references/supply-chain-security.md`).
- **14. Cooldown Exclusions** — Package names that bypass cooldown (e.g., `@types/react`, `typescript`, `esbuild`, `certifi`; see `references/cooldown-config-guide.md`).
