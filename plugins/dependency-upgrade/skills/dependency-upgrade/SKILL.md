---
name: dependency-upgrade
description: "Audit and upgrade dependencies with update tables, cooldowns, and supply chain protection. Use when checking outdated packages or upgrading deps."
license: MIT
---

# Dependency Upgrade

Check for outdated packages, audit vulnerabilities, run staged upgrades, and harden supply chain security across Bun, npm, pnpm, Yarn, and Deno.

## When to Use This Skill

- Checking what dependencies are outdated or vulnerable in a repository
- Upgrading patch, minor, or major framework/library versions safely
- Configuring supply chain attack prevention (cooldowns, script blocking, lockfile hardening)
- Resolving dependency conflicts or peer dependency warnings
- Automating dependency updates with Dependabot, Renovate, Snyk, or Socket CLI

## Checking & Upgrading Dependencies (Default Flow)

When checking for dependency updates in a repository, always run read-only inspection first and get user confirmation before changing any files.

### 1. Detect Package Manager & Inspect (Read-Only)

Detect the package manager from the repository lockfile (default to **Bun** when ambiguous):

| Lockfile | Package Manager | Outdated Command | Audit Command |
|----------|----------------|------------------|---------------|
| `bun.lock` / `bun.lockb` | Bun (default) | `bun outdated` | `bun audit` |
| `package-lock.json` | npm | `npm outdated` | `npm audit` |
| `pnpm-lock.yaml` | pnpm | `pnpm outdated` | `pnpm audit` |
| `yarn.lock` | Yarn (2–4 Berry / 1.x Classic) | `npx npm-check-updates` (Berry) / `yarn outdated` (Classic) | `yarn npm audit` (Berry) / `yarn audit` (Classic) |

Run both commands read-only. Note that `outdated` and `audit` commands commonly exit non-zero when updates or advisories exist — treat non-zero exit with valid output as findings, not a failure.

### 2. Present Updates in Structured Tables

Split all available updates into two Markdown tables: **App / Runtime Dependencies** (`dependencies`) and **Dev Dependencies** (`devDependencies`).

Use these status icons in the `Type` column (combine icons when a security fix is also a patch/minor/major, e.g., `🛡️ 🟢`):
- `🟢` Patch (`x.y.Z`)
- `🟡` Minor (`x.Y.z`)
- `🔴` Major (`X.y.z`)
- `🛡️` Security advisory (note the CVE/GHSA ID or advisory package in `Notes`)

Use these exact columns for both tables:

| Type | Package | Current | Update (in range) | Latest | Notes |
|------|---------|---------|-------------------|--------|-------|
| 🛡️ 🟢 | `example-pkg` | `1.2.3` | `1.2.5` | `1.2.5` | Fixes GHSA-xxxx (High); past 7d cooldown |
| 🟡 | `another-pkg` | `2.1.0` | `2.4.0` | `2.4.0` | Minor feature release |
| 🔴 | `major-pkg` | `3.5.1` | `3.6.0` | `4.0.2` | Major v4 breaking changes; check migration guide |

Guidelines:
- Put the highest semver-compatible version in `Update (in range)` (Bun's `Update` / npm's `Wanted`) and the newest registry release in `Latest`.
- Flag packages released within the project's cooldown window (default 7 days) or with peer dependency conflicts.
- Note transitive-only advisories clearly when no direct package update is listed.

### 3. Summarize Audit Findings by Severity

Directly below the tables, summarize audit results by severity:
- **Critical**: count + affected packages (note direct vs transitive and fix version)
- **High**: count + affected packages
- **Moderate**: count + affected packages
- **Low**: count + affected packages

If no vulnerabilities are found, state that in one clear line.

### 4. Ask Before Modifying Anything

Use `AskUserQuestion` (or the harness's interactive question tool; fall back to a concise numbered list if unavailable) to ask which groups or packages the user wants to upgrade before making any edits. Group choices practically based on what was found, for example:
- Security fixes only (`🛡️`)
- Safe in-range updates (`🟢` Patch + `🟡` Minor)
- Specific major upgrades (`🔴`, upgraded one at a time)
- Custom package selection

### 5. Apply Chosen Upgrades & Verify

Once confirmed:
1. Create or work on a feature branch if appropriate.
2. Respect the project's cooldown window; explicitly confirm before bypassing cooldown for an urgent security fix.
3. Upgrade safe patch/minor groups together, or one major dependency at a time.
4. Run verification after each step:
   ```bash
   bunx tsc --noEmit && bun run lint && bun test && bun run build
   ```
   (Use the project's matching package manager and scripts.)
5. Re-run the audit command to confirm advisories are resolved and no new issues were introduced.

## Security-First Principles

1. **Cooldown before installing** — Wait 7 days for newly published versions to be vetted by the community.
2. **Block post-install scripts** — Prevent arbitrary code execution during install.
3. **Freeze lockfiles in CI** — Use deterministic installs (`bun install --frozen-lockfile`, `npm ci`, `pnpm install --frozen-lockfile`, `yarn install --immutable --immutable-cache`, `deno install --frozen`).
4. **Validate lockfile integrity** — Use `lockfile-lint` (npm, pnpm, Yarn; not yet supported for `bun.lock`).
5. **Audit before trusting** — Use `npq`, Socket Firewall (`sfw`), or Socket CLI before adding/upgrading untrusted packages.
6. **Upgrade incrementally** — One major version at a time with testing between each; avoid blind `npm update` or `ncu -u`.

## Security Hardening Setup (Two Modes)

- **Default mode** — Apply recommended defaults immediately: 7-day cooldown, lifecycle scripts blocked, frozen lockfiles in CI, `lockfile-lint` (where supported), and Dependabot with a 7-day cooldown.
- **Interactive mode** — Walk through tailored setup questions (PM, cooldown, script policy, CI automation, automerge, install-time auditing, dev containers). Load `references/interactive-setup.md`.

### Quick Cooldown & Script-Blocking Snippets

**Bun** (`bunfig.toml` + `package.json` — scripts blocked by default):
```toml
[install]
minimumReleaseAge = 604800  # 7 days in seconds
minimumReleaseAgeExcludes = ["@types/bun", "typescript"]
```
Allow specific build scripts in `package.json`: `{ "trustedDependencies": ["esbuild", "sharp"] }`.

**npm** (`.npmrc`, npm CLI 11.10+):
```ini
ignore-scripts=true
allow-git=none
min-release-age=7
```

**pnpm** (`pnpm-workspace.yaml`, pnpm 10.16+ — scripts blocked by default since 10.0):
```yaml
minimumReleaseAge: 10080  # 7 days in minutes
minimumReleaseAgeExclude: ['@types/react', 'typescript']
allowBuilds:
  esbuild: true
strictDepBuilds: true
```

**Yarn** (`.yarnrc.yml`, Yarn 4.10+ / 4.12+):
```yaml
enableScripts: false
npmMinimalAgeGate: "7d"
npmPreapprovedPackages: ["@types/react", "typescript"]
```

Use `templates/<pm>-security.tmpl` for full copy-paste configs, or load `references/cooldown-config-guide.md` and `references/package-manager-security.md`.

## Staged Major Upgrade Loop

For major or risky upgrades, isolate each package:

```bash
# 1. Branch
git checkout -b upgrade/<package>-<version>

# 2. (Optional) Check supply chain score before upgrading
socket package score npm <package>@<version>

# 3. Upgrade single package
bun add <package>@<version>

# 4. Verify immediately
bunx tsc --noEmit && bun test && bun run build

# 5. Commit (or roll back with: git checkout -- package.json bun.lock && bun install)
git add package.json bun.lock && git commit -m "chore: upgrade <package> to <version>"
```

Load `references/staged-upgrades.md` for dependency upgrade ordering, codemods, peer dependencies, rollback scripts, and the full pre/post-upgrade checklist.
Load `references/compatibility-matrix.md` for React 18/19, Next.js 13–16, TypeScript 5.5–7.0, Tailwind 3/4, and Node.js 20–24 compatibility tables.

### TypeScript Major Upgrades (5.x → 6 → 7)

When the update report includes a major `typescript` upgrade or the user asks for a TypeScript migration:
1. **If the `typescript-migration` skill is available**, invoke it dynamically and follow its playbooks (it covers TS 6 breaking `tsconfig` changes, `ts5to6`, and TS 7 native Go port blockers).
2. **If it is not installed**, tell the user to install it from this marketplace before running a major TS migration:
   - Claude Code / ZCode: `/plugin install typescript-migration@claude-skills`
   - Other harnesses: `npx skills add secondsky/claude-skills --skill typescript-migration`
3. **Never skip TS 6**: always step `5.x → 6 → 7` (going straight from 5.x to 7 causes hard errors on removed deprecations).

## Proactive Supply Chain & Automated CI Tools

- **Pre-install auditing**: `npq install <pkg>` (free) or Socket Firewall `sfw <pm> add <pkg>`. Load `references/supply-chain-security.md`.
- **Socket CLI**: Baseline scan (`socket scan create --report`), package scoring (`socket package score npm <pkg>`), scan diff (`socket scan diff`), cooldown-aligned CVE fixing (`socket fix --minimum-release-age 7d`), and CI gating (`socket ci`). Load `references/socket-cli-guide.md`.
- **Automated PRs with cooldown**:
  - Dependabot: `cooldown: { default-days: 7 }` (`templates/dependabot-security.tmpl`)
  - Renovate: `"extends": ["config:recommended"]` + `"minimumReleaseAge": "7 days"` (`templates/renovate-security.tmpl`)
  - Snyk: built-in 21-day cooldown (no config needed)
- **Publisher security & dev isolation**: Enable npm 2FA + `--provenance` / OIDC trusted publishing (`references/supply-chain-security.md`); isolate installs with hardened dev containers and 1Password/Infisical secret injection (`references/secrets-and-containers.md`).

## Common Pitfalls

- Mutating `package.json` or lockfiles before showing the update table and getting user confirmation
- Upgrading all major dependencies at once or running `npm update` / `ncu -u` blindly
- Treating non-zero exit codes from `outdated` or `audit` as command failures instead of parsing the findings
- Skipping type-check/tests/build between major upgrades or ignoring peer dependency warnings
- Forgetting to commit updated lockfiles or failing to use frozen installs in CI
- Leaving post-install scripts enabled or skipping a cooldown window for new releases
- Trusting displayed source code on npmjs.org (the published tarball can differ)

## When to Load References

| Load This File | When |
|---------------|------|
| `references/interactive-setup.md` | Walking a user through tailored security config setup (Tiers 1–3) |
| `references/cooldown-config-guide.md` | Configuring cooldowns, exclusions, or CI tool age gates for a specific PM |
| `references/package-manager-security.md` | Full per-PM hardening (pnpm trustPolicy, blockExoticSubdeps, Yarn script blocking, cross-PM cheat sheet) |
| `references/supply-chain-security.md` | Attack vectors, incident history, npq vs sfw vs Socket CLI comparison, publisher security (2FA, provenance, OIDC) |
| `references/socket-cli-guide.md` | Full Socket CLI command reference, `socket fix`, `socket optimize`, `socket ci`, alert categories |
| `references/staged-upgrades.md` | Upgrade ordering, codemods, migration scripts, workspaces, rollback script, full upgrade checklist |
| `references/compatibility-matrix.md` | Version compatibility tables for React, Next.js, TypeScript, Tailwind CSS, and Node.js |
| `references/testing-strategy.md` | Testing pyramid, visual/E2E checks, bundle analysis, Core Web Vitals, CI validation |
| `references/secrets-and-containers.md` | Hardened dev containers and 1Password/Infisical secrets management |

## Template Files

Ready-to-use config files in `templates/`:

| Template | Purpose |
|----------|---------|
| `bunfig-security.tmpl` | Secure `bunfig.toml` with 7-day cooldown and exclusions |
| `npmrc-security.tmpl` | Secure `.npmrc` with scripts disabled, `allow-git=none`, and cooldown |
| `pnpm-workspace-security.tmpl` | Secure `pnpm-workspace.yaml` with cooldown, `allowBuilds`, `trustPolicy` |
| `yarnrc-security.tmpl` | Secure `.yarnrc.yml` with `enableScripts: false`, age gate, preapproved packages |
| `dependabot-security.tmpl` | Dependabot config with 7-day cooldown |
| `renovate-security.tmpl` | Renovate config with `config:recommended`, `minimumReleaseAge`, automerge rules |
| `devcontainer-security.tmpl` | Hardened Node 24 dev container with dropped capabilities |
| `socket-fix-ci.tmpl` | GitHub Actions: Socket Fix autopilot with cooldown-aligned CVE remediation |
| `socket-scan-ci.tmpl` | GitHub Actions: Socket CI security gate for pushes and PRs |
