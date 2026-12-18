# typescript-migration

**Status**: Production Ready
**Last Updated**: 2026-12-18

Authoritative guide to migrating TypeScript projects across compiler versions (5.x → 6 → 7.x, including the native Go port "tsgo"/"Corsa" and the TypeScript 7.1 release). Based on official Microsoft announcements (TS 6.0 beta blog 2026-02-11; TS 7.0 release blog 2026-07-08; TS 7.1 release blog 2026-12-17); the 7.1 compiler behavior was verified against the real `typescript@7.1.2`. Content-mapper setup and behavior comes from Microsoft's announcement and handbook — no mapper package was installed or run (only the `TS5023`, `TS18075` and `TS2307` error codes were reproduced on 7.1.2 without a mapper).

## What This Skill Does

Provides a comprehensive, source-cited workflow for moving TypeScript projects between compiler versions. Covers:

- **TS 6 deprecations & new defaults catalog** — every breaking tsconfig default change and deprecated option that becomes a hard error in TS 7
- **TS 7 native port adoption** — installing the Go-based compiler, interpreting performance gains, and handling the missing Compiler API
- **TS 7.1** — the in-place 7.0 → 7.1 upgrade (a stricter type check, the `es2026` default), the new modular API, content mappers for `.vue` / `.astro` / `.svelte` / `.mdx`, new options and error codes
- **The official `@typescript/typescript6` side-by-side pattern** — Microsoft's recommended workaround for tooling that depends on the old TS Compiler API under TS 7, and when it may be removed
- **Ecosystem compatibility matrix** — typescript-eslint, ts-morph, ts-node, Vue/Svelte/Astro/MDX/Angular-template gaps, ts-patch, ttypescript, typia, with separate 7.0 and 7.1 status
- **Ordered migration playbooks** — 5.x → 6 → 7.x is the only supported path into TS 7 (no shortcuts); 7.0 → 7.1 is an in-place upgrade
- **The `ts-migrating` tool** — offered conditionally for incremental strict-flag rollouts within a single version (not for version migration)
- **Detection/audit scripts** — version detection (including which compiler `tsc` really runs), TS 7 breaker audit, TS 6 deprecation scan, and tsc7-vs-tsc6 diagnostic diffing

## Auto-Trigger Keywords

**Primary**: typescript-migration, typescript-6, typescript-7, typescript-7.1, tsgo, corsa, tsconfig-migration

**Secondary**: stableTypeOrdering, ignoreDeprecations, ts5to6, typescript6-compat, native-preview, @typescript/native, content-mappers, contentMappers, runExternalCode, typescript/sync, import-source, es2026, disableDynamicImportExtensionRewriting, esmoduleinterop, bundler-resolution, rootDir, noUncheckedSideEffectImports, libReplacement

**Error-based**: `TS5011`, `TS5101`, `TS5102`, `TS5107`, `TS5108`, `TS5111`, `TS5112`, `TS2344`, `TS2318`, `TS2823`, `TS18113`, `TS18075`, `Cannot find name 'process'`, `Cannot find name 'describe'`, `tsconfig.json is present but will not be loaded`, `only assignable to the non-distributed`

## When to Use

- Upgrading a TypeScript project across a compiler version boundary (5.x → 6, 6 → 7.x, or 7.0 → 7.1)
- Adopting the native Go port (tsgo/Corsa) for build speedup
- Seeing TS5xxx deprecation or migration-info codes, or new 7.1 errors, in `tsc` output
- Planning the 5 → 6 → 7.x path for an existing codebase
- Deciding whether the project can adopt TS 7 at all (framework/tooling constraints)
- Writing or porting tooling to the TypeScript 7.1 API, or setting up content mappers

## When Not to Use

- Application feature development unrelated to the TypeScript compiler
- Runtime, bundler, or infrastructure issues unrelated to TS compilation
- Design or product decisions

## Authoritative Sources

- **TS 7.1 release**: https://devblogs.microsoft.com/typescript/announcing-typescript-7-1/ (2026-12-17)
- **TS 7.1 API docs (review PR)**: https://github.com/microsoft/TypeScript/pull/65981
- **Content mappers handbook**: https://www.typescriptlang.org/docs/handbook/content-mappers/introduction.html
- **TS 7.0 release**: https://devblogs.microsoft.com/typescript/announcing-typescript-7-0/ (2026-07-08)
- **TS 6.0 beta**: https://devblogs.microsoft.com/typescript/announcing-typescript-6-0-beta/ (2026-02-11)
- **TS 6 → 7 official diff tracker**: https://github.com/microsoft/typescript-go/blob/main/CHANGES.md
- **ts5to6 tool**: https://github.com/andrewbranch/ts5to6
- **VS Code TS 7 extension**: https://marketplace.visualstudio.com/items?itemName=TypeScriptTeam.native-preview

## Known Issues Prevented

| Issue | Prevention | Source |
|-------|-----------|--------|
| Wall of errors skipping TS 6 | Mandate 5→6→7 path; never skip TS 6 | Microsoft TS 6.0 beta blog |
| typescript-eslint / ts-morph break on TS 7 | Official `@typescript/typescript6` alias pattern; keep it until each tool's release notes confirm the 7.1 API | Microsoft TS 7.0 / 7.1 release blogs |
| `tsc` silently runs TypeScript 6 after a TS 7 install | Keep the alias name `@typescript/native` (with npm, most other names give `tsc` to TS 6); verify with `npx tsc --version` | Verified against `typescript@7.1.2` (npm 11.19.1) |
| Vue/Svelte/Astro/MDX/Angular-template can't use TS 7.0 | Project-type decision matrix; stay on TS 6 (7.1: opt-in content mappers, pre-1.0 packages) | Microsoft TS 7.0 / 7.1 release blogs |
| New `TS2344` errors after the 7.1 upgrade | Distributive type-parameter fix patterns | Microsoft TS 7.1 release blog |
| Output silently moves from ES2025 to ES2026 on 7.1 | Pin `target` before upgrading | Verified against `typescript@7.1.2` |
| `TS2823` / `TS18113` with a seemingly default config | Set `module` explicitly — leaving it unset fails import attributes and `import source` | Verified against `typescript@7.1.2` |
| CI "diff TS 7 vs TS 6 errors" step always passes | `tsc` prints diagnostics to stdout — redirect with `> file 2>&1`, never `2> file` (which saves nothing) | Verified against `typescript@7.1.2` and `6.0.3` |
| Content-mapper pilot: odd declaration names, a flag now required, or a silent failure | `references/ts7-1-release.md` §8.5 — mapped files are not emitted as JS; `outputExtensions` mappers need `rewriteRelativeImportExtensions`; a failing mapper leaves files treated as empty; `TS_CONTENT_MAPPER_DEBUG` for logs | TypeScript handbook (not run here) |
| Content mappers ignored, or untrusted code run in CI | `--runExternalCode` requirement + trusted-packages rule; never in CI jobs that build unreviewed pull requests | Microsoft TS 7.1 release blog, TypeScript handbook |
| Files emit to dist/src/ instead of dist/ | Explicit rootDir detection script | TS 6.0 beta blog (PR #62418) |
| Hundreds of missing-types errors | types:[] default detection + fix guide | TS 6.0 beta blog (PR #63054) |
| Unsafe tsc-with-file-args use | TS5112 detection + --ignoreConfig guidance | TS 6.0 beta blog (PR #62477) |
| Unverified third-party claims asserted as fact | `references/unverified-claims.md` refusal list | internal cross-source audit |

## Quick Usage

```
"Migrate my project from TypeScript 5.9 to 6"
"Should I adopt TypeScript 7? My project uses Vue + Volar"
"Upgrade us from TypeScript 7.0 to 7.1 — what will break?"
"Explain this TS2344 'non-distributed' error after the 7.1 upgrade"
"Show me how to use the new TypeScript 7.1 API to type-check files in a script"
"Can we drop the typescript6 alias now that 7.1 is out?"
"Run a TS 6 deprecation scan and explain the TS5101 errors"
"Set up the typescript6 side-by-side pattern so typescript-eslint keeps working under TS 7"
"Help me incrementally turn on noUncheckedIndexedAccess across a large codebase"
```
