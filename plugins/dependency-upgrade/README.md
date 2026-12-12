# dependency-upgrade

**Status**: Production Ready
**Last Updated**: 2026-12-12

Audit and upgrade dependencies with read-only update tables, supply chain cooldowns, post-install script hardening, lockfile validation, and staged rollout across Bun, npm, pnpm, Yarn, and Deno.

## What This Skill Does

Provides a complete workflow for checking, auditing, and safely upgrading dependencies while preventing supply chain attacks. Covers:

- **Read-only update & audit reports** — Auto-detects the package manager (defaulting to Bun), splits updates into App/Runtime vs Dev tables with patch/minor/major/security icons, summarizes advisories by severity, and confirms scope before editing
- **Cooldown periods** — 7-day (configurable) delay before installing newly published packages
- **Post-install script hardening** — Block the #1 supply chain attack vector across all PMs
- **Lockfile validation** — Detect lockfile injection attacks with `lockfile-lint`
- **Pre-install auditing** — Audit packages before installing with `npq`, Socket Firewall, or Socket CLI
- **Staged upgrades** — Incremental, one-at-a-time major upgrades with full testing
- **Automated updates** — Dependabot, Renovate, Snyk, and Socket Fix with cooldown configurations
- **Dev environment hardening** — Hardened Node 24 dev containers and secrets management
- **Publisher security** — 2FA, provenance attestation, OIDC trusted publishing

## Auto-Trigger Keywords

**Primary**: dependency-upgrade, dependency-management, outdated-packages, supply-chain-security, package-upgrade

**Secondary**: bun-outdated, bun-audit, npm-outdated, npm-audit, cooldown, min-release-age, ignore-scripts, lockfile-lint, npm-ci, frozen-lockfile, postinstall, npq, socket-cli, dependabot, renovate, provenance, trust-policy

**Error-based**: `npm ERR! code EINTEGRITY`, `npm audit vulnerability`, `ERESOLVE unable to resolve dependency tree`, `peer dep missing`, `lockfile injection`

## When to Use

- Checking for outdated dependencies and security advisories
- Upgrading patch, minor, or major framework or library versions
- Setting up secure package manager configuration
- Configuring supply chain attack prevention
- Resolving dependency conflicts
- Automating dependency updates with CI tools

## When Not to Use

- Application feature development (not dependency-related)
- Infrastructure/DevOps unrelated to package management
- Design or UI decisions

## Package Managers Supported

npm, Bun, pnpm, Yarn, Deno — with PM-specific configuration templates for each.

## Known Issues Prevented

| Issue | Prevention | Source |
|-------|-----------|--------|
| Supply chain attacks via postinstall | Block all lifecycle scripts | Shai-Hulud, Nx incidents |
| Newly published malicious packages | 7-day cooldown period | event-stream, ua-parser-js |
| Lockfile injection via PRs | lockfile-lint validation | Liran Tal research (2019) |
| Blind upgrade introduces malware | Interactive review workflow | colors/faker, node-ipc |
| Non-deterministic CI builds | Frozen lockfile installs | npm/yarn lockfile drift |

## Quick Usage

```
"Check for outdated dependencies and security vulnerabilities in this repo"
"Set up secure dependency management for my project using Bun"
"Configure a 7-day cooldown period for npm installs"
"Help me upgrade React from 18 to 19 safely"
"Set up Dependabot with a cooldown period"
"Configure post-install script blocking for pnpm"
```
