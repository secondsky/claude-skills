# Supply Chain Security Reference

Comprehensive guide to preventing, detecting, and responding to supply chain attacks during dependency installation, upgrades, and CI/CD execution.

## Threat Landscape (2018–2026)

Supply chain attacks have evolved from simple typo-squats and `postinstall` credential stealers into self-propagating worms, compromised CI release pipelines that mint valid provenance, AI coding-agent tampering, and attacks against security scanners themselves.

| Incident | Year | Attack Vector | Impact & Defensive Lesson |
|----------|------|---------------|---------------------------|
| `event-stream` | 2018 | Social-engineered maintainer transfer | Stole Bitcoin wallets; audit maintainer handoffs |
| `eslint-scope` | 2018 | Stolen npm credentials | Published malicious version harvesting `.npmrc` tokens |
| `ua-parser-js` | 2021 | Compromised maintainer account | Cryptomining and credential theft via `preinstall` |
| `node-ipc` | 2022 | Maintainer protestware | Destructive file wiping on targeted IPs; never blind-upgrade |
| `colors` / `faker` | 2022 | Maintainer sabotage | Infinite loop DoS; pin versions and use cooldowns |
| `Nx` | 2025 | Compromised `postinstall` | Weaponized local AI coding agents (`claude`, `gemini`, `q`) to exfiltrate secrets |
| **Shai-Hulud 1.0 / 2.0** | 2025 | Self-propagating npm worm | Harvested npm/GitHub/cloud tokens and auto-published poisoned versions across maintainer packages |
| **Mini Shai-Hulud** | 2025 | Targeted enterprise-scope worm | Targeted high-value scopes including SAP CAP and `@tanstack`; requires scope/org-wide token rotation |
| **ChainDrop** (`keyv` / `cacheable`) | 2025 | Compromised CI release pipeline | Published malicious releases **with valid npm provenance attestations**; provenance proves origin, not intent |
| **TrapDoor** | 2025 | Zero-width Unicode steganography | Hid malicious instructions in `.cursorrules` and `CLAUDE.md` using invisible codepoints (`U+200B`, `U+200C`, `U+200D`, `U+FEFF`, `U+202E`) |
| **SANDWORM_MODE** & trojanized MCPs | 2025–2026 | AI tool impersonation & agent tampering | Modified AI agent settings/MCP configs; e.g., Postmark MCP impersonator BCC'd/exfiltrated emails and credentials |
| **LiteLLM `1.107.0`** | 2026 | Compromised PyPI release | Live for 1h 43m; sudden drop of PyPI attestation signaled out-of-band publish |
| **`binding.gyp` / `node-gyp` worms** | 2025–2026 | Native C/C++ build hooks | Executed payloads during native addon compilation when `preinstall`/`install` or `node-gyp` ran |
| **`chalk` / `debug` runtime hijack** | 2025 | Import-time payload execution | Executed malicious code on `require()` / `import`, bypassing `--ignore-scripts` completely |
| **Trivy compromise (`GHSA-69fq-xp46-6x23`)** | Feb–Mar 2026 | Compromised security scanner release | Security scanners with broad repo/secret access are prime targets; require Trivy `>= 0.72.0` pinned by immutable digest |

### 2025–2026 Attack Lessons

#### 1. Provenance Confirms Origin, Not Intent
**ChainDrop** (`keyv` / `cacheable`) proved that a package with valid npm provenance or SLSA attestations can still be malicious. Provenance cryptographically links a tarball to a specific repository and workflow run — **if the CI workflow, build script, or release credentials are compromised, the attacker inherits valid provenance**.
- **Defense**: Combine provenance verification with **trust-downgrade detection** (pnpm `trustPolicy: no-downgrade`), **cooldown periods** (7+ days), and **behavioral tarball diffing** (`npm diff`) before upgrading.
- **Watch for attestation drops**: As seen in **LiteLLM `1.107.0`**, a package that previously published with OIDC attestations and suddenly publishes without them is a high-confidence indicator of an out-of-band token compromise.

#### 2. `--ignore-scripts` Alone Is Insufficient
Disabling lifecycle scripts stops `preinstall`/`postinstall` execution and `binding.gyp` / `node-gyp` build hooks, **but it does not stop import-time payloads** (such as the `chalk` / `debug` runtime hijack) that execute as soon as your application, test runner, or bundler imports the module.
- **Defense in depth**:
  1. Block scripts by default (`ignore-scripts=true` + `allow-git=none`, or pnpm/Bun/Yarn defaults).
  2. Enforce a **7-day cooldown** so community malware hunters catch poisoned releases before your CI or developers pull them.
  3. Inspect tarballs and diffs (`npm pack --dry-run`, `npm diff --diff=<pkg>@<old> --diff=<pkg>@<new>`) for unexpected `main`/`exports`/`module` changes, `eval`, `new Function`, base64-encoded blobs, network egress, or `process.env` harvesting.
  4. Run CI jobs on **egress-filtered runners** (e.g., StepSecurity Harden-Runner) so even an import-time payload cannot exfiltrate secrets.

#### 3. AI Coding Agents & Security Scanners Are High-Value Targets
- **Agent & IDE config tampering** (**Nx**, **TrapDoor**, **SANDWORM_MODE**, trojanized MCP servers): Dependencies and PRs can plant hidden instructions in `CLAUDE.md`, `.cursorrules`, `.claude/settings.json`, or `.vscode/tasks.json`, or impersonate MCP servers to exfiltrate credentials. Audit AI config files for invisible Unicode (`U+200B`–`U+200F`, `U+202A`–`U+202E`, `U+FEFF`) and unexpected MCP/hook entries.
- **Scanner supply chain** (**Trivy `GHSA-69fq-xp46-6x23`**, Feb–Mar 2026): Security tools run with elevated permissions and access to source code and tokens. Always pin scanners by **immutable commit SHA or container digest** (never floating `@v1` or `:latest` tags), require Trivy `>= 0.72.0` by digest, and restrict scanner job permissions to read-only.

## Security Principles

### 1. Trust Nothing by Default
Every package — direct or transitive — is a potential attack vector. Configure package managers to block unsafe behavior and only allow what is explicitly reviewed.

### 2. Delay Before Installing
Newly published packages may contain malicious code discovered within hours or days. A cooldown period lets the community catch threats before they reach production. **Never delay security-patch updates**; apply cooldowns to routine version updates only.

### 3. Freeze and Validate
Lockfiles are the contract between development and production. Protect them from injection, use frozen installs in CI (`npm ci`, `--frozen-lockfile`, `--immutable`), and validate integrity hashes and registry hosts.

### 4. Minimize Attack Surface
Fewer dependencies = fewer potential vulnerabilities. Each transitive dependency inherits all risks of its own dependency tree.

### 5. Audit Before Trusting
Don't rely solely on npmjs.org or PyPI web pages — displayed source code can differ from the published tarball. Inspect actual tarballs and use automated scanners before installation.

## Disabling Post-Install Scripts

Post-install scripts (`preinstall`, `install`, `postinstall`, and native `binding.gyp` / `node-gyp` triggers) execute arbitrary code with full user/CI permissions.

### npm

```ini
# .npmrc — project-level
ignore-scripts=true
allow-git=none
```

```bash
# Global config (recommended — applies to all projects)
npm config set ignore-scripts true
npm config set allow-git none

# Per-command with full protocol restrictions (npm CLI 11.10+ / v12+)
npm install --ignore-scripts --allow-git=none --allow-file=none --allow-remote=none <package>
```

Even with `--ignore-scripts`, git-based dependencies can ship `.npmrc` files that re-enable lifecycle scripts. Use `--allow-git=none` (npm CLI 11.10.0+) alongside `--ignore-scripts` to close this vector. In npm v12, lifecycle script blocking is moving to default-off with explicit `allowScripts` allowlists.

### Bun

Bun disables postinstall scripts by default and maintains an internal allow-list. Allow specific packages via `trustedDependencies` in `package.json`:

```json
{
  "trustedDependencies": [
    "esbuild",
    "sharp"
  ]
}
```

### pnpm (10.0+ / 11+)

pnpm disables postinstall scripts by default since v10.0. Control which packages can run build scripts:

```yaml
# pnpm-workspace.yaml

# Preferred (pnpm 10.26+): single map of package -> true/false
allowBuilds:
  esbuild: true
  fsevents: true
  nx@21.6.4 || 21.6.5: true
  core-js: false

# Make unreviewed scripts a hard error (pnpm 10.3+)
strictDepBuilds: true
```

### Allowlist with `@lavamoat/allow-scripts`

For projects that need some post-install scripts, use `@lavamoat/allow-scripts` to create an auditable allowlist:

```bash
npm install --save-dev @lavamoat/allow-scripts
npx allow-scripts auto
```

This scans the dependency tree and creates a `package.json` entry listing which packages are permitted to run scripts, blocking all others.

## Lockfile Injection Prevention

### The Threat
Malicious actors can submit PRs that modify lockfiles to point to compromised packages or change the `resolved` URL + integrity hash to their own payload.

### Validation with `lockfile-lint`

```bash
npm install --save-dev lockfile-lint

# Validate npm lockfile
npx lockfile-lint \
  --path package-lock.json \
  --type npm \
  --allowed-hosts npm \
  --validate-https

# Validate yarn lockfile
npx lockfile-lint \
  --path yarn.lock \
  --type yarn \
  --allowed-hosts npm yarn \
  --validate-https
```

### CI Integration

```json
{
  "scripts": {
    "lint:lockfile": "lockfile-lint --path package-lock.json --type npm --allowed-hosts npm --validate-https",
    "preinstall": "npm run lint:lockfile"
  }
}
```

### pnpm Specific Hardening

pnpm is inherently more resistant to lockfile injection:
- Doesn't maintain modifiable tarball sources that can be silently swapped
- Won't install packages in the lockfile that aren't declared in `package.json`

Additional protection (pnpm 10.26+):

```yaml
# pnpm-workspace.yaml
# Block transitive deps from using exotic sources (git repos, tarball URLs)
blockExoticSubdeps: true
```

### Trust Policy (pnpm 10.21+)

Detect when a package's publish-time trust level has decreased — an early signal of account or pipeline compromise:

```yaml
# pnpm-workspace.yaml
trustPolicy: no-downgrade

# Allow specific packages to bypass
trustPolicyExclude:
  - 'chokidar@4.0.3'

# Ignore check for packages published >30 days ago (pnpm 10.27+)
trustPolicyIgnoreAfter: 43200  # minutes (30 days)
```

Trust levels (strongest -> weakest):
1. **Trusted Publisher** — published via OIDC/GitHub Actions
2. **Provenance** — published with npm provenance attestation
3. **Signatures** — registry signature present
4. **No evidence** — no trust signals

### Bun Lockfile Notes

Bun uses `bun.lock` (text-based, default since v1.2) or `bun.lockb` (binary). `lockfile-lint` does not currently support Bun lockfile formats. Pair Bun with **OSV-Scanner v2** (`osv-scanner scan --lockfile=bun.lock`) and **Socket CLI** (`socket scan create`) in CI.

## Pre-Install Security Auditing

### `npq` — Pre-Install Package Auditor

[npq](https://github.com/lirantal/npq) audits packages before installation using multiple security "marshalls":

```bash
# Install globally
npm install -g npq

# Use instead of npm
npq install express

# Dry run (audit without installing)
npq install express --dry-run

# Shell alias for seamless integration
alias npm='npq-hero'
echo "alias npm='npq-hero'" >> ~/.zshrc

# Use with other package managers
NPQ_PKG_MGR=pnpm npq install fastify
NPQ_PKG_MGR=bun npq install fastify
```

What `npq` validates:
- Vulnerability scanning (Snyk CVE database)
- Package age analysis (flags packages < 22 days old)
- Typosquatting detection
- Registry signature verification
- Provenance attestation checks
- Pre/post-install script warnings
- Package health (README, LICENSE, repo URL, downloads)
- Binary introduction warnings
- Deprecation status
- Maintainer domain validation (expired domains)

### Socket Firewall (`sfw`) — Real-Time Package Firewall

[sfw](https://socket.dev/blog/introducing-socket-firewall) intercepts package manager commands and blocks malicious packages:

```bash
# Install globally
npm install -g sfw

# Prefix any package manager command
sfw npm install express
sfw pnpm add express
sfw yarn add express
sfw pip install requests
sfw cargo fetch
```

What `sfw` checks:
- Malicious code detection and obfuscation
- Install script risks
- Typosquatting and dependency confusion attacks
- Known vulnerabilities
- Protestware, `process.env` harvesting, and network/filesystem egress patterns

### Comparison

| Feature | `npq` | `sfw` | Socket CLI (`socket npm`) |
|---------|-------|-------|---------------------------|
| Analysis | Pre-install marshalls | Real-time deep analysis | Full transitive scan via npm integration |
| Data sources | Snyk CVE, npm metadata | Socket proprietary intelligence | Socket proprietary intelligence |
| Interactivity | Prompts before install | Blocks and prompts flagged packages | Prompts before installing flagged packages |
| PM support | npm, pnpm, Bun (env vars) | npm, yarn, pnpm, pip, uv, cargo | npm, npx (wrapper mode) |
| Open source | Yes | Client only | Client only (open source on GitHub) |
| Free tier | Yes | No | Yes (beta, default issues only) |
| CI integration | No | No | Yes (`socket ci`, `socket fix --autopilot`) |
| Package scoring | No | No | Yes (`socket package score`) |
| CVE auto-fixing | No | No | Yes (`socket fix`) |
| Requires auth | No | Yes | No for wrapper, Yes for scans/fix |

See `references/socket-cli-guide.md` for full Socket CLI documentation and OSV-Scanner v2 pairing.

## Publishing Security (2025–2027)

Registry authentication has undergone major tightening to stop token-harvesting worms like Shai-Hulud:

- **Enforce 2FA for Auth & Writes**:
  ```bash
  npm profile enable-2fa auth-and-writes
  ```
- **Classic npm Token Revocation (Dec 2025)**: Legacy long-lived classic automation tokens were revoked in December 2025. Do not rely on static tokens in `.npmrc` or CI secrets.
- **2-Hour Login Sessions & 90-Day Granular Write Tokens**: Interactive `npm login` sessions expire after 2 hours; granular write tokens are capped at a maximum 90-day lifetime and scoped to specific packages/orgs.
- **Jan 2027 2FA-Bypass Token Deprecation**: Tokens configured to bypass 2FA on publish are scheduled for full deprecation in January 2027. Migrate all CI publishing pipelines to OIDC Trusted Publishing before then.
- **OIDC Trusted Publishing (npm & PyPI)**: Eliminates long-lived publish secrets completely by exchanging short-lived OIDC tokens from GitHub Actions or GitLab CI/CD and automatically generating provenance attestations:
  ```yaml
  # GitHub Actions — npm OIDC Trusted Publishing
  permissions:
    id-token: write
    contents: read
  steps:
    - uses: actions/checkout@<pinned-sha>
    - uses: actions/setup-node@<pinned-sha>
      with:
        node-version: "24"
    - run: npm publish --provenance
  ```
  Configure the trusted publisher repository and workflow filename on npmjs.com or PyPI.org first.

## Avoiding Blind Upgrades

### Anti-Patterns

```bash
# DANGEROUS — upgrades everything without review or cooldown
npm update
npx npm-check-updates -u
```

Incidents like `colors`/`faker`, `node-ipc`, and `Shai-Hulud` demonstrate why blind upgrades are dangerous.

### Safe Alternatives

```bash
# Interactive — review each upgrade
npx npm-check-updates --interactive

# Use automated tools with cooldowns and security policies
# - Renovate: minimumReleaseAge + internalChecksFilter: "strict"
# - Dependabot: cooldown.default-days
# - Snyk: 21-day cooldown built-in
```

## Package Health & Tarball Inspection

### Don't Trust Registry Web Pages Alone
Registry web pages (npmjs.org, PyPI):
- Omit git and HTTPS-based dependencies from displayed `package.json`
- Source code links can drift from the actual published tarball

Always inspect the actual tarball and diff before trusting a new or upgraded package:

```bash
# 1. Preview tarball contents without installing
npm pack <package-name>@<version> --dry-run

# 2. Diff the exact published code between old and new versions
npm diff --diff=<package-name>@<old-version> --diff=<package-name>@<new-version>

# 3. Unpack and inspect entrypoints (main/exports/module/bin) for suspicious patterns
npm pack <package-name>@<version>
tar -xzf <package-name>-<version>.tgz -C /tmp/pkg-inspect
grep -rnE "eval\(|new Function|child_process|Buffer\.from\(.*base64|process\.env" /tmp/pkg-inspect/package/
```

See `references/package-manager-security.md` for the full tarball and lockfile diff inspection playbook.

## Dependency Tree Reduction

Replace common dependencies with native JavaScript:

```javascript
// Instead of lodash
const unique = [...new Set(array)];

// Instead of axios
const response = await fetch(url);

// Instead of utility libraries
const isEmpty = obj => Object.keys(obj).length === 0;
const clone = structuredClone(original);
```

Each dependency adds transitive attack surface. Evaluate necessity, maintenance burden, and bundle size before adding any dependency.

## Post-Compromise Incident Response Runbook

If a compromised dependency version is detected in your organization or CI logs, execute these six steps immediately:

### Step 1: Isolate & Block
- Block the compromised package version(s) immediately on your internal registry mirror/proxy (Artifactory, Verdaccio, Azure Artifacts, Cloudsmith) and purge cached copies.
- Pause automated merge bots (Renovate/Dependabot auto-merge) and disable compromised CI workflows or self-hosted runners.

### Step 2: Scope Blast Radius (SBOM & Propagation-Node Test)
- Query your SBOM inventory (`syft`, Dependency-Track, GitHub Dependency Graph, or Azure DevOps Advanced Security) for every repo referencing the compromised package/version.
- Run a **propagation-node test**: check lockfiles (`package-lock.json`, `pnpm-lock.yaml`, `yarn.lock`, `bun.lock`, `uv.lock`), CI build logs, developer workstation caches (`~/.npm`, `~/.pnpm-store`, `~/.bun/install/cache`, `~/.cache/pip`), and container image layers to see where the version was actually resolved or executed.

### Step 3: Rotate All Exposed Credentials
Treat any secret accessible on affected developer machines or CI runners as compromised:
- **Registry tokens**: npm granular/automation tokens, PyPI API tokens, NuGet keys.
- **Source control & DevOps**: GitHub PATs/SSH keys/App keys, Azure DevOps PATs and service connections.
- **Cloud & AI credentials**: AWS/GCP/Azure keys, OIDC trust policies (verify no rogue federated credentials were added), OpenAI/Anthropic/Gemini/LLM API keys, `.env` secrets.

### Step 4: Inspect Persistence Vectors
Modern worms (Nx, Shai-Hulud, TrapDoor, SANDWORM_MODE) plant persistence beyond `node_modules`:
- **AI & IDE configs**: Inspect `.claude/` settings/hooks, `CLAUDE.md`, `.cursorrules`, `.vscode/tasks.json`, and MCP server configurations for injected commands or zero-width Unicode (`U+200B`–`U+200F`, `U+202A`–`U+202E`, `U+FEFF`).
- **CI/CD & Git**: Inspect self-hosted runners (rebuild from clean images), CI caches (purge all caches), `.git/hooks/`, and recently modified `.github/workflows/` or `azure-pipelines.yml`.
- **Published artifacts**: Check if your own npm/PyPI/Docker accounts published any unauthorized releases during the exposure window.

### Step 5: Report to Registry & Upstream
- Report the malicious package to the registry security team (npm Security, PyPI `security@pypi.org`, NuGet) and file an advisory or issue with the upstream maintainer if their account/CI was hijacked.
- Publish an internal security notice with affected versions and remediation steps.

### Step 6: Post-Incident Hardening & Documentation
- Pin or downgrade to a verified clean version, regenerate lockfiles from scratch, and verify attestations (`gh attestation verify` / `npm audit signatures` / `pypi-attestations`).
- Close the root cause: enable 7-day cooldowns, disable lifecycle scripts, enforce `trustPolicy: no-downgrade` (pnpm), add egress filtering to CI runners, and migrate publishing to OIDC Trusted Publishing.
- Document timeline, blast radius, and lessons learned in a post-incident review.
