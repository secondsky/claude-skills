# Azure DevOps Enterprise CI/CD Dependency Security

Enterprise patterns for GitHub Advanced Security for Azure DevOps (GASADO), Renovate with Entra ID Workload Identity Federation, Dependabot for Azure DevOps, Azure Artifacts hardening, and Azure Pipelines YAML security.

## GitHub Advanced Security for Azure DevOps (GASADO)

GASADO provides **Code Security** (dependency scanning + CodeQL) and **Secret Protection** across Azure Repos, billed under a deduplicated **active committer** licensing model across the Azure DevOps organization.

### `AdvancedSecurity-Dependency-Scanning@1` Placement & Rules

- **Agent requirement:** Self-hosted or Microsoft-hosted agents must run agent version **`>= 2.209.0`**.
- **Marketplace task:** Install the GitHub Advanced Security for Azure DevOps extension in the organization.
- **Exact task placement:** Run `AdvancedSecurity-Dependency-Scanning@1` **AFTER** package restore/build and **BEFORE** any cleanup or artifact deletion steps.
- **Single execution rule:** Run `AdvancedSecurity-Dependency-Scanning@1` **only once per pipeline job**; multiple invocations in the same job overwrite or fail result publication.

Key pipeline variables and inputs:

```yaml
variables:
  DependencyScanning.Timeout: 600           # Seconds before scan times out
  DependencyScanning.SourcePath: $(Build.SourcesDirectory)
  advancedsecurity.publish.repository.infer: true
  # Set DependencyScanning.Skip: true only for temporary emergency bypasses

steps:
  - task: AdvancedSecurity-Dependency-Scanning@1
    inputs:
      directoryExclusionList: '**/node_modules/**,**/tests/fixtures/**'
```

Ensure the project/collection **Build Service** identity has **`Advanced Security: View Alerts`** (and manage/publish) permissions when alerts or PR annotations are consumed in pipelines.

### Supported Ecosystems & Explicit Blind Spots

| Ecosystem | Native GASADO Support | Notes / Requirements |
|-----------|-----------------------|----------------------|
| npm / Yarn / pnpm | Yes | Requires `package-lock.json`, `yarn.lock`, or `pnpm-lock.yaml` |
| NuGet (.NET) | Yes | Requires restore (`packages.lock.json` or `project.assets.json`) |
| Python (`pip` / Poetry) | Yes | `requirements.txt`, `poetry.lock` (see `uv` blind spot below) |
| Maven / Gradle | Yes | Requires build/resolve prior to scan |
| Go / Cargo / RubyGems | Yes | Standard `go.mod`, `Cargo.lock`, `Gemfile.lock` |
| **Vendored dependencies** | **No** | Copied source trees without manifest/lockfile are missed |
| **Bun (`bun.lock`) & `uv` (`uv.lock`)** | **No** | No native lockfile listing yet |

**Closing the blind spots:** Supplement GASADO with **OSV-Scanner v2** or digest-pinned **Trivy `>= 0.72.0`** and upload the generated SARIF via `AdvancedSecurity-Publish@1` so findings appear natively in the Azure DevOps Advanced Security tab (see `templates/azdo-gasado-security-pipeline.tmpl`).

### Alert Triage, REST API, and Defender for Cloud

- **Alert UI prioritization:** Filter by **Runtime** vs. **Development** scope, **EPSS percentile bands**, and inspect the **Root dependency chain** to see whether a direct bump or transitive override resolves the CVE.
- **PR annotations vs. dismissal:** Fix or resolve issues directly in the PR; only dismiss alerts with an explicit justification when a vulnerability is unreachable or mitigated.
- **Copilot Autofix preview limitations:** Treat AI-generated remediation diffs as advisory; validate lockfile integrity and run full tests before merging.
- **Stale pipeline cleanup:** Alerts from pipelines inactive for **> 90 days** are marked stale and should be pruned when branches or pipelines are retired.
- **Microsoft Defender for Cloud:** Connect the Azure DevOps organization to the Defender for Cloud DevOps connector for centralized posture visibility across subscriptions.

Alerts REST API (`7.2-preview.1`):

```bash
curl -sS -X PATCH \
  -H "Authorization: Bearer $AZDO_TOKEN" \
  -H "Content-Type: application/json" \
  "https://advsec.dev.azure.com/${ORG}/${PROJECT}/_apis/alert/repositories/${REPO}/alerts/${ALERT_ID}?api-version=7.2-preview.1" \
  -d '{
    "state": "dismissed",
    "dismissedReason": "acceptRisk",
    "dismissedComment": "Mitigated by WAF rule; no public endpoint exposed."
  }'
```

(`dismissedReason` maps to `DismissalType`: `fixed`, `acceptedRisk` / `acceptRisk`, `falsePositive`, `unknown`.)

---

## Renovate on Azure DevOps (Primary Enterprise Pattern)

Renovate is the primary enterprise automation tool for Azure Repos because it supports cooldowns, shared presets, work-item linking, and passwordless Entra ID authentication.

### Zero-PAT Entra ID Workload Identity Federation (WIF)

Use `AzureCLI@3` with an Azure DevOps Federated Service Connection (`connectionType: azureDevOps`, `allowNoSubscriptions: true`) to mint a short-lived (~1 hour) Entra ID access token for Azure DevOps resource ID `499b84ac-1321-427f-aa17-267ca6975798`:

```yaml
- task: AzureCLI@3
  displayName: 'Run Renovate with Entra ID WIF'
  inputs:
    azureSubscription: 'sc-renovate-wif'
    scriptType: 'bash'
    scriptLocation: 'inlineScript'
    addSpnToEnvironment: true
    allowNoSubscriptions: true
    inlineScript: |
      set -euo pipefail
      AZDO_TOKEN=$(az account get-access-token --resource 499b84ac-1321-427f-aa17-267ca6975798 --query accessToken -o tsv)
      export RENOVATE_PLATFORM=azure
      export RENOVATE_ENDPOINT="$(System.CollectionUri)"
      export RENOVATE_TOKEN="$AZDO_TOKEN"
      npx --yes renovate@41.0.0
```

Operational requirements for WIF:
- **Cloud only:** Entra ID WIF applies to **Azure DevOps Services** (cloud), not on-premises Azure DevOps Server.
- **Service Principal licensing & permissions:** Assign the Entra ID Service Principal an **Azure DevOps Basic** license and **Contribute** + **Create branch** + **Contribute to pull requests** permissions on target repositories.
- **Token lifetime & Conditional Access:** Tokens expire after ~1 hour; ensure Conditional Access policies do not block workload identities.

### Fallback `$(System.AccessToken)` & PAT Scopes

When WIF is unavailable, prefer `$(System.AccessToken)` (scoped to the pipeline's Build Service) over long-lived PATs. If a PAT is unavoidable, restrict scopes strictly to:
- **Code:** Read & Write
- **Work Items:** Read & Write (required when using `azureWorkItemId` linking, plus area-path write permissions)
- **Git tag creation:** `Create tag definition` if Renovate manages tags
- **Multi-repo `autodiscover`:** Grant the identity Read/Contribute across the discovered project repositories.

Pin the Renovate CLI version explicitly or run a digest-pinned container image (`@sha256:...`).

### Private Azure Artifacts `hostRules` & `azure-pipelines-tasks`

Configure `hostRules` for private Azure Artifacts feeds (note that **Yarn requires exact registry URL matching** rather than host-only rules) and enable the `azure-pipelines-tasks` datasource to keep Azure Pipelines task major/minor versions current:

```json5
{
  "extends": ["config:best-practices"],
  "minimumReleaseAge": "7 days",
  "internalChecksFilter": "strict",
  "enabledManagers": ["npm", "nuget", "azure-pipelines"],
  "hostRules": [
    {
      "matchHost": "https://pkgs.dev.azure.com/my-org/my-project/_packaging/my-feed/npm/registry/",
      "token": "{{ secrets.AZDO_ARTIFACTS_TOKEN }}"
    }
  ]
}
```

See `templates/azdo-renovate-wif-pipeline.tmpl` for the complete pipeline template.

---

## Dependabot for Azure DevOps

> **Community Extension Disclaimer:** `tinglesoftware/dependabot-azure-devops` (`dependabot@2`) is a community-maintained Azure DevOps extension, **not** an official Microsoft or GitHub first-party integration.

Requirements and gotchas:
- **Agent OS:** Requires a **Linux or macOS** agent (Docker-based runner).
- **Config location:** Place the configuration at `.azuredevops/dependabot.yml`.
- **Fixing `Protect access to repositories in YAML pipelines` 404 errors:** When org-level repository protection is enabled, Dependabot pipelines fail with 404 unless every target repository is explicitly declared under `resources: repositories:` **and** the pipeline is authorized in each repository's security settings. **Never disable** `Protect access to repositories in YAML pipelines` as a workaround.

See `templates/azdo-dependabot-pipeline.tmpl` for a compliant multi-repo configuration.

---

## Azure Artifacts Supply Chain Hardening

### Deterministic Search Order & Single-Feed Pattern

Azure Artifacts resolves packages in a strict order:
1. **Directly published packages** in the feed (`@Local`)
2. **Saved packages** already cached from upstream sources
3. **Ordered upstream sources** (top to bottom)

Best practices:
- **Single-feed pattern:** Point builds at one unified project/org feed rather than mixing multiple `registry` URLs in `.npmrc` or `NuGet.config` (prevents dependency confusion).
- **Upstream ordering:** Place internal/custom OSS upstream feeds **before** public upstreams (`npmjs.org`, `nuget.org`, `pypi.org`).
- **Feed views (`@Local`, `@Prerelease`, `@Release`):** Promote vetted packages to `@Release` and consume `@Release` in production pipelines.
- **Immutability & Recycle Bin:** Published package versions are immutable; deleted versions remain in the Recycle Bin for **30 days** before permanent purge.

### Native Auth Tasks & 2027 Public Retirement

Always use native Azure Pipelines authentication tasks instead of committing PATs into config files:
- `npmAuthenticate@0`
- `NuGetAuthenticate@1`
- `PipAuthenticate@1`
- `MavenAuthenticate@0`
- `CargoAuthenticate@0`

> **2027 Public Projects/Feeds Retirement Warning:** Starting in **2027**, Azure DevOps public projects and public Azure Artifacts feeds are retiring and auto-converting to private. Plan feed authentication migrations (`NuGetAuthenticate@1`, `npmAuthenticate@0`, `PipAuthenticate@1`) early for any downstream consumers that currently pull unauthenticated.

See `templates/azdo-artifacts-nuget-config.tmpl` for a hardened single-feed `NuGet.config`.

---

## Azure Pipelines YAML Security Hardening

### Org-Level Guardrails

Enable these settings at the Azure DevOps Organization/Project level:
- **Limit job authorization scope to current project** (non-deployment and release pipelines)
- **Protect access to repositories in YAML pipelines**
- **Disable classic build and release pipelines** (enforce YAML-as-code)
- **Restrict Marketplace tasks** to approved publisher allowlists
- **Convert legacy service connections** to **Entra ID WIF / Managed Identity** scoped to least-privilege resource-group RBAC
- **Enable Audit Streaming** to Azure Monitor / SIEM

### Protected Resources & Script Injection Prevention

- **Protected Resources:** Enforce **Required template** (`extends:` central security templates), **Branch control**, **Approvals**, and **Exclusive lock** on production environments and service connections.
- **Prevent script injection:** **NEVER** inline untrusted variables such as `$(Build.SourceVersionMessage)` or PR titles directly inside `script:` / `bash:` blocks—always pass them via `env:`.
- **Prevent compile-time secret expansion:** **NEVER** reference secret variables with `${{ variables.MY_SECRET }}`; always pass secrets through `env:` or runtime macro syntax where masked.
- **Ephemeral agents & cache cleanup:** Use **Managed DevOps Pools** (stateless single-use VMs). On any shared self-hosted agent, purge global package caches (`~/.npm`, `~/.pnpm-store`, `~/.nuget/packages`, `~/.cache/uv`, `~/.cargo/registry`) in a `condition: always()` post-build step.

---

## Azure Repos CLI Automation

Automate dependency PRs and branch policies with the Azure DevOps CLI (`az devops` extension):

```bash
# Create an auto-completing squashed PR linked to a work item
az repos pr create \
  --source-branch chore/upgrade-deps \
  --target-branch main \
  --title "chore(deps): upgrade runtime dependencies" \
  --description "Resolves AB#12345" \
  --work-items 12345 \
  --auto-complete true \
  --delete-source-branch true \
  --squash true

# Enforce enterprise branch policies on main
az repos policy approver-count create --branch main --enabled true --blocking true --minimum-approver-count 2 --creator-vote-counts false --reset-on-source-push true --repository-id "$REPO_ID"
az repos policy build create --branch main --enabled true --blocking true --build-definition-id "$PIPELINE_ID" --display-name "CI Security Gate" --queue-on-source-update-only true --manual-queue-only false --valid-duration 720 --repository-id "$REPO_ID"
az repos policy work-item-linking create --branch main --enabled true --blocking true --repository-id "$REPO_ID"
az repos policy comment-required create --branch main --enabled true --blocking true --repository-id "$REPO_ID"
```

---

## Related Templates

- `templates/azdo-renovate-wif-pipeline.tmpl` — Passwordless Renovate pipeline using `AzureCLI@3` Entra ID WIF
- `templates/azdo-dependabot-pipeline.tmpl` — Community Dependabot pipeline with explicit `resources: repositories:`
- `templates/azdo-gasado-security-pipeline.tmpl` — GASADO dependency scanning + OSV/Trivy SARIF publication
- `templates/azdo-artifacts-nuget-config.tmpl` — Single-feed hardened `NuGet.config` for Azure Artifacts
