# Dependency Compatibility Matrix

Common version compatibility requirements for major frameworks and libraries.

## React Ecosystem

| React | react-dom | react-router | @testing-library/react | Next.js |
|-------|-----------|--------------|----------------------|---------|
| 18.x  | ^18.0.0   | ^6.0.0       | ^14.0.0              | 13.x-15.x |
| 19.x  | ^19.0.0   | ^7.0.0       | ^16.0.0              | 15.x-16.x |

### React 18 → 19 Migration

```bash
bun add react@19 react-dom@19
bun add -D @testing-library/react@16 @types/react@19 @types/react-dom@19
```

Key breaking changes:
- Ref as prop (no more `forwardRef` needed)
- `useDeferredValue` initial value support
- Improved hydration mismatch reporting
- `ref` cleanup functions return value is ignored

### React Router 6 → 7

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
| 13.x    | 18.x  | >=16.8  | >=4.5      |
| 14.x    | 18.x  | >=18.17 | >=4.5      |
| 15.x    | 18.x-19.x | >=20.9  | >=4.5      |
| 16.x    | 19.x  | >=20.9  | >=5.1      |

> **Node.js EOL note:** Node 16 (EOL 2023-09), Node 18 (EOL 2025-04), and Node 20 (EOL 2026-04) are end-of-life. The floors above reflect each Next.js major's *minimum* at release; for active projects use **Node 22 LTS or Node 24 LTS**.

### Next.js 15 → 16 Migration

```bash
bunx @next/codemod@latest upgrade
# or
bun add next@16 react@19 react-dom@19
```

Key changes:
- React 19 + Node.js >=20.9 + TypeScript >=5.1 required
- Stable React Compiler support (`reactCompiler: true` in `next.config.ts`)
- Run `bunx @next/codemod@latest upgrade` before manual fixes

### Next.js 14 → 15 Migration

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

### TypeScript Upgrade & Major Migrations

Minor 5.x upgrades are usually low-friction (`bun add -D typescript@5.x && bunx tsc --noEmit`).

For **major TypeScript migrations (`5.x → 6`, `6 → 7`, or `5.x → 7`)**, hand off to the sibling **`typescript-migration`** skill in this repo:
- **If `typescript-migration` is installed**, invoke it dynamically for full `tsconfig` migration playbooks, `ts5to6`, and TS 7 compatibility audits (Volar, `typescript-eslint`, `ts-morph`, transformers).
- **If not installed**, recommend installing it first:
  ```bash
  # Claude Code / ZCode
  /plugin install typescript-migration@claude-skills

  # Cross-harness (Cursor, Codex, opencode, Gemini CLI)
  npx skills add secondsky/claude-skills --skill typescript-migration
  ```
- **Golden rule**: Never skip TypeScript 6 — always migrate `5.x → 6 → 7`.

## Tailwind CSS

| Tailwind | PostCSS | Framework support |
|----------|---------|-------------------|
| 3.x      | >=8.4   | All frameworks |
| 4.x      | Built-in | All frameworks (new engine) |

### Tailwind 3 → 4 Migration

```bash
bun add -D tailwindcss@4 @tailwindcss/vite
```

Key changes:
- CSS-first configuration (`@theme` instead of `tailwind.config.js`)
- Required primary entrypoint: `@import "tailwindcss"`
- PostCSS plugin via `@tailwindcss/postcss` package (must install and configure)
- Lightning CSS can replace PostCSS in some setups per official Tailwind recommendations
- New `@source inline("class-name")` pattern for safelisting utilities

## Node.js Version Compatibility

| Node.js | npm version | Status |
|---------|------------|--------|
| 20 LTS | 10.x       | EOL (2026-04) — migrate to 22 or 24 |
| 22 LTS | 10.x       | Maintenance LTS |
| 24 LTS | 11.x       | Active LTS (recommended) |

See [Node.js Release Schedule](https://nodejs.org/en/about/releases) for LTS dates.

## Checking Compatibility

```bash
# Check peer dependency warnings
npm ls 2>&1 | grep -i "peer dep"

# Check for outdated with compatibility info
npm outdated

# Use npm-check-updates for safe upgrade analysis
bunx npm-check-updates --interactive

# Check for known vulnerabilities
npm audit
bun audit
```
