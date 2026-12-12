# Multi-Ecosystem Hardening Playbook

Production hardening configurations for Python, .NET, Go, Rust, Java/JVM, and Containers/IaC. Each section enforces deterministic lockfiles, dependency confusion prevention, cooldowns, and cryptographic or reachability-aware verification.

---

## Python (`uv` & `pip` 26.1+)

### Deterministic Lockfiles (`uv`)

`uv.lock` records cryptographic SHA-256 hashes for every wheel and source distribution across target platforms. Enforce exact lockfile synchronization in CI:

```bash
# CI: fail if uv.lock is missing, out of date with pyproject.toml, or hashes mismatch
uv sync --frozen --locked
```

### Cooldowns (`uv` & `pip` 26.1+)

Configure release-age cooldowns in `pyproject.toml` so `uv` ignores newly published distributions until the quarantine window expires, with explicit per-package overrides for emergency security patches:

```toml
[tool.uv]
exclude-newer = "7 days"

[tool.uv.exclude-newer-package]
# Emergency security patch bypass (use ISO-8601 timestamp or relative window)
urllib3 = "2026-06-01T00:00:00Z"
```

For `pip` 26.1+, enforce upload-age cooldowns alongside strict hash verification:

```bash
pip install \
  --uploaded-prior-to P7D \
  --require-hashes \
  -r requirements.lock
```

### Vulnerability & Malware Auditing (`uv`)

Run `uv audit` with malware-check telemetry enabled in CI and configure ignore rules or severity thresholds in `pyproject.toml`:

```toml
[tool.uv.audit]
# Fail CI on known vulnerabilities; document any temporary ignores with expiry
ignore = []
```

```bash
UV_MALWARE_CHECK=1 uv audit
```

### Dependency Confusion Defense

Route all installs through a single private registry proxy (`--index-url`) that mirrors approved PyPI packages internally.

**FORBID `--extra-index-url`.** `pip` and other resolvers treat `--index-url` and `--extra-index-url` as an unordered union: they query both indices and install whichever package has the highest version number regardless of origin. An attacker who registers your internal package name on public PyPI with version `99.0.0` will win resolution automatically.

```ini
# pip.conf / PIP_INDEX_URL — single controlled index only
[global]
index-url = https://artifacts.internal.example/repository/pypi-group/simple
no-cache-dir = true
```

In `pyproject.toml` for `uv`, pin explicit named indices with `explicit = true` so packages only resolve from their designated index.

### Renovate Manager Naming Pitfalls

When restricting Renovate via `enabledManagers` in `renovate.json`, Python projects frequently fail to receive updates due to manager name mismatches:

| File / Tool | Correct Renovate Manager | Common Mistake |
| :--- | :--- | :--- |
| `pyproject.toml` (PEP 621 / `uv`) | `pep621` | Specifying `uv` alone (which handles `uv.lock` maintenance, not `pyproject.toml` constraints) |
| `requirements.in` / `pip-tools` | `pip-compile` | Using `pip_requirements` for `.in` files |
| `requirements.txt` | `pip_requirements` | Omitting when hash-pinned lockfiles are separate |
| `uv.lock` refresh | `lockFileMaintenance` (option) | Treating `uv` as a standalone manifest parser |

### PEP 740 Attestations (External Verification Required)

**Warning:** Neither `pip` nor `uv` verifies PEP 740 cryptographic attestations at install time. Relying on `pip install` or `uv sync` alone provides zero SLSA/OIDC provenance protection.

Verify PEP 740 attestations externally in CI or pre-cache promotion pipelines using `pypi-attestations`:

```bash
# Verify a downloaded wheel or sdist against its expected GitHub source repository
pypi-attestations verify pypi \
  --repository <owner>/<repo> \
  dist/<package>-<version>-py3-none-any.whl
```

---

## .NET / NuGet

### Central Package Management (`Directory.Packages.props`)

Enforce a single version truth across all `.csproj` files in the solution, enable transitive pinning, forbid local overrides, and inject security analyzers globally:

```xml
<!-- Directory.Packages.props -->
<Project>
  <PropertyGroup>
    <ManagePackageVersionsCentrally>true</ManagePackageVersionsCentrally>
    <CentralPackageTransitivePinningEnabled>true</CentralPackageTransitivePinningEnabled>
    <CentralPackageVersionOverrideEnabled>false</CentralPackageVersionOverrideEnabled>
  </PropertyGroup>

  <ItemGroup>
    <GlobalPackageReference Include="Microsoft.CodeAnalysis.NetAnalyzers" Version="9.0.0" />
  </ItemGroup>

  <ItemGroup>
    <PackageVersion Include="Newtonsoft.Json" Version="13.0.3" />
    <!-- Exact transitive pin syntax using bracket notation -->
    <PackageVersion Include="System.Text.Json" Version="[8.0.5]" />
  </ItemGroup>
</Project>
```

Use exact version bracket syntax (`Version="[1.2.3]"`) when pinning a transitive dependency to prevent NuGet from floating upward to a newer minor/patch version.

### Deterministic Lockfiles

Enable `packages.lock.json` generation in `Directory.Build.props` and enforce locked-mode restore in CI:

```xml
<!-- Directory.Build.props -->
<Project>
  <PropertyGroup>
    <RestorePackagesWithLockFile>true</RestorePackagesWithLockFile>
  </PropertyGroup>
</Project>
```

```bash
# CI: fail if packages.lock.json is missing or out of sync
dotnet restore --locked-mode
```

### Dependency Confusion Defense (`nuget.config`)

Always `<clear />` inherited machine/user sources and define `<packageSourceMapping>` so internal package prefixes never leak to `nuget.org` and public packages cannot be shadowed:

```xml
<!-- nuget.config -->
<?xml version="1.0" encoding="utf-8"?>
<configuration>
  <packageSources>
    <clear />
    <add key="nuget.org" value="https://api.nuget.org/v3/index.json" />
    <add key="internal-feed" value="https://pkgs.internal.example/nuget/v3/index.json" />
  </packageSources>

  <packageSourceMapping>
    <packageSource key="internal-feed">
      <package pattern="Company.*" />
    </packageSource>
    <packageSource key="nuget.org">
      <package pattern="*" />
    </packageSource>
  </packageSourceMapping>

  <auditSources>
    <clear />
    <add key="nuget.org-audit" value="https://data.nuget.org/v3/index.json" />
  </auditSources>
</configuration>
```

Diagnostics and caveats:
- **`NU1507` warning:** Triggered when multiple `<packageSources>` are configured without `<packageSourceMapping>`. Treat `NU1507` as an error in CI.
- **Verify active mappings:** Run `dotnet restore -v diag | grep -i "Mapped package"` to confirm every package resolved from its intended feed.
- **CLI metadata command limitation:** Informational commands such as `dotnet package search` do not apply `<packageSourceMapping>` identically to `dotnet restore` and may query all configured feeds.

### `NuGetAudit` Configuration

Configure `NuGetAudit` in `Directory.Build.props` to scan both direct and transitive dependencies (`NuGetAuditMode=all`), and fail CI/Release builds on High (`NU1903`) and Critical (`NU1904`) advisories:

```xml
<!-- Directory.Build.props -->
<Project>
  <PropertyGroup>
    <NuGetAudit>true</NuGetAudit>
    <NuGetAuditMode>all</NuGetAuditMode>
    <NuGetAuditLevel>low</NuGetAuditLevel>
    <!-- NU1900: audit source error, NU1901: low, NU1902: moderate, NU1903: high, NU1904: critical, NU1905: audit warning -->
    <WarningsAsErrors Condition="'$(CI)' == 'true' or '$(Configuration)' == 'Release'">$(WarningsAsErrors);NU1903;NU1904</WarningsAsErrors>
  </PropertyGroup>
</Project>
```

**Private feed advisory gap:** Many private NuGet proxies (Artifactory, Nexus, Azure Artifacts) do not mirror the NuGet vulnerability database. Without `<auditSources>` pointing to `https://data.nuget.org/v3/index.json` (as shown in `nuget.config` above), `NuGetAudit` silently emits `NU1900` or returns zero findings.

### Verification & Dependency Tree Inspection

```bash
# Verify package signatures and integrity
dotnet nuget verify --all path/to/package.nupkg

# Trace why a transitive package is present in the graph
dotnet nuget why <package-name>
```

---

## Go

### Checksum Database & Private Modules

Go verifies every downloaded module zip and `go.mod` against the global cryptographic transparency log (`sum.golang.org`) via `go.sum`. Never disable `GOSUMDB` globally; instead, scope internal module prefixes with `GOPRIVATE`:

```bash
# Internal modules bypass public proxy and checksum DB
export GOPRIVATE="github.com/my-org/*,git.internal.example/*"
export GOSUMDB="sum.golang.org"
```

### CI Drift Check

Verify `go.mod` and `go.sum` are clean and deterministic in CI without mutating them:

```bash
go mod verify
go mod tidy && git diff --exit-code go.mod go.sum
```

### Symbol-Level Reachability (`govulncheck`)

`govulncheck` analyzes your actual call graph and only alerts on vulnerabilities whose vulnerable functions or methods are reachable from your code:

```bash
# Human-readable reachability scan
govulncheck ./...

# Export SARIF for GitHub Code Scanning / Security tab
govulncheck -format sarif ./... > govulncheck.sarif
```

### Dependency Tree & Typosquat Auditing

```bash
# Inspect full module dependency edges
go mod graph

# Explain why a specific module is included
go mod why -m <module-path>
```

Review `go.mod` diffs carefully for import URL typosquats (e.g., `github.com/gorilla/muxx` vs `github.com/gorilla/mux`).

### Go Standard Library Fast-Track Patching

Vulnerabilities in Go standard library packages (`net/http`, `crypto/*`, `encoding/*`) are resolved by bumping the Go toolchain directive (`go 1.24.x` / `toolchain go1.24.x`) in `go.mod` and rebuilding with the patched Go release rather than upgrading third-party modules.

---

## Rust / Cargo

### Deterministic Builds (`Cargo.lock`)

Commit `Cargo.lock` for all binaries, services, and workspace roots, and enforce locked execution in CI:

```bash
cargo fetch --locked
cargo build --locked --release
cargo test --locked
```

### Vulnerability & Policy Enforcement (`cargo-audit` & `cargo-deny`)

**Critical `cargo audit` caveat:** Running plain `cargo audit` exits `0` (passes CI) when dependencies have **unmaintained**, **unsound**, or **yanked** advisories—only CVE/RUSTSEC vulnerability advisories fail by default. Always pass `--deny warnings`:

```bash
cargo audit --deny warnings
```

Enforce comprehensive supply chain policy (advisories, license allowlists, banned crates, duplicate version limits, and allowed registries/git sources) with `cargo-deny`:

```bash
cargo deny check
```

Reference `templates/cargo-deny-security.tmpl` for a production-ready `deny.toml` baseline.

### Day-Zero Supply Chain Auditing (`cargo-vet`, `cargo-supply-chain`, `cackle`)

Malicious crates published to crates.io often have no RustSec advisory yet. Layer three additional controls:

1. **`cargo vet`** — Require every third-party crate version to be audited or covered by trusted upstream audit sets (Mozilla, Google, Bytecode Alliance):
   ```bash
   cargo vet
   ```
2. **`cargo supply-chain`** — Audit publisher identities, bus factor, and sudden maintainer changes:
   ```bash
   cargo supply-chain publishers
   ```
3. **`cackle`** — Enforce fine-grained capability ACLs (`cackle.toml`) restricting which crates may invoke `unsafe`, network, filesystem, or process-spawning APIs.

### Build Script & Proc-Macro Execution Caveat

**Stable Cargo cannot disable `build.rs` build scripts or procedural macros during compilation.** Both execute arbitrary Rust code on the build host at compile time. Mitigate this risk by:
- Running untrusted or PR builds inside ephemeral, rootless containers with **egress network filtering** (no internet access after `cargo fetch --locked`).
- Requiring `cargo vet` audit coverage and `cackle` capability policies before any new dependency enters `Cargo.lock`.

---

## Java / JVM (Gradle & Maven)

### Gradle Strict Dependency Locking

Enable strict locking across all project configurations **and** explicitly lock `buildscript` / plugin classpaths.

**Critical caveat:** `dependencyLocking { lockAllConfigurations() }` does **NOT** lock Gradle plugins or `buildscript` dependencies, which execute arbitrary JVM bytecode at build time. Lock both explicitly:

```kotlin
// settings.gradle.kts / build.gradle.kts
dependencyLocking {
    lockMode.set(LockMode.STRICT)
    lockAllConfigurations()
}

buildscript {
    configurations.classpath {
        resolutionStrategy.activateDependencyLocking()
    }
}
```

Never combine `-SNAPSHOT` versions with strict dependency locking, and use `constraints {}` blocks in `dependencies` to pin vulnerable transitive artifacts without forcing direct dependency bumps. Reference `templates/gradle-locking-verification.tmpl` for the complete configuration.

### Gradle Dependency Verification (`verification-metadata.xml`)

Generate SHA-256 and PGP verification metadata from a clean, cache-free resolution:

```bash
./gradlew --write-verification-metadata sha256 \
  --no-build-cache \
  --refresh-dependencies
```

Harden `gradle/verification-metadata.xml` before committing:
- Commit ASCII-armored PGP public keys in `gradle/verification-keyring.keys`.
- Set `<key-servers enabled="false"/>` so Gradle never fetches unverified keys from remote key servers at build time.
- Annotate manually trusted artifacts with `reason="..."` attributes.

**Important caveats:**
- `verification-metadata.xml` generation is sensitive to Gradle's local cache state; always regenerate with `--no-build-cache --refresh-dependencies`.
- `verification-metadata.xml` verifies artifact integrity (checksums/signatures) but **does NOT replace `gradle.lockfile` for Software Composition Analysis (SCA)**—keep both committed.

### Maven Hardening & Automated Remediation

Maven resolves version conflicts using **nearest-wins** mediation (shortest path in the dependency tree, then declaration order). Override transitive vulnerabilities deterministically in `<dependencyManagement>`:

```xml
<dependencyManagement>
  <dependencies>
    <dependency>
      <groupId>com.fasterxml.jackson.core</groupId>
      <artifactId>jackson-databind</artifactId>
      <version>2.18.2</version>
    </dependency>
  </dependencies>
</dependencyManagement>
```

Inspect mediation, run guided remediation, and apply deterministic OpenRewrite recipes:

```bash
# Inspect resolved dependency tree and mediation winners
mvn dependency:tree -Dverbose

# Guided remediation with OSV-Scanner v2
osv-scanner fix -M pom.xml

# Automated OpenRewrite best-practices upgrade
mvn -U org.openrewrite.maven:rewrite-maven-plugin:run \
  -Drewrite.recipeArtifactCoordinates=org.openrewrite.recipe:rewrite-migrate-java:LATEST \
  -Drewrite.activeRecipes=org.openrewrite.maven.BestPractices
```

---

## Containers / OCI & IaC

### Immutable Digest Pinning

Pin every `FROM` instruction—including multi-stage build stages—to an immutable `@sha256:...` digest:

```dockerfile
FROM node:24-bookworm-slim@sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef AS builder
```

### Layer-Aware Image Scanning

Scan built OCI images with layer attribution to distinguish base-image OS packages from application-layer dependencies:

```bash
# OSV-Scanner layer-aware container scan
osv-scanner scan image my-registry/my-app:1.4.2

# Syft SBOM + Grype vulnerability scan
syft my-registry/my-app:1.4.2 -o cyclonedx-json=image.cdx.json
grype sbom:image.cdx.json --fail-on high
```

If using Trivy, **pin Trivy by immutable digest/version to `>= 0.72.0`** due to the `GHSA-69fq-xp46-6x23` scanner supply chain compromise affecting earlier releases.

### Cryptographic Image & Provenance Verification

Verify Sigstore image signatures and SLSA provenance attestations before deploying or using a base image:

```bash
# Verify keyless Cosign signature
cosign verify \
  --certificate-identity-regexp="^https://github.com/<owner>/<repo>/.*" \
  --certificate-oidc-issuer="https://token.actions.githubusercontent.com" \
  ghcr.io/<owner>/<image>@sha256:<digest>

# Verify SLSA provenance attestation
cosign verify-attestation \
  --type slsaprovenance \
  --certificate-identity-regexp="^https://github.com/<owner>/<repo>/.*" \
  --certificate-oidc-issuer="https://token.actions.githubusercontent.com" \
  ghcr.io/<owner>/<image>@sha256:<digest>
```

**Cosign 3 compatibility note:** When verifying legacy attestations produced by `slsa-github-generator` that use older bundle formats, pass `--new-bundle-format=false` to `cosign verify-attestation` (or verify directly with `slsa-verifier verify-image`).

### Terraform IaC Provider Lockfile

Commit `.terraform.lock.hcl` with hashes for all developer and CI/CD target platforms so `terraform init -lockfile=readonly` enforces exact provider binaries:

```bash
terraform providers lock \
  -platform=linux_amd64 \
  -platform=darwin_arm64 \
  -platform=linux_arm64
```
