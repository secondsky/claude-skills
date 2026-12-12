# Interactive Security Setup Flow

Use this questionnaire when setting up tailored supply-chain security configuration from scratch. If the user wants recommended defaults right away, skip this flow and apply: 7-day cooldown, post-install scripts blocked, frozen lockfiles in CI, `lockfile-lint`, and Dependabot with a 7-day cooldown.

## Tier 1: Required Decisions

Ask these 3 questions before generating any configuration files:

### 1. Package Manager

"Which package manager does this project use?"

| Answer | Generates |
|--------|-----------|
| Bun | `bunfig.toml` |
| npm | `.npmrc` |
| pnpm | `pnpm-workspace.yaml` |
| Yarn | `.yarnrc.yml` |
| Deno | `deno.json` config |

### 2. Cooldown Period

"How many days should newly published packages age before install? This prevents supply chain attacks where malicious packages are discovered and unpublished within days."

| Option | Days | Use Case |
|--------|------|----------|
| Aggressive | 3 | Catches most typosquatting |
| Recommended | 7 | Good balance for most projects |
| Conservative | 14 | Critical/production systems |
| Paranoid | 21 | Matches Snyk's built-in default |
| Custom | N | User specifies |

### 3. Post-Install Script Policy

"How should lifecycle scripts (`postinstall`, `preinstall`) be handled? These are the #1 attack vector for supply chain attacks."

| Option | Behavior |
|--------|----------|
| Block all (recommended) | `--ignore-scripts` + `allow-git=none` (npm), default off (Bun/pnpm), `enableScripts: false` (Yarn) |
| Allowlist | Block by default, allow specific trusted packages (`trustedDependencies`, `allowBuilds`, `dependenciesMeta`, or `@lavamoat/allow-scripts`) |
| Review only | Warn but don't block |

## Tier 2: Security Tooling (Offer as Batch)

"Which of these security features would you like to configure? Select any that apply."

### 4. CI/CD Automation Tool

| Answer | Generates |
|--------|-----------|
| Dependabot | `.github/dependabot.yml` with cooldown |
| Renovate | `renovate.json` with `minimumReleaseAge` |
| Snyk | No config needed (21-day cooldown built-in) |
| None | Skip |

### 5. Automerge Policy

| Option | Behavior |
|--------|----------|
| None | All updates require manual review |
| Minor+Patch only | Auto-merge safe updates, review majors |
| All with approval | Auto-merge after team approval |

### 6. Update Schedule

| Option | Config Value |
|--------|-------------|
| Daily | `"daily"` |
| Weekly (default) | `"weekly"` |
| Biweekly | `"biweekly"` |
| Monthly | `"monthly"` |

### 7. Install-Time Security Tooling

"Which security tools should protect dependency installation?"

| Option | Free? | What It Does |
|--------|-------|-------------|
| socket npm wrapper | Yes (beta) | Wraps npm/npx, blocks malicious packages before install. Run `socket wrapper on` to enable system-wide. |
| npq | Yes | Pre-install auditor (CVE, typosquat, age, provenance checks) |
| Socket Firewall (sfw) | Paid / commercial | Real-time deep analysis, blocks malicious packages |
| socket npm + npq | Yes | Both free tools combined |
| None | — | Skip |

Load `references/socket-cli-guide.md` for full Socket CLI setup including authentication and free vs authenticated features.

### 8. Lockfile Validation

| Option | Behavior |
|--------|----------|
| Yes (recommended) | Adds `lockfile-lint` + CI script (npm, pnpm, Yarn; not supported for Bun's `bun.lock`) |
| No | Skip |

## Tier 3: Advanced Options (Only If User Opts In)

"Would you like to configure any advanced options?"

- **9. Dev Containers** — Generate hardened `.devcontainer/devcontainer.json` (Yes/No)
- **10. Secrets Manager** — 1Password CLI / Infisical / None
- **11. pnpm Trust Policy** — Enable `trustPolicy: no-downgrade` (pnpm 10.21+ only, Yes/No)
- **12. Cooldown Exclusions** — Package names that bypass cooldown (e.g., `@types/react`, `typescript`, `esbuild`)
