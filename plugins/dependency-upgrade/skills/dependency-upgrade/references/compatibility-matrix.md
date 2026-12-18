# Dependency Compatibility Matrix

2026 LTS and current release compatibility requirements for major frameworks, runtimes, and package managers.

## React Ecosystem

| React | react-dom | react-router | @testing-library/react | Next.js |
|-------|-----------|--------------|----------------------|---------|
| 18.x  | ^18.0.0   | ^6.0.0       | ^14.0.0              | 13.x-15.x |
| 19.2  | ^19.2.0   | ^7.0.0       | ^16.0.0              | 15.x-16.x |

### React 18 -> 19.2 Migration

```bash
bun add react@19.2 react-dom@19.2
bun add -D @testing-library/react@16 @types/react@19 @types/react-dom@19
```

Key breaking changes:
- `ref` as prop (no more `forwardRef` needed)
- `useDeferredValue` initial value support
- Improved hydration mismatch reporting
- `ref` cleanup functions return value is ignored
- React 19.2 adds `<Activity />` and `useEffectEvent`

### React Router 6 -> 7

```bash
bun add react-router@7 react-router-dom@7
```

React Router v7 is the successor to Remix and React Router v6. Key changes:
- Framework mode (Remix-like) vs library mode
- New `createRootRoute`, `createRouter` API
- Data loading via `loader` and `action`

## Next.js

| Next.js | React | Node.js | TypeScript |
|---------|-------|---------|------------|
| 14.x    | 18.x  | >=18.17 | >=4.5      |
| 15.x    | 18.x-19.x | >=20.9 | >=4.5   |
| 16.x    | 19.2  | >=20.9 (22/24 LTS recommended) | >=5.1 |

> **Node.js EOL note:** Node 18 (EOL 2025-04) and Node 20 (EOL 2026-04) are end-of-life. The floors above reflect each Next.js major's *minimum* at release; for active projects use **Node 22 LTS or Node 24 LTS**.

### Next.js 15 -> 16 Migration

```bash
bunx @next/codemod@latest upgrade
# or
bun add next@16 react@19.2 react-dom@19.2
```

Key changes:
- React 19.2 + Node.js >=20.9 + TypeScript >=5.1 required
- Stable React Compiler support (`reactCompiler: true` in `next.config.ts`)
- Turbopack as default production/dev bundler
- Run `bunx @next/codemod@latest upgrade` before manual fixes
- **Cloudflare / OpenNext note:** Next.js 16's `proxy.ts` rename silently disables middleware on Cloudflare Workers via OpenNext — keep `middleware.ts` if deploying to Cloudflare via OpenNext.

### Next.js 14 -> 15 Migration

```bash
bun add next@15
```

Key breaking changes:
- Turbopack as default dev bundler
- Improved caching defaults (fetch requests no longer cached by default)
- `next/image` changes
- Node.js >=20.9 required

## TypeScript

| TypeScript | Node.js target | Key feature |
|-----------|---------------|-------------|
| 5.5       | ES2022+       | Inferred type predicates |
| 5.6       | ES2022+       | Iterator helpers |
| 5.7       | ES2024+       | `--target es2024`, path renaming |
| 5.8       | ES2024+       | Granular checks for return expressions, `--erasableSyntaxOnly` |
| 5.9       | ES2024+       | Stricter `ArrayBuffer`/`TypedArray` DOM lib types, deferred module evaluation |
| 6.0       | ES2025+       | Last JS-based release; surfaces deprecations before TS 7 |
| 7.0       | ES2025+       | Native Go port (`tsgo`); removes TS 6 deprecations |
| 7.1       | ES2026+       | New modular API and content mappers; default target is now `es2026`; in-place upgrade from 7.0 |

### TypeScript Upgrade & Major Migrations

Minor 5.x upgrades are usually low-friction (`bun add -D typescript@5.x && bunx tsc --noEmit`).

For **major TypeScript migrations (`5.x -> 6`, `6 -> 7`, or `5.x -> 7`)**, hand off to the sibling **`typescript-migration`** skill in this repo:
- **If `typescript-migration` is installed**, invoke it dynamically for full `tsconfig` migration playbooks, `ts5to6`, and TS 7 compatibility audits (Volar, `typescript-eslint`, `ts-morph`, transformers).
- **If not installed**, recommend installing it first:
  ```bash
  # Claude Code / ZCode
  /plugin install typescript-migration@claude-skills

  # Cross-harness (Cursor, Codex, opencode, Gemini CLI)
  npx skills add secondsky/claude-skills --skill typescript-migration
  ```
- **Golden rule**: Never skip TypeScript 6 — always migrate `5.x -> 6 -> 7`.

## Tailwind CSS

| Tailwind | PostCSS | Framework support |
|----------|---------|-------------------|
| 3.x      | >=8.4   | All frameworks |
| 4.x      | Built-in | All frameworks (new engine) |

### Tailwind 3 -> 4 Migration

```bash
bun add -D tailwindcss@4 @tailwindcss/vite
```

Key changes:
- CSS-first configuration (`@theme` instead of `tailwind.config.js`)
- Required primary entrypoint: `@import "tailwindcss"`
- PostCSS plugin via `@tailwindcss/postcss` package (must install and configure)
- Lightning CSS can replace PostCSS in some setups per official Tailwind recommendations
- New `@source inline("class-name")` pattern for safelisting utilities

## Node.js & JavaScript Package Managers

| Runtime / Tool | Supported / Recommended Versions | Status / Cooldown Floor |
|----------------|----------------------------------|-------------------------|
| **Node.js 20** | 20.x | EOL (2026-04) — migrate to 22 or 24 |
| **Node.js 22** | 22.x | Maintenance LTS |
| **Node.js 24** | 24.x | Active LTS (recommended) |
| **npm**        | 11.10+ / 12.x | `min-release-age` cooldown support in 11.10+ |
| **pnpm**       | 10.21+ / 11.x | `minimumReleaseAge` + `catalog:` in 10.21+ |
| **Bun**        | 1.3+ | Native `bun.lock`, `--minimum-release-age` |
| **Yarn**       | 4.12+ | Berry `npmMinimalAgeGate` cooldown support |

See [Node.js Release Schedule](https://nodejs.org/en/about/releases) for LTS dates.

## Python Ecosystem

| Python | Status | Recommended Tooling | Cooldown Floor |
|--------|--------|---------------------|----------------|
| 3.11   | Security fixes | `uv` / `pip` 26.1+ | `uv` `exclude-newer` / `pip` `>= 26.1` |
| 3.12   | Security fixes | `uv` / `pip` 26.1+ | `uv` `exclude-newer` / `pip` `>= 26.1` |
| 3.13   | Bugfix / Active | `uv` / `pip` 26.1+ | `uv` `exclude-newer` / `pip` `>= 26.1` |
| 3.14   | Active | `uv` / `pip` 26.1+ | `uv` `exclude-newer` / `pip` `>= 26.1` |
| 3.15   | Current / Pre-release | `uv` / `pip` 26.1+ | `uv` `exclude-newer` / `pip` `>= 26.1` |

Use `uv.lock` with `exclude-newer` (or `pip >= 26.1` cooldown flags) to enforce release-age quarantine in Python projects.

## .NET Ecosystem

| .NET | Support Tier | EOL / Support Window | Key Supply Chain Features |
|------|--------------|----------------------|---------------------------|
| **.NET 8** | LTS | EOL Nov 2026 — plan .NET 10 migration | NuGetAudit (vuln checks), CPM |
| **.NET 9** | STS | EOL Nov 2026 | NuGetAudit transitive auditing |
| **.NET 10** | LTS | Supported through Nov 2028 (recommended) | NuGetAudit + `Directory.Packages.props` CPM |

## Checking Compatibility

```bash
# Check peer dependency warnings
npm ls 2>&1 | grep -i "peer dep"

# Check for outdated with compatibility info
npm outdated
pnpm outdated

# Use npm-check-updates for safe upgrade analysis
bunx npm-check-updates --interactive

# Check for known vulnerabilities
npm audit
bun audit
uvx pip-audit
dotnet list package --vulnerable --include-transitive
```
