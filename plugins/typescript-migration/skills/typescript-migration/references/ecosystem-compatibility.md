# TS 7 Ecosystem Compatibility Matrix

Per-tool status under TypeScript 7.0 (released 2026-07-08) and TypeScript 7.1 (released 2026-12-17). The root cause for most 7.0 breakage: **TS 7.0 does not ship a programmatic Compiler API** (`ts.createProgram`, `ts.createSourceFile`, etc. are gone).

**What 7.1 changes — and what it does not.** TS 7.1 ships a new, different API (`typescript/sync` and friends — see `ts7-1-release.md` §7). It does **not** make old-API tools work again; each tool needs a ported release. The 7.1 announcement names none of the tools below. For them, the official `@typescript/typescript6` side-by-side pattern is still the answer.

The "7.1 status" column uses three labels:

- **In the announcement** — the 7.1 post or the TypeScript handbook says it.
- **Early release** — an npm package exists, but it is pre-1.0.
- **Not announced** — check the tool's own release notes; do not assume either way.

| Tool | Status on 7.0 | Why | 7.1 status (2026-12-18) | Fix |
|---|---|---|---|---|
| **typescript-eslint** | Works via alias | Imports `typescript` for the old API | **Not announced** | `@typescript/typescript6` alias pattern; drop it only when typescript-eslint's release notes say 7.1 API |
| **ts-morph** | Broken on TS 7 | Wraps the old Compiler API | **Not announced** | Stay on the TS 6 alias; or run side-by-side |
| **ts-node** (type-check mode) | Broken on TS 7 | Delegates compilation to `tsc` | **Not announced** | Replace with **`tsx`** (esbuild-powered, type-strips without type-checking); run `tsc --noEmit` in CI separately. Alt: Node 22.6+ `--experimental-strip-types` |
| **tsx** | Works | Own esbuild-based parser | Unchanged | Preferred replacement for ts-node |
| **ts-jest** | Broken on TS 7 | Uses the old Compiler API for type-checking transform | **Not announced** | Switch to **esbuild-loader** / **swc**; run `tsc --noEmit` separately in CI; or use the alias |
| **ts-loader** (full type-check mode) | Broken on TS 7 | Calls the old Compiler API for type-checking | **Not announced** | Use `transpileOnly: true` + separate `tsc --noEmit` step; or switch to `esbuild-loader` |
| **ts-loader** (`transpileOnly`) | Works | Does not invoke the old Compiler API | Unchanged | Set `transpileOnly: true` |
| **esbuild / esbuild-loader** | Works | Has its own TS parser | Unchanged | Pair with `tsc --noEmit` for type-checking |
| **swc / @swc/core** | Works | Has its own TS parser | Unchanged | Use for transpilation |
| **Oxc** | Works | Native Rust TS parser | Unchanged | Recommended replacement for custom AST transformers |
| **vite** | Works (Vite 6+) | esbuild-based | Unchanged | Set `"moduleResolution": "bundler"` in tsconfig |
| **webpack (ts-loader)** | See ts-loader rows | — | — | — |
| **babel @babel/preset-typescript** | Works | Type-strips, no type-checking | Unchanged | Pair with `tsc --noEmit` |
| **vitest** | Works | Does not type-check by default | Unchanged | Run `tsc --noEmit` separately in CI |
| **jest (babel mode)** | Works | Babel-based | Unchanged | — |
| **Angular (template type-checking)** | Partial | Template type-checker needs the old Compiler API | **Not announced** | Microsoft's official split: TS 7 at CLI for fast error detection, TS 6 in editor |
| **Vue / Volar** | Not supported | Volar embeds TS via the old Compiler API | **Early release** — `@vue/content-mapper` (alpha only) | 7.0: stay on TS 6. 7.1: keep `vue-tsc` on the alias, or pilot the content mapper (`ts7-1-release.md` §8) |
| **Svelte** | Not supported | Same as Vue | **Early release** — `@sveltejs/ts-content-mapper` 0.2.1 | Same |
| **Astro** | Not supported | Same as Vue | **Early release** — `@astrojs/ts-content-mapper` 0.2.1 | Same |
| **MDX** | Not supported | Same as Vue | **Early release** — `@mdx-js/content-mapper` 0.1.0 | Same |
| **Ember / CSS Modules** | Not covered by the 7.0 post | Embedded languages | **Early release** — `ember-content-mapper` 0.7.0, `css-modules-content-mapper` 0.6.0 | Same |
| **ts-patch / ttypescript** | Broken | Custom AST transformer plugins; no transformer API | **Not announced** (no transformer API is announced) | Migrate transformations to **Oxc** or **SWC**; keep the TS 6 alias |
| **typia** | Broken | Uses the old Compiler API for type generation | **Not announced** | Wait for typia's release notes; keep TS 6 for the generation step |
| **language-service plugins** | Varies | Many rely on the old tsserver API | **Not announced** | Test individually; check the tool's release notes |
| **monaco-editor / in-browser TS** | Likely broken | Old Compiler API in the browser | **In the announcement**: experimental `@typescript/typescript-wasip1-wasm` lets TS 7.1 run in browsers and VS Code for the Web | Keep a JS `typescript@6` client-side until the wasm package leaves experimental |
| **playground-elements** | Likely broken | Browser-based TS | Same as monaco | Same as monaco |
| **Deno / Bun** | Native integrations expected | — | Not mentioned | Follow the respective project docs |

## Content Mapper Packages (TS 7.1)

Versions from npm on 2026-12-18. **None had a 1.0 release when TypeScript 7.1 shipped.**

| For | Package | Version | Status |
|---|---|---|---|
| Vue | `@vue/content-mapper` | `4.0.0-alpha.x` | **alpha only** — even the `latest` tag is a pre-release |
| Svelte | `@sveltejs/ts-content-mapper` | 0.2.1 | pre-1.0 |
| Astro | `@astrojs/ts-content-mapper` | 0.2.1 | pre-1.0 |
| MDX | `@mdx-js/content-mapper` | 0.1.0 | pre-1.0 |
| Ember | `ember-content-mapper` | 0.7.0 | pre-1.0 |
| CSS Modules | `css-modules-content-mapper` | 0.6.0 | pre-1.0 |

Using one: top-level `contentMappers` in tsconfig, `tsc --runExternalCode` (mappers are ignored without it), and only packages the project trusts — they execute during compilation. Full setup and error codes: `ts7-1-release.md` §8.

## Detection Markers

To detect these tools in a user's project before recommending TS 7, grep:

```bash
grep -E "ts-patch|ttypescript|typia|ts-node|ts-jest|ts-loader|ts-morph|typescript-eslint" \
  package.json package-lock.json tsconfig*.json
```

And check for Volar / embedded-language tooling and content mappers:

```bash
grep -E "volar|@vue/language|vue-tsc|svelte-check|astro|@mdx|content-mapper|contentMappers" \
  package.json tsconfig*.json
```

`scripts/audit-ts7-breakers.sh` runs these checks and labels each finding as a 7.0 blocker or a 7.1 change.

## The `@typescript/typescript6` Side-by-Side Pattern (Microsoft Official)

For any tool in the "Broken / Works via alias / Not announced" categories above, apply this `package.json` pattern:

```json
{
  "devDependencies": {
    "@typescript/native": "npm:typescript@^7.1.2",
    "typescript": "npm:@typescript/typescript6@^6.0.2"
  }
}
```

- `npx tsc` runs TS 7.
- `import * as ts from "typescript"` (used by typescript-eslint, ts-morph) gets TS 6's API.
- `tsc6` executable also available.
- Verified on npm, bun, and pnpm (7.1.2 / 6.0.3).
- **Keep the alias name `@typescript/native`.** With npm, the `tsc` command goes to whichever package name sorts first alphabetically (npm 11.19, eight names tested). `@typescript/native` sorts ahead of `@typescript/old` — the helper package behind `@typescript/typescript6` that ships its own `tsc` — and keeps TS 7. Names that sort after it, such as `@typescript/ts7` or `ts7`, hand `tsc` to TS 6, and so does installing both packages without aliases. Confirm with `npx tsc --version`.
- Under this pattern `import "typescript/sync"` does not resolve; 7.1-API code must import `@typescript/native/sync`.
- Remove this workaround only when each API-dependent tool's own release notes state support for the 7.1 API.

## Sources

- TS 7.1 release blog (API, content mappers): https://devblogs.microsoft.com/typescript/announcing-typescript-7-1/
- Content mappers handbook: https://www.typescriptlang.org/docs/handbook/content-mappers/introduction.html
- TS 7.0 release blog (Compiler API / Volar / Angular section): https://devblogs.microsoft.com/typescript/announcing-typescript-7-0/
- TS 6→7 CHANGES.md: https://github.com/microsoft/typescript-go/blob/main/CHANGES.md
- typescript-eslint docs: https://typescript-eslint.io
