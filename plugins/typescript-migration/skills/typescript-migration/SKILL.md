---
name: typescript-migration
description: "TypeScript version migration guide (5.x to 6 to 7.x, tsgo native port). Use for TS 6 tsconfig breaking changes, TS 7/7.1 rollout, the 7.1 API and content mappers, or TS5xxx deprecation codes."
license: MIT
---

# TypeScript Migration

Authoritative migration guide for TypeScript 5.x → 6 → 7.x (native Go port). Sourced from Microsoft's official announcements; the 7.1 compiler behavior was verified against the real `typescript@7.1.2` on 2026-12-18. Content-mapper setup and behavior comes from Microsoft's announcement and handbook — no mapper package was installed or run (only the error codes `TS5023`, `TS18075` and `TS2307` were reproduced on 7.1.2, with no mapper installed).

## Status

- **Skill Status**: Production Ready
- **Last Updated**: 2026-12-18
- **TS 6.0 Released**: 2026-03-23 (Final; first npm release `6.0.2`) — last JavaScript-based release
- **TS 7.0 Released**: 2026-07-08 — native Go port ("Corsa"), stable
- **TS 7.1 Released**: 2026-12-17 — new modular API, content mappers, `es2026`
- **Authoritative Sources**:
  - TS 7.1 release: https://devblogs.microsoft.com/typescript/announcing-typescript-7-1/
  - TS 7.1 API docs (review PR): https://github.com/microsoft/TypeScript/pull/65981
  - Content mappers handbook: https://www.typescriptlang.org/docs/handbook/content-mappers/introduction.html
  - TS 7.0 release: https://devblogs.microsoft.com/typescript/announcing-typescript-7-0/
  - TS 6.0 beta: https://devblogs.microsoft.com/typescript/announcing-typescript-6-0-beta/
  - TS 6 → 7 diff tracker: https://github.com/microsoft/typescript-go/blob/main/CHANGES.md
  - ts5to6 tool: https://github.com/andrewbranch/ts5to6

## The Golden Rule

> NEVER skip TypeScript 6. The only supported paths are **5.x → 6 → 7.x**.
>
> Skipping TS 6 produces a wall of hard errors because TS 7 removes everything TS 6 deprecated. Use `"ignoreDeprecations": "6.0"` only as a temporary pause inside TS 6; it does NOT work in TS 7.
>
> **7.0 → 7.1 is different**: it is an in-place upgrade inside TS 7 — no TS 6 step (see `references/ts7-1-release.md` §2).

## Quick Triage (1 Minute)

1. **Detect current version** — run `scripts/detect-ts-version.sh` (reads `package.json`).
2. **Classify the path**:
   - `5.x` → start with `references/migration-playbooks.md` § "5.x → 6".
   - `6.x` → may go directly to TS 7.x (see `references/ts7-go-rewrite.md` and the 7.1 quick view below).
   - `5.x` wanting TS 7 → must go 5 → 6 → 7 (no shortcuts).
   - `7.0.x` → `7.1` is an in-place upgrade: `references/ts7-1-release.md` §2 + Playbook E in `references/migration-playbooks.md`.
   - Intra-version strict-flag rollout (no version change) → see `references/ts-migrating-tool-guide.md` for the optional `ts-migrating` tool.
3. **Audit before changing anything** — run `scripts/audit-ts7-breakers.sh` to detect tooling that breaks under TS 7 (typescript-eslint, ts-morph, ts-node, Vue/Svelte/Astro/MDX/Angular templates, ts-patch, ttypescript, typia, `baseUrl`, `node10`, `ES5` target). It prints which compiler `tsc` starts in the scanned project and labels each finding as a 7.0 blocker or a 7.1 change.

## Project-Type Decision Matrix

| Project type | Recommendation | Why |
|---|---|---|
| Greenfield, no API-dependent tooling | Adopt TS 7.1 directly | Full speedup, no blockers |
| Existing TS project, no special tooling | 5 → 6 → 7.x sequentially | TS 6 reports deprecated options as warnings first (two syntax forms are already errors there: `TS1540`, `TS2880`) |
| Uses typescript-eslint / ts-morph / other Compiler-API tools | 5 → 6 → 7.x via `@typescript/typescript6` side-by-side | The 7.1 API is new and different; no typescript-eslint or ts-morph release for it has been announced — keep the alias until each tool's own release notes confirm |
| Vue / Svelte / Astro / MDX / Ember / CSS Modules | **TS 7.0: stay on TS 6.** TS 7.1+: `tsc` can check these files through **content mappers** — opt-in and early-stage (every mapper package is pre-1.0; Vue's is alpha) | 7.1 makes Volar's model first-class, but the mapper packages are not stable yet |
| Angular with template type-checking | Unchanged by 7.1: TS 7 for CLI + TS 6 for editor | Microsoft's official split workaround; the 7.1 announcement does not mention Angular |
| ts-patch / ttypescript / typia / custom AST transformers | **Stay on TS 6** until migrated to Oxc/SWC | No transformer API is announced for 7.x |

## TS 6 — Top Breaking Changes (Quick View)

| Change | Old default | TS 6 default | Fix |
|---|---|---|---|
| `strict` | false | **true** | Set explicitly or fix errors |
| `module` | CommonJS | **esnext** (output) | Set `commonjs` if needed; set it explicitly for import attributes or `import source` (note below) |
| `target` | ES3 | **es2025** (floating) | Set explicitly |
| `moduleResolution` | node10 | **bundler** | Set `nodenext` for Node targets |
| `rootDir` | inferred | **`.` (tsconfig dir)** | Set `"rootDir": "./src"` |
| `types` | all `@types` | **`[]`** | Set `"types": ["node"]` |
| `esModuleInterop` | false | **true** | Remove `:false`; fix `import * as` → `import` |
| `noUncheckedSideEffectImports` | false | **true** | Fix typos or set false for bundler CSS |
| `libReplacement` | true | **false** | — |
| `allowSyntheticDefaultImports` | varies | **true** | — |

Deprecated in 6, **HARD ERRORS in 7**: `target: es5`; `downlevelIteration`; `moduleResolution: node | node10 | classic`; `module: amd | umd | system | none` (the 6.0 post writes `system` as "systemjs"); `baseUrl`; `esModuleInterop: false`; `allowSyntheticDefaultImports: false`; `alwaysStrict: false`; `outFile`; `module Foo {}` keyword; `assert { }` on imports; `/// <reference no-default-lib="true"/>`; `tsc <file>` + tsconfig present (use `--ignoreConfig`). Two of these are already errors in TS 6 itself: `module Foo {}` (`TS1540`) and `assert { }` (`TS2880`).

For full detail per change including PR citations, examples, and the official `ts5to6` codemod usage, load `references/ts6-breaking-changes.md`.

> **Set `module` explicitly.** With `module` left unset, TypeScript keeps ES `import` / `export` in the output, but two checks still fail until the option is set: import attributes (`TS2823`) and `import source` (`TS18113`). Verified on 7.1.2 through a tsconfig file and on the command line.

## TS 7 — What Changed (Quick View)

- Native Go port; the standard `typescript` npm package IS TS 7 (`npm install -D typescript`).
- All TS 6 deprecations become hard errors (see table above).
- **TS 7.0 shipped no programmatic Compiler API.** TS 7.1 ships a new, different one (quick view below). Tools built on the old API — ts-morph, ts-node, ts-jest, ts-loader, ts-patch, ttypescript, typia, typescript-eslint — need a release that was ported; until then use the side-by-side pattern below.
- `stableTypeOrdering` is `true` by default; setting it to `false` is silently ignored.
- `preserveConstEnums` still exists and works — const enums are inlined by default, as before. Exception: with `isolatedModules` or `verbatimModuleSyntax` on, the enum object is emitted anyway (verified on 7.1.2).
- NEW flags: `--checkers N` (default 4), `--builders N` (only with `--build`), `--singleThreaded`.
- NEW breaking change: template literal types preserve Unicode code points (not UTF-16 code units).
- NEW: JS file handling reworked (Closure-style `@enum`, `@class`, `?`, postfix `!` no longer special).
- Performance (official, real OSS codebases): 7.7x–11.9x faster builds (up to 16.7x with `--checkers 8`); 6–26% lower memory.

Full install options, compatibility matrix, performance tables, and known issues in `references/ts7-go-rewrite.md`.

## TS 7.1 — What Changed (Quick View)

- Stable 2026-12-17 (`typescript@7.1.2`). **In-place upgrade from 7.0** — no TS 6 step, no new deprecations.
- **One real breaking change:** stricter checks on distributive type parameters → new **TS2344** errors ("…only assignable to the non-distributed 'A'"). Fix: drop the constraint, stop distributing with `[A] extends [B]`, or call a constraint-free alias.
- **Default `target` moved from `es2025` to `es2026`.** Pin `target` explicitly if the project must stay on `es2025`.
- **New modular API:** `typescript/sync`, `/async`, `/fs`, `/ast`, `/ast/is`, `/ast/factory`, `/wasm`. It is NOT the old Compiler API — `import "typescript"` alone now exports only version info.
- **Content mappers** let plain `tsc` check `.vue` / `.astro` / `.svelte` / `.mdx` and similar files: top-level `contentMappers` in tsconfig + `tsc --runExternalCode` (without the flag mappers are ignored). `include` must cover the mapped files (`src/**/*.ts` will not pick up `.vue`), and relative imports of mapped files need the extension (`./Card.vue`). Every mapper package is pre-1.0; `@vue/content-mapper` is alpha only.
- **What to expect from a mapper** (Microsoft's handbook; not tested here): mapped files are not emitted as JS (declarations are, under new names such as `App.d.svelte.ts`); a mapper that declares `outputExtensions` makes `--rewriteRelativeImportExtensions` mandatory; a failing mapper leaves its files treated as empty, and TypeScript drops a mapper after five failures; debug with `TS_CONTENT_MAPPER_DEBUG`. Detail: `references/ts7-1-release.md` §8.5.
- **New option** `--disableDynamicImportExtensionRewriting` (default `false`).
- **`--target es2026`** is stable, plus new library methods. (`es2026` is not a `module` value — `module: "es2026"` is `TS6046`.)
- **Import attributes in ambient modules:** `declare module "*" with { type: "css" } { … }`. Needs `module` set explicitly to an ESM value — unset is not enough (`TS2823`).
- **`import source` / `import.source()`:** need `module` set to `esnext` | `nodenext` | `preserve` (else `TS18113`, also when `module` is unset) **and** `esnext` in `lib` (else `TS2318`).
- **7.0 → 7.1 housekeeping:** a 7.0 `.tsbuildinfo` is accepted as is; keep the alias name `@typescript/native` exactly (with npm, most other names hand `tsc` to TS 6 — see the side-by-side section); confirm with `npx tsc --version`.
- Performance (official, 4 checker threads, `--noEmit`): 1.2x–2.2x faster and 27–49% less memory than 7.0.
- **Not announced for 7.1:** typescript-eslint, ts-morph, Angular template checking, AST transformers, ts-node / ts-jest / ts-loader. Check each tool's own release notes; do not assume.

Full detail, verified error codes, the API example, and the mapper package table in `references/ts7-1-release.md`.

## The Official Side-by-Side Pattern (TS 7 + TS 6 API)

Microsoft's recommended path for projects whose tooling depends on the old TS Compiler API. Declare an alias in `package.json`:

```json
{
  "devDependencies": {
    "@typescript/native": "npm:typescript@^7.1.2",
    "typescript": "npm:@typescript/typescript6@^6.0.2"
  }
}
```

- `npx tsc` runs TS 7 (via the `@typescript/native` alias).
- Tools importing `typescript` (typescript-eslint, ts-morph) transparently get TS 6's API via `@typescript/typescript6`.
- A `tsc6` executable is also available if a TS 6 invocation is needed directly.
- **Keep the alias name `@typescript/native` exactly.** `@typescript/typescript6` pulls in a helper package, `@typescript/old`, that ships its own `tsc`. With npm 11.19 the `tsc` command went to whichever package name sorts first alphabetically (tested with eight names): `@typescript/native` sorts ahead of `@typescript/old` and keeps TS 7; names that sort after it — such as `@typescript/ts7` or `ts7` — lose, and `npx tsc` silently runs 6.0.x. Installing both packages without aliases has the same result. bun and pnpm are not affected. Check with `npx tsc --version`.
- Under this pattern `import "typescript/sync"` does not resolve. Code written for the 7.1 API has to import `@typescript/native/sync`, or the project has to drop the alias.
- Remove this workaround only when **every** API-dependent tool in the project has a release that states it supports the 7.1 API. 7.1 shipping is not, by itself, that signal.

## The 4-Step Standard Workflow

1. **Detect** — `scripts/detect-ts-version.sh` reports the installed version and which compiler the `tsc` command really runs.
2. **Audit** — `scripts/audit-ts7-breakers.sh` detects breakers BEFORE any upgrade. `scripts/ts6-deprecation-scan.sh` extracts TS5xxx codes from `tsc` output.
3. **Migrate** — follow `references/migration-playbooks.md` for the appropriate path (A: 5 → 6, B: 6 → 7.x, C: 5 → 7.x via 6, E: 7.0 → 7.1). Run `ts5to6 --fixBaseUrl` and `ts5to6 --fixRootDir` if the user explicitly approves (these are official Microsoft-endorsed codemods). All other changes are manual.
4. **Verify** — `scripts/compare-tsc7-tsc6.sh` diffs diagnostic codes between TS 7 `tsc` and TS 6 `tsc6`. Match on TSxxxx codes, NOT message text (wording differs between compilers). Before the first 6 → 7 run, confirm `npx tsc --version` prints 7.x (deleting TS 6-era `.tsbuildinfo` files first is tidy but optional — TS 7 ignores and rewrites them).

## Critical Rules

### Always

- ✅ Migrate through TS 6 — never skip it (7.0 → 7.1 is the one exception: in place).
- ✅ Match on diagnostic codes (TSxxxx), not message wording.
- ✅ Run `npx tsc --version` after any TS 7 install — the `tsc` command can belong to a different TypeScript than `package.json` suggests.
- ✅ Pin `target` explicitly before 7.0 → 7.1 if the new default (`es2026`) is not wanted.
- ✅ Cite Microsoft's official blog posts as authoritative; treat third-party tutorials as secondary.
- ✅ Run `audit-ts7-breakers.sh` BEFORE any upgrade.

### Never

- ❌ Never install `@typescript/native-preview` for stable use — it's the legacy nightly package; stable is the standard `typescript` package.
- ❌ Never assert the unverified or false third-party claims listed in `references/unverified-claims.md` (e.g. "moduleResolution default is node16", "`--ts6-migration` flag exists", "ES5 target is removed in 6", "TS 7.1 brings back the old Compiler API", "`preserveConstEnums` was removed in TS 7").
- ❌ Never recommend `ts-migrating` (the tool) for TS version migration — it only helps tighten compilerOptions within a version.
- ❌ Never assume VS Code needs a setting key to enable TS 7 — install the official extension; it auto-enables.
- ❌ Never auto-edit user source via custom scripts — only detection/audit scripts and officially-blessed codemods (`ts5to6`).
- ❌ Never say a tool works on the 7.1 API because "7.1 shipped" — only the tool's own release notes say that (typescript-eslint, ts-morph, Angular, and transformer tools have announced nothing).
- ❌ Never present a content mapper as production-ready — every mapper package was pre-1.0 on 2026-12-18 — and never register a mapper package the user does not trust (`--runExternalCode` runs it during compilation).
- ❌ Never add `--runExternalCode` to a CI job that builds code from pull requests you do not control. The pull request controls its own `tsconfig.json` and `package.json`, so it can register any mapper package — and the flag runs it. Instead: check pull requests without the flag (for example with `vue-tsc`), and run the mapper check only after the change is reviewed.
- ❌ Never pass string option values to the 7.1 API (`target: "es2022"`) — use the numeric enums from `typescript/ast` / `typescript/proto`.

## The `ts-migrating` Tool — Conditional Offer

Offer this tool ONLY when the user wants to enable a stricter `compilerOption` (e.g. `noUncheckedIndexedAccess`, `strict`, `erasableSyntaxOnly`) on an existing large codebase — NOT for version migration.

Gate conditions (all must hold):

- Existing, non-greenfield TypeScript project.
- The goal is enabling a `compilerOption` incrementally.
- This is not a tsgo / TS-7 migration.

Warnings:

- The `annotate` subcommand rewrites source — run on a clean git tree and review the diff.
- The IDE plugin has ZERO effect on `tsc`; wire `ts-migrating check` into CI for it to matter.
- `// @ts-migrating` markers are tech debt needing a cleanup sweep.
- This is NOT Airbnb's `ts-migrate` (different tool — JS → TS conversion).

Full install, commands, and gate logic in `references/ts-migrating-tool-guide.md`.

## Common Error Codes

| Code | Meaning | Action |
|---|---|---|
| TS5011 | rootDir mismatch | Set `"rootDir": "./src"` |
| TS5101 | Option deprecated, stops in TS {ver} | Add `"ignoreDeprecations": "6.0"` (TS 6 only) or fix |
| TS5102 | Option removed | Remove from tsconfig |
| TS5107 | Option=value deprecated | Same as TS5101 |
| TS5108 | Option=value removed | Remove |
| TS5111 | Migration info (baseUrl, node10) | See `references/ts6-breaking-changes.md` |
| TS5112 | tsc file-args + tsconfig present | Use `--ignoreConfig` |
| TS1540 | `module Foo { }` used for a namespace (already an error in TS 6) | Use the `namespace` keyword |
| TS2880 | `assert { … }` on an import (already an error in TS 6) | Use `with { … }` (import attributes) |
| TS2344 | Distributive type-parameter constraint (new check in 7.1) | Drop the constraint, stop distributing (`[A] extends [B]`), or use a constraint-free alias — `references/ts7-1-release.md` §2.1 |
| TS2318 | Global type missing (`AbstractModuleSource`, `Disposable`) | Add `esnext` (or `esnext.modulesource` / `esnext.disposable`) to `lib` |
| TS2307 | Cannot find module — also a missing import attribute or an ignored / missing content mapper | Add the attribute; run `tsc --runExternalCode`; install the mapper |
| TS2823 / TS2856 | Import attributes in a non-ESM context (also when `module` is unset) | Set `module` to `esnext`, `preserve`, or `node18` / `node20` / `nodenext` (with an ESM file); make the file ESM |
| TS18113 / TS18112 / TS18115 | Source phase import misuse | `module` set to `esnext` \| `nodenext` \| `preserve` (unset also fails), default imports only, ESM file |
| TS6046 | Invalid option value — e.g. `module: "es2026"` (a `target` value, not a `module` value) | Use `module: "esnext"` or `preserve` |
| TS18075 | Content mapper package not resolvable | Install the package or remove the entry |
| TS5023 | Unknown compiler option — also `contentMappers` placed under `compilerOptions` | Move `contentMappers` to the top level of tsconfig |

## When to Load References

Load these reference files when the user needs detail beyond the quick-reference above:

| Load This File | When |
|---|---|
| `references/ts7-1-release.md` | Anything about TS 7.1: the 7.0 → 7.1 breaking change, the new API, content mappers, `es2026`, new flags and error codes |
| `references/ts6-breaking-changes.md` | Migrating to TS 6; need full PR-cited detail on each default change, deprecation, or syntax change |
| `references/ts7-go-rewrite.md` | Adopting TS 7.0; need install detail, compat matrix, performance tables, known gaps |
| `references/ecosystem-compatibility.md` | Checking whether a specific tool (typescript-eslint, ts-morph, ts-node, vite, webpack, vitest, etc.) works under TS 7.0 or 7.1 |
| `references/migration-playbooks.md` | Need ordered checklists for 5→6, 6→7.x, 5→7.x-via-6, or 7.0→7.1 |
| `references/ts-migrating-tool-guide.md` | User wants to enable a stricter compilerOption incrementally on an existing large codebase |
| `references/unverified-claims.md` | Encountering a claim that contradicts official sources; verify before asserting |

## Dependencies

- **Required for migration**: `typescript` (target version), `tsconfig.json` in the project root.
- **Optional helpers**:
  - `@andrewbranch/ts5to6` — official codemod for `baseUrl` / `rootDir`.
  - `@typescript/typescript6` — side-by-side API compat for TS 7 (provides `tsc6` and the old Compiler API).
  - `ts-migrating` — incremental strict-flag rollout (see guide).
  - Content mapper packages (TS 7.1) — all pre-1.0; see the table in `references/ts7-1-release.md` §8.3.

## Package Versions (Verified 2026-12-18)

```json
{
  "devDependencies": {
    "typescript": "^7.1.2",
    "@typescript/typescript6": "^6.0.2"
  },
  "optionalHelpers": {
    "@andrewbranch/ts5to6": "latest",
    "ts-migrating": "latest"
  },
  "experimental": {
    "@typescript/typescript-wasip1-wasm": "^7.1.2"
  }
}
```

All facts in this skill are cited to Microsoft's official TypeScript blog (devblogs.microsoft.com/typescript); the 7.1 facts were additionally verified against `typescript@7.1.2`. Third-party tutorial claims that conflict with official sources are catalogued in `references/unverified-claims.md` and treated as suspect.
