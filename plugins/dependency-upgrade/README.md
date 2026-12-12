# dependency-upgrade

**Status**: Production Ready
**Last Updated**: 2026-12-12

Enterprise-grade, zero-trust polyglot dependency upgrade and software supply chain security skill with 1:1 DevSecOps parity across **GitHub Enterprise** and **Azure DevOps Enterprise**.

## What This Skill Does

Provides a complete, cross-harness (Agent Skills Open Standard) workflow for auditing, triaging, upgrading, and hardening dependencies against 2026 supply chain threats:

- **Read-only audit & risk-based triage** — Auto-detects ecosystems and DevOps host (`.github/` vs `.azuredevops/`), renders App/Runtime vs Dev update tables with status icons (`🟢`/`🟡`/`🔴`/`🛡️`), prioritizes vulnerabilities via **CISA KEV → EPSS v4 → Reachability → Exposure → CVSS**, and supports CycloneDX 1.6/1.7, SPDX 3.0.1, and OpenVEX v0.2.0.
- **2026 threat-model defenses** — Protects against post-`--ignore-scripts` behavioral/import-time malware, compromised CI pipelines with valid provenance (ChainDrop), self-propagating worms (Shai-Hulud), AI agent config poisoning (`TrapDoor`, `SANDWORM_MODE`), rogue MCP servers, CI prompt injection, slopsquatting, and scanner compromises (Trivy `GHSA-69fq-xp46-6x23`).
- **Polyglot ecosystem hardening** — Covers JS/TS (npm 11.10+/12, pnpm 10.21+/11, Bun, Yarn 4, Deno), Python (`uv`, `pip` 26.1+, PEP 740 external verification), .NET (NuGet CPM, `packageSourceMapping`, `NuGetAudit`), Go (`govulncheck`, `go.sum`), Rust (`cargo-audit`, `cargo-deny`, `cargo-vet`), Java/JVM (Gradle strict locking + buildscript classpath + `verification-metadata.xml`, Maven/OpenRewrite), Containers/OCI (digest pinning, Sigstore `cosign`, SLSA), and Terraform (`.terraform.lock.hcl`).
- **GitHub & Azure DevOps 1:1 parity** — Dependabot v2 (SemVer cooldowns, OIDC private registries), Renovate Enterprise (`config:best-practices`, Entra ID WIF Zero-PAT on Azure DevOps), SHA-pinned GitHub Actions (`zizmor`, `pinact`, `actionlint`, StepSecurity Harden-Runner, `dependency-review-action@v5`, `gh attestation verify`), GASADO (`AdvancedSecurity-Dependency-Scanning@1` + OSV-Scanner SARIF), Azure Artifacts hardening, and `extends` pipeline guardrails.
- **AI-agent operational safety** — Isolated `git worktree` upgrades with deterministic rollback, anti-goalpost-moving rules, untrusted metadata isolation, and deterministic scripts for Unicode/BiDi steganography detection (`scripts/check-unicode-stego.sh`) and post-upgrade diff auditing (`scripts/verify-upgrade-diff.sh`).
- **Staged upgrades & TypeScript handoff** — Incremental major upgrades, codemod-first workflows, `git grep` behavioral audits, monorepo catalogs, and dynamic handoff to the sibling `typescript-migration` skill for TS `5.x → 6 → 7`.

## Auto-Trigger Keywords

**Primary**: `dependency-upgrade`, `supply-chain-security`, `outdated-packages`, `vulnerability-triage`, `sbom`, `openvex`

**Ecosystems & Tools**: `bun`, `npm`, `pnpm`, `yarn`, `deno`, `uv`, `pip`, `pep-740`, `nuget`, `cpm`, `nuget-audit`, `govulncheck`, `cargo-audit`, `cargo-deny`, `cargo-vet`, `gradle-locking`, `openrewrite`, `cosign`, `slsa`, `osv-scanner`, `socket-cli`, `npq`, `lockfile-lint`, `syft`, `grype`

**Platforms & Controls**: `dependabot`, `renovate`, `github-actions`, `zizmor`, `pinact`, `harden-runner`, `dependency-review-action`, `azure-devops`, `gasado`, `azure-artifacts`, `workload-identity-federation`, `cooldown`, `min-release-age`, `ignore-scripts`, `trust-policy`, `worktree`, `kev`, `epss`, `slopsquatting`

**Error-based**: `EINTEGRITY`, `ERESOLVE`, `NU1507`, `NU1903`, `NU1904`, `lockfile injection`, `impostor-commit`, `Protect access to repositories 404`

## Supported Ecosystems & Platforms

| Layer | Supported Technologies |
|-------|------------------------|
| **JavaScript / TypeScript** | Bun 1.3+, npm 11.10+/12, pnpm 10.16+/11, Yarn 4.10+/4.12+, Deno |
| **Python** | `uv`, `pip` 26.1+, `pypi-attestations` (PEP 740) |
| **.NET** | NuGet Central Package Management (`Directory.Packages.props`), `packageSourceMapping`, `NuGetAudit` |
| **Go / Rust / JVM** | Go (`go.sum`, `govulncheck`), Rust (`cargo-audit`, `cargo-deny`, `cargo-vet`), Gradle & Maven (OpenRewrite) |
| **Containers & IaC** | OCI digest pinning, `osv-scanner scan image`, `syft`/`grype`, Trivy `>= 0.72.0`, Sigstore `cosign`, Terraform locks |
| **DevOps Platforms** | GitHub Enterprise (Actions, Dependabot v2, Renovate, GHAS) & Azure DevOps Enterprise (Pipelines, GASADO, Renovate WIF, Azure Artifacts) |

## Known Issues Prevented

| Threat / Issue | Prevention | Reference |
|----------------|------------|-----------|
| Post-`--ignore-scripts` & import-time malware | Cooldowns + behavioral tarball diff + egress-filtered runners | `references/supply-chain-security.md` |
| Compromised CI publishing with valid provenance | Cooldowns + diff auditing + trust-policy + incident runbook | `references/supply-chain-security.md` |
| Dependency confusion on private feeds | NuGet `packageSourceMapping`, single Python `--index-url`, ordered Azure Artifacts upstreams | `references/multi-ecosystem-hardening.md`, `references/azure-devops-ci.md` |
| AI agent config poisoning & Unicode steganography | `scripts/check-unicode-stego.sh` + fail-closed `scripts/verify-upgrade-diff.sh` | `references/ai-agent-security-and-worktrees.md` |
| Slopsquatted / hallucinated package installs | Mandatory 5-point live registry verification before install | `references/ai-agent-security-and-worktrees.md` |
| Unpinned Actions / impostor commits / script injection | 40-char SHA pinning, `zizmor`, `pinact`, Harden-Runner, AzDO `env:` guards | `references/github-enterprise-ci.md`, `references/azure-devops-ci.md` |
| Risky in-place upgrades & test-weakening | Isolated `git worktree` lifecycle + strict anti-goalpost-moving rules | `references/ai-agent-security-and-worktrees.md`, `references/testing-strategy.md` |

## Contents

- `skills/dependency-upgrade/SKILL.md` — Core orchestration hub (AAIF Open Standard 6-field frontmatter)
- `skills/dependency-upgrade/references/` — 14 deep reference guides (polyglot ecosystems, GitHub & Azure DevOps CI, KEV/EPSS/SBOM/VEX, AI agent safety, Socket CLI, staged upgrades, 2026 compatibility matrix)
- `skills/dependency-upgrade/templates/` — 20 production-ready templates (PM configs, GitHub Actions, Azure Pipelines, NuGet CPM, `uv`, `cargo-deny`, Gradle locking, OpenVEX v0.2.0)
- `skills/dependency-upgrade/scripts/` — 3 deterministic helper scripts (`generate-dependency-upgrades.sh`, `check-unicode-stego.sh`, `verify-upgrade-diff.sh`)
- `skills/dependency-upgrade/evals/evals.json` — 12-case evaluation suite (positive recall, negative precision, adversarial security)

## Quick Usage

```text
"Check for outdated dependencies and triage CVEs by KEV and EPSS in this repo"
"Upgrade React to 19.2 and Next.js to 16 in an isolated git worktree"
"Set up Renovate on Azure DevOps with Entra ID WIF and GASADO + OSV-Scanner SARIF"
"Configure Python uv with a 7-day cooldown and external PEP 740 attestation verification"
"Harden our .NET repo with NuGet Central Package Management, packageSourceMapping, and NuGetAudit"
"Add Dependabot v2 with SemVer cooldowns and OIDC private registry auth on GitHub"
```
