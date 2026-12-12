# Staged Upgrade Strategies

Detailed guide for incremental dependency upgrades with codemod automation, behavioral audits, monorepo catalogs, and worktree-isolated rollbacks.

## Upgrade Planning

### Phase 1: Assessment

```bash
# Identify current versions
npm list --depth=0
pnpm list --depth=0
bun pm ls  # Bun

# Check for available updates
npm outdated
pnpm outdated
bun outdated

# Check for breaking changes
# Read CHANGELOG.md, MIGRATION.md, GitHub releases
```

### Phase 2: Ordering

Upgrade in dependency order — foundations first:

```text
1. TypeScript / build tools (for major TS 5.x -> 6 -> 7 migrations, hand off to the `typescript-migration` skill)
2. Core framework (React, Next.js, etc.)
3. Routing
4. State management
5. UI libraries
6. Testing libraries
7. Dev dependencies
```

### Phase 3: Execution

Upgrade one major version at a time with explicit, cooldown-verified versions and testing between each step:

```bash
# Step 1: Create feature branch from origin/main
git checkout -b upgrade/react-19 origin/main

# Step 2: Upgrade to explicit pinned version (never unverified @latest on production deps)
bun add react@19.2.4 react-dom@19.2.4

# Step 3: Test immediately
bun test
bunx tsc --noEmit
bun run build

# Step 4: Fix issues, commit
git add -A && git commit -m "chore: upgrade react to 19.2.4"

# Step 5: Continue to next package
```

## Codemod-First Workflows

Run official ecosystem codemods before manual edits to minimize mechanical churn:

### JavaScript / TypeScript (React & Next.js)

```bash
# Built-in Next.js upgrade codemods
bunx @next/codemod@latest upgrade

# Specific Next.js transforms
bunx @next/codemod new-link src/
bunx @next/codemod next-image-to-legacy-image src/

# React codemods
bunx react-codeshift \
  --parser tsx \
  --transform react-codeshift/transforms/rename-unsafe-lifecycles.js \
  src/

# Generic jscodeshift transform
bunx jscodeshift -t https://raw.githubusercontent.com/ReactTraining/react-router/main/packages/react-router/codemods/5.x-6.x.ts src/
```

### Java / Maven (OpenRewrite)

```bash
# Run OpenRewrite recipes for framework or Java LTS upgrades
mvn -U org.openrewrite.maven:rewrite-maven-plugin:run \
  -Drewrite.recipeArtifactCoordinates=org.openrewrite.recipe:rewrite-migrate-java:LATEST \
  -Drewrite.activeRecipes=org.openrewrite.java.migrate.UpgradeToJava21
```

### Python (Ruff / Pyupgrade)

```bash
# Modernize Python syntax to target version (e.g. Python 3.12+)
uvx ruff check --select UP --fix .
```

## Behavioral Audits (`git grep`)

Compilers and type-checkers catch API signature changes, but **miss silent behavioral regressions**. After major upgrades, audit call sites with `git grep` for:

- **Default values:** Changed pagination limits, timeout defaults, or strictness flags (e.g., `fetch` caching defaults, `cookie` `SameSite` defaults).
- **Sort & map ordering:** Locale-sensitive sorting, insertion-order assumptions, or `Object.keys` / `Map` iteration changes.
- **Timezone & DST handling:** Date library upgrades (`date-fns`, `luxon`, `dayjs`, `ZoneInfo`) changing UTC vs. local-time coercion.
- **Error class hierarchies:** Renamed error codes, changed `.cause` chaining, or HTTP client status-throwing behavior.
- **Serialization formats:** `JSON.stringify` replacer/BigInt behavior, YAML 1.1 vs. 1.2 boolean parsing (`yes`/`no`/`on`), or `qs` array encoding.

```bash
# Example behavioral audit searches
git grep -n "new Date(" src/
git grep -n "\.sort(" src/
git grep -n "JSON\.parse\|JSON\.stringify" src/
```

## Custom Migration Scripts

### AST-Based Transformation

```javascript
// migration-script.mjs
import { readFileSync, writeFileSync } from 'fs';
import { globSync } from 'glob';
import jscodeshift from 'jscodeshift';

const files = globSync('src/**/*.{ts,tsx}');

for (const file of files) {
  const source = readFileSync(file, 'utf8');
  const j = jscodeshift(source);

  // Example: replace old import with new
  j.find(jscodeshift.ImportDeclaration, {
    source: { value: 'old-package' }
  }).forEach(path => {
    path.value.source.value = 'new-package';
  });

  const output = j.toSource();
  if (output !== source) {
    writeFileSync(file, output);
    console.log(`Updated: ${file}`);
  }
}
```

### Regex-Based Quick Fixes

```javascript
// quick-fix.mjs
import { readFileSync, writeFileSync } from 'fs';
import { globSync } from 'glob';

const replacements = [
  [/from 'old-api'/g, "from 'new-api'"],
  [/oldFunction\(/g, 'newFunction('],
  [/import \{ OldComponent \}/g, 'import { NewComponent }'],
];

const files = globSync('src/**/*.{ts,tsx}');
let totalChanges = 0;

for (const file of files) {
  let content = readFileSync(file, 'utf8');
  let changed = false;

  for (const [pattern, replacement] of replacements) {
    const matchCount = (content.match(pattern) || []).length;
    if (matchCount > 0) {
      content = content.replace(pattern, replacement);
      changed = true;
      totalChanges += matchCount;
    }
  }

  if (changed) {
    writeFileSync(file, content);
    console.log(`Updated: ${file}`);
  }
}

console.log(`Total changes: ${totalChanges}`);
```

## Peer Dependency Handling

> **Anti-Pattern / Forbidden Shortcuts:** **NEVER** use `npm install --legacy-peer-deps` or `npm install --force` as a permanent workaround. Both silently bypass compatibility contracts, hide broken runtime invariants, and mask transitive security issues.

Resolve peer dependency conflicts properly:

```bash
# 1. Inspect the exact conflict tree
npm ls <package-name>
pnpm why <package-name>

# 2. Upgrade the lagging ecosystem package, OR add a documented override/resolution
# package.json (npm overrides / pnpm.overrides / yarn resolutions):
```

```json
{
  "overrides": {
    "some-transitive-dep": "^2.1.0"
  }
}
```

Always document a short rationale and removal condition (e.g., upstream issue link) whenever adding `overrides` or `resolutions`.

## Monorepo & Workspace Catalog Upgrades

### pnpm `catalog:` (`pnpm-workspace.yaml`)

Centralize shared dependency versions in `pnpm-workspace.yaml` so all workspace packages upgrade atomically:

```yaml
# pnpm-workspace.yaml
packages:
  - "apps/*"
  - "packages/*"

catalog:
  react: 19.2.4
  react-dom: 19.2.4
  typescript: 5.9.3
```

Reference `catalog:` in each workspace `package.json`:

```json
{
  "dependencies": {
    "react": "catalog:",
    "react-dom": "catalog:"
  }
}
```

### .NET NuGet Central Package Management (`Directory.Packages.props`)

Manage .NET package versions centrally in `Directory.Packages.props` at the repo root:

```xml
<Project>
  <PropertyGroup>
    <ManagePackageVersionsCentrally>true</ManagePackageVersionsCentrally>
  </PropertyGroup>
  <ItemGroup>
    <PackageVersion Include="Serilog" Version="4.2.0" />
  </ItemGroup>
</Project>
```

## Parallel Worktree Upgrades & Rollback Strategy

Use isolated `git worktree` checkouts instead of `git stash` or mutating your primary working tree. Always pin the base commit SHA (`origin/main`) and target a cooldown-compliant explicit version (`<package>@<pinned-version>`), with deterministic `git worktree remove` cleanup:

```bash
#!/usr/bin/env bash
# worktree-upgrade.sh <package-name> <pinned-version>
set -euo pipefail

PKG="${1:?Usage: worktree-upgrade.sh <package> <pinned-version>}"
VER="${2:?Usage: worktree-upgrade.sh <package> <pinned-version>}"
BASE_SHA="$(git rev-parse origin/main)"
WT_DIR=".worktrees/upgrade-${PKG//\//-}"
BRANCH="chore/upgrade-${PKG//\//-}-${VER}"

cleanup() {
  git worktree remove --force "$WT_DIR" 2>/dev/null || true
}
trap cleanup EXIT

git worktree add -b "$BRANCH" "$WT_DIR" "$BASE_SHA"

(
  cd "$WT_DIR"
  bun install --frozen-lockfile
  bun add "${PKG}@${VER}"
  bunx tsc --noEmit
  bun test
  bun run build
  git add package.json bun.lock
  git commit -m "chore(deps): upgrade ${PKG} to ${VER}"
)

echo "Upgrade verified on branch ${BRANCH} (worktree cleaned up)."
```

### Parallel Independent Upgrades + Mandatory Combined Gate

When upgrading independent dependency groups in parallel worktrees (e.g., `upgrade/lint-tools` and `upgrade/ui-kit`):
1. Run unit/type/build checks inside each worktree independently.
2. Merge both branches into a temporary integration worktree.
3. Run a **mandatory combined integration test gate** (full `tsc`, unit, integration, E2E, and bundle-size diff) before merging to `main`.

## Full Upgrade Checklist

```markdown
Pre-Upgrade:
- [ ] Run read-only outdated + audit check and review versions
- [ ] Read changelogs for breaking changes
- [ ] Record pre-upgrade test/lint/typecheck baseline
- [ ] Create feature branch or isolated git worktree from origin/main
- [ ] Verify cooldown period is configured

Security Pre-Checks:
- [ ] Post-install scripts are disabled
- [ ] Lockfile validation is active (where supported)
- [ ] Install auditing tools configured (if applicable)
- [ ] CI uses frozen-lockfile install
- [ ] Run `socket scan create --report` for baseline (if Socket available)

During Upgrade:
- [ ] Upgrade one major dependency at a time with explicit pinned version
- [ ] Run ecosystem codemods before manual edits
- [ ] Run `git grep` behavioral audits for silent regressions
- [ ] Resolve peer dependencies cleanly (no `--legacy-peer-deps` or `--force`)
- [ ] Fix TypeScript errors without weakening types
- [ ] Run test suite after each upgrade
- [ ] Check bundle size impact (>5% delta investigated)

Post-Upgrade:
- [ ] Re-run audit (`bun audit` / `npm audit` / `pnpm audit` / `yarn npm audit`)
- [ ] Post-upgrade scan: `socket scan diff` to verify no new alerts (if Socket available)
- [ ] Consider `socket fix --minimum-release-age 7d` for any new CVEs
- [ ] Run combined integration test gate if parallel worktrees were used
- [ ] Full regression & performance testing
- [ ] Update documentation
- [ ] Deploy to staging, monitor, then deploy to production
```
