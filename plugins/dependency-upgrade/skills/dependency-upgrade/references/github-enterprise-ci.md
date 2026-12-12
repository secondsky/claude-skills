# GitHub Enterprise CI/CD Dependency Security

Enterprise patterns for Dependabot v2, Renovate, GitHub Actions hardening, PR dependency review, and SLSA attestation verification.

## Dependabot v2

### Dual-Pipeline Architecture

Dependabot runs two distinct update pipelines with different triggers and cooldown behavior:

| Pipeline | Trigger | Cooldown Behavior | Purpose |
|----------|---------|-------------------|---------|
| **Version updates** | `schedule` in `.github/dependabot.yml` | **Respects `cooldown`** | Routine minor/patch/major freshness |
| **Security updates** | Dependabot Alerts (CVE/GHSA) | **Bypasses `cooldown`** | Rapid remediation of known vulnerabilities |

Keep both enabled: cooldowns protect routine version bumps from zero-day supply chain compromises without delaying security patches.

### SemVer Cooldowns and Ecosystem Caveats

Configure `cooldown` (1-90 days) per `package-ecosystem` to quarantine newly published releases:

```yaml
version: 2
updates:
  - package-ecosystem: "npm"
    directory: "/"
    schedule:
      interval: "weekly"
    cooldown:
      default-days: 7
      semver-major-days: 14
      semver-minor-days: 7
      semver-patch-days: 3

  - package-ecosystem: "github-actions"
    directory: "/"
    schedule:
      interval: "weekly"
    cooldown:
      # github-actions uses commit SHAs / non-SemVer tags; only default-days applies
      default-days: 7
```

> **Caveat (`github-actions`):** GitHub Actions are pinned to 40-character commit SHAs or floating major tags rather than strict SemVer. Only `default-days` is honored for `github-actions`; `semver-major-days`, `semver-minor-days`, and `semver-patch-days` do not apply.

### Grouping, Rebase Strategy, and CODEOWNERS

Dependabot evaluates `groups` in **first-match-wins** order. Separate `major` updates from grouped `minor`/`patch` updates so breaking changes never stall routine patching:

```yaml
    groups:
      production-minor-patch:
        dependency-type: "production"
        update-types:
          - "minor"
          - "patch"
      dev-minor-patch:
        dependency-type: "development"
        update-types:
          - "minor"
          - "patch"
    rebase-strategy: "auto"  # Use "disabled" in high-churn monorepos to save CI minutes
```

> **CODEOWNERS replaces `reviewers`:** Dependabot removed the `reviewers` config option. Define `.github/CODEOWNERS` (for example, `package.json @org/platform-security` and `.github/workflows/ @org/devsecops`) to route PR reviews automatically.

### OIDC Private Registries & Secrets Separation

Dependabot **cannot read GitHub Actions secrets** (`Settings -> Secrets and variables -> Actions`). Private registry credentials must be stored under `Settings -> Secrets and variables -> Dependabot` or, preferably, configured via passwordless **OIDC**:

```yaml
registries:
  azdo-artifacts:
    type: npm-registry
    url: https://pkgs.dev.azure.com/my-org/my-project/_packaging/my-feed/npm/registry/
    tenant-id: "${{ secrets.AZDO_TENANT_ID }}"
    client-id: "${{ secrets.AZDO_CLIENT_ID }}"

  aws-codeartifact:
    type: npm-registry
    url: https://my-domain-123456789012.d.codeartifact.us-east-1.amazonaws.com/npm/my-repo/
    aws-region: "us-east-1"
    account-id: "123456789012"
    role-name: "DependabotCodeArtifactReadOnly"
    domain: "my-domain"
    domain-owner: "123456789012"
```

- **GitHub Packages (`npm.pkg.github.com`, `ghcr.io`, NuGet/Maven on GitHub):** Authenticated automatically for repositories within the same organization when Dependabot is granted access in org security settings.
- **Dependabot Secrets:** Only store static fallback tokens in Dependabot Secrets when OIDC is unsupported by the upstream registry.

### Dependabot PR Commands

Comment directly on a Dependabot PR to control state without editing YAML:

- `@dependabot rebase` — rebase against the target branch
- `@dependabot ignore this major version` — pause updates for the current major release
- `@dependabot unignore` — resume previously ignored updates
- `@dependabot show ignore conditions` — audit active ignore rules on the repository

See `templates/dependabot-security.tmpl` for a complete hardened configuration.

---

## Renovate Enterprise

### Shared Presets and Safe Defaults

Use organization-wide shared presets (`github>org/renovate-config`) and extend `"config:best-practices"` (replacing the legacy `"config:base"` preset):

```json5
{
  "$schema": "https://docs.renovatebot.com/renovate-schema.json",
  "extends": [
    "config:best-practices",
    "github>org/renovate-config:security-baseline"
  ],
  "enabledManagers": ["npm", "github-actions", "dockerfile"],
  "minimumReleaseAge": "7 days",
  "internalChecksFilter": "strict",
  "osvVulnerabilityAlerts": true,
  "vulnerabilityAlerts": {
    "labels": ["security", "dependencies"]
    // NEVER set minimumReleaseAge or schedule inside vulnerabilityAlerts;
    // security fixes must bypass cooldowns and open immediately.
  },
  "packageRules": [
    {
      "matchUpdateTypes": ["minor", "patch"],
      "matchCurrentVersion": "!/^0/",
      "platformAutomerge": true
    },
    {
      "matchUpdateTypes": ["major"],
      "dependencyDashboardApproval": true
    }
  ]
}
```

Key enterprise controls:
- **`internalChecksFilter: "strict"`:** Prevents Renovate from creating branches or PRs until `minimumReleaseAge` has elapsed.
- **Never delay `vulnerabilityAlerts`:** Never add `minimumReleaseAge` or `schedule` inside `vulnerabilityAlerts` so OSV-backed security PRs bypass cooldowns.
- **`enabledManagers` allowlist:** Explicitly restrict active package managers to prevent unexpected lockfile mutations in polyglot repositories.
- **Pre-0.x guard (`!/^0/`):** Never automerge `0.x` packages on minor bumps because SemVer treats `0.x` minor releases as potentially breaking. Pair `platformAutomerge: true` with GitHub branch rulesets and Merge Queues.
- **Schema validation in CI:** Run `npx --yes renovate-config-validator --strict` on PRs modifying `renovate.json` / `renovate.json5`.

See `templates/renovate-security.tmpl` for the full enterprise Renovate template.

---

## GitHub Actions Security Hardening

### 40-Char SHA Pinning, Policy, and Lockfiles

Tag references (`@v4`) are mutable and vulnerable to repository compromise or tag-hijacking attacks. Always pin external actions and reusable workflows to immutable 40-character commit SHAs:

```yaml
steps:
  - uses: step-security/harden-runner@a0aec960f8e7f7f2a0335a089fb53d28a4bedeab # v2.24.0
    with:
      egress-policy: audit
  - uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1
    with:
      persist-credentials: false
```

Enforce at the organization and repository level:
- **Org/Repo Actions Policy:** Enable **Require actions to be pinned to a full-length commit SHA** under `Settings -> Actions -> General`.
- **Incident Blocklist:** Use `!org/action` entries in the allowed-actions pattern list to immediately block compromised actions across all repositories.
- **Workflow Lockfile (`.github/workflows/actions.lock`):** Track resolved transitive action SHAs and checksums when auditing nested composite actions.

### Static & Online Workflow Auditing (`zizmor`, `pinact`, `actionlint`)

Run static and online workflow linters in CI (see `templates/github-actions-security-lint-ci.tmpl`):

- **`zizmor`:** Pass a `GITHUB_TOKEN` (or `GH_TOKEN`) so online audits do not silently degrade:
  - `unpinned-uses`: flags tag-pinned actions.
  - `impostor-commit`: verifies via the GitHub API that a pinned SHA actually belongs to the referenced repository/tag (catches spoofed fork commits).
  - `template-injection`: detects untrusted `${{ github.event.* }}` interpolation inside `run:` blocks.
  - `artipacked`: flags leaked `GITHUB_TOKEN` credentials in `.git/config`; mitigate with `persist-credentials: false` on `actions/checkout` (default in newer checkout majors, still explicit for clarity).
  - `excessive-permissions` & `dangerous-triggers`: flags overly broad `permissions:` and unsafe `pull_request_target` / `workflow_run` usage.
- **`pinact`:**
  - `pinact run --check` in CI to fail PRs containing unpinned actions or reusable workflows.
  - `pinact run --update` (with cooldown) for controlled SHA bumps.
- **`actionlint`:** Validates workflow syntax, expression types, shellcheck on `run:` scripts, and runner labels.

### StepSecurity Harden-Runner & Runner Isolation

- **Step 1 Placement:** Always place `step-security/harden-runner@a0aec960f8e7f7f2a0335a089fb53d28a4bedeab # v2.24.0` as the **first step** of every job.
- **Audit -> Block Workflow:** Start with `egress-policy: audit` to observe legitimate outbound endpoints in the StepSecurity dashboard, then lock down to `egress-policy: block` with an explicit `allowed-endpoints` allowlist.
- **Host Hardening:** Set `disable-sudo-and-containers: true` and `secure-registry: true` on build/release jobs where `sudo` and arbitrary container pulls are unnecessary.
- **Ephemeral Runners Only:** Never run untrusted PR workflows on persistent self-hosted runners; use GitHub-hosted ephemeral runners or stateless Actions Runner Controller (ARC) pods.
- **OIDC & Environment Isolation:** Scope `id-token: write` strictly to the single publishing job (never at workflow top level), gate deployments with GitHub Environment protection rules and required reviewers, and ban `pull_request_target` on untrusted head code.

---

## PR Dependency Review & Attestation Verification

### PR Dependency Review (`dependency-review-action`)

Block vulnerable or license-incompatible dependencies before merge using `actions/dependency-review-action@bbc44d14a204704ccc493733616cd1e93a0321ec # v5.0.1` (Node 24 runtime, requires runner `>= v2.327.1`):

```yaml
- uses: actions/dependency-review-action@bbc44d14a204704ccc493733616cd1e93a0321ec # v5.0.1
  with:
    fail-on-severity: high
    fail-on-scopes: runtime
    deny-licenses: GPL-3.0-only, AGPL-3.0-only, SSPL-1.0
```

See `templates/github-dependency-review-ci.tmpl` for the full PR workflow.

### Build Provenance & Attestation Verification (`gh attestation verify`)

> **Security Requirement:** Require **`gh >= 2.97.0`** to pick up the **`CVE-2026-64655`** fix before verifying untrusted artifact attestations.

Always bind verification to a specific repository, workflow, ref, and hosted runner identity—never trust `--owner` alone:

```bash
gh attestation verify dist/app.tar.gz \
  --repo my-org/my-repo \
  --signer-workflow my-org/my-repo/.github/workflows/release.yml \
  --source-ref refs/tags/v1.2.3 \
  --deny-self-hosted-runners \
  --predicate-type https://slsa.dev/provenance/v1 \
  --format json > attestation-verified.json
```

Validate immutable numeric repository and owner identifiers in the verified JSON output so a repository or organization rename cannot spoof trust:

```bash
jq -e '
  .[0].verificationResult.verifiedTimestamps | length > 0 and
  (.[0].verificationResult.signature.certificate.sourceRepositoryIdentifier == "123456789") and
  (.[0].verificationResult.signature.certificate.sourceRepositoryOwnerIdentifier == "98765432")
' attestation-verified.json
```

### SPDX SBOM Export

Export the repository dependency graph as SPDX JSON for archival or downstream OSV scanning (see `templates/github-sbom-osv-ci.tmpl`):

```bash
gh api repos/{owner}/{repo}/dependency-graph/sbom --jq .sbom > sbom.spdx.json
```

---

## Related Templates

- `templates/dependabot-security.tmpl` — Hardened Dependabot v2 config with SemVer cooldowns and grouped updates
- `templates/renovate-security.tmpl` — Enterprise Renovate config with `minimumReleaseAge` and OSV alerts
- `templates/github-dependency-review-ci.tmpl` — PR dependency review gate (`dependency-review-action` v5)
- `templates/github-actions-security-lint-ci.tmpl` — `zizmor`, `pinact`, and `actionlint` CI workflow
- `templates/github-sbom-osv-ci.tmpl` — Scheduled SPDX SBOM export and OSV-Scanner SARIF upload
