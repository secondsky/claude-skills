# TypeScript Migration Playbooks

Ordered checklists for each migration path. All paths enforce the Golden Rule: never skip TypeScript 6.

## Playbook A: 5.x → 6.0

1. **Create a migration branch.** `git checkout -b migrate-ts-6`
2. **Set up safety nets.** Run full test suite, type-check, and build to establish a baseline.
3. **Upgrade TypeScript.** `npm install -D typescript@^6` (or `pnpm` / `yarn` / `bun add`).
4. **Run a deprecation scan.** `npx tsc --noEmit`. Capture all TS5xxx codes.
5. **Apply the temporary escape hatch (optional).** If overwhelmed, set `"ignoreDeprecations": "6.0"` to silence warnings and ship the upgrade incrementally. **This will NOT work in TS 7.**
6. **Fix Priority 1 changes** (from `ts6-breaking-changes.md` §8):
   - Set `"types": ["node"]` (or needed `@types`).
   - Set `"rootDir": "./src"` if sources are in a subdir.
   - Embrace `strict: true` or set `"strict": false` explicitly.
7. **Apply the `ts5to6` codemod for the disruptive two** (if user approves):
   ```bash
   npx @andrewbranch/ts5to6 --fixBaseUrl .
   npx @andrewbranch/ts5to6 --fixRootDir .
   ```
8. **Fix Priority 2 changes**: target, module, esModuleInterop imports, `assert {}` → `with {}`, `module Foo {}` → `namespace Foo {}`, `tsc <file>` scripts (add `--ignoreConfig`).
9. **Fix Priority 3**: remove `downlevelIteration`, migrate `moduleResolution`, migrate `module`, remove `outFile`, remove `alwaysStrict: false` etc.
10. **Take quick wins** (Priority 4): simplify `lib`, adopt `getOrInsert`, etc.
11. **Remove `ignoreDeprecations: "6.0"`** once clean.
12. **Verify**: `npx tsc --noEmit`, full test suite, build. Commit.

## Playbook B: 6.0 → 7.x

1. **Confirm zero TS 6 deprecation warnings.** If any remain, finish Playbook A first. `ignoreDeprecations: "6.0"` does NOT work in TS 7.
2. **Audit for breakers.** Run `scripts/audit-ts7-breakers.sh`. Resolve flagged tools per `ecosystem-compatibility.md`.
3. **Classify the project** per the SKILL.md Decision Matrix. Transformer-dependent (ts-patch, ttypescript, typia) → **stay on TS 6**. Vue/Svelte/Astro/MDX → on 7.0 stay on TS 6; on 7.1, content mappers are an opt-in, early-stage alternative (`ts7-1-release.md` §8).
4. **Set up the side-by-side pattern** (recommended for most existing projects):
   ```json
   {
     "devDependencies": {
       "@typescript/native": "npm:typescript@^7.1.2",
       "typescript": "npm:@typescript/typescript6@^6.0.2"
     }
   }
   ```
5. **Confirm which compiler `tsc` runs.** `npx tsc --version` must print `Version 7.x`. With npm, keep the alias named `@typescript/native` — with most other names `tsc` silently stays on TS 6. (Removing old `.tsbuildinfo` files is tidy; TS 7 ignores and rewrites them.)
6. **Install the VS Code TS 7 extension** (`TypeScriptTeam.native-preview`). It auto-enables.
7. **Run both compilers in CI** and diff diagnostic codes:
   ```bash
   npx tsc --noEmit   > ts7-errors.txt 2>&1   # tsc prints errors to STDOUT — "2> file" captures nothing
   npx tsc6 --noEmit  > ts6-errors.txt 2>&1
   diff <(grep -oE 'TS[0-9]+' ts7-errors.txt | sort | uniq -c) \
        <(grep -oE 'TS[0-9]+' ts6-errors.txt | sort | uniq -c)
   ```
   Investigate every divergence. Use `--stableTypeOrdering` on TS 6 to align type ordering (note: free and always-on in TS 7).
8. **Check NEW TS 7 breaking changes** (not present in TS 6):
   - Template literal Unicode code-point preservation — grep for type-level string utilities.
   - JS file handling rework — if the repo has `.js` files with `@enum`, `@class`, standalone `?`, postfix `!`, or Closure function syntax, fix them.
9. **Tune performance** (optional): `--checkers 8` on beefy CI runners; `--checkers 1` or `--singleThreaded` on constrained ones.
10. **Switch the editor default to TS 7.**
11. **Verify**: full test suite, build, and a representative dev-session smoke test.
12. **Commit and roll out incrementally.** Keep the `@typescript/typescript6` alias until each API-dependent tool has a release that states it supports the 7.1 API.

## Playbook C: 5.x → 7.x (via 6.0)

Do NOT skip TS 6. Execute Playbook A in full, then Playbook B.

If time pressure is extreme: at minimum pass through TS 6 with `"ignoreDeprecations": "6.0"` set, then proceed to Playbook B. The escape hatch is a pause, not a skip — TS 7 ignores it entirely.

## Playbook D: Intra-Version Strict-Flag Rollout (no version change)

For enabling a stricter `compilerOption` (e.g. `noUncheckedIndexedAccess`, `erasableSyntaxOnly`, `noImplicitOverride`) on an existing large codebase, see `ts-migrating-tool-guide.md` for the conditional `ts-migrating` tool offer.

## Playbook E: 7.0 → 7.1 (in place)

No TS 6 step and no new deprecations — but three things can change under you: a stricter type check, the default `target`, and the DOM types. Detail and error codes: `references/ts7-1-release.md`.

1. **Record a baseline.** `npx tsc --version` (prints `Version 7.0.x`), then `npx tsc --noEmit` — save the `TSxxxx` codes and counts.
2. **Decide about `target` first.** If tsconfig sets no `target`, 7.1 switches the default from `es2025` to `es2026` (and `lib` follows). Pin `"target": "es2025"` now if the output or library set must not move; otherwise accept the new default on purpose.
3. **Upgrade.** `npm install -D typescript@^7.1.2` — or bump the alias to `"@typescript/native": "npm:typescript@^7.1.2"`. Then check that `npx tsc --version` prints `Version 7.1.x`.
4. **Type-check and compare with the baseline.** `npx tsc --noEmit`. Expect nothing new, or only the codes in steps 5–6. Anything else: look it up in `ts7-1-release.md` §12.
5. **Fix `TS2344`** ("…only assignable to the non-distributed 'A'"). Drop the constraint that only held un-distributed, stop distributing with a one-element tuple (`[A] extends [B] ? …`), or call an alias without the cross-parameter constraint (`ts7-1-release.md` §2.1).
6. **Fix library errors.** `TS2318` / `TS2339` / `TS2550`: a global type or built-in is outside the selected `lib` — add the missing `lib` entry (`esnext`, `esnext.disposable`, …) or stop using the API. New errors in DOM code with no source change come from the `lib.d.ts` update. `TS2823` / `TS18113`: `module` is unset or not an ESM value — set it explicitly (`esnext`, `preserve`, …); import attributes and `import source` do not accept the default.
7. **Leave tooling alone unless it says otherwise.** typescript-eslint, ts-morph, vue-tsc, ts-jest, ts-loader keep using the side-by-side alias. The 7.1 API is new and different — a tool supports it only when its own release notes say so.
8. **Embedded files (optional).** To try plain `tsc` on `.vue` / `.astro` / `.svelte` / `.mdx`, follow `ts7-1-release.md` §8 on a branch: register a mapper, pass `--runExternalCode`, expect pre-1.0 packages. Keep `--runExternalCode` out of CI jobs that build pull requests — the pull request chooses the mapper package. Check pull requests without the flag. Before switching anything over read §8.5 (handbook facts, not tested here): mapped files are not emitted as JS, declaration names change, a mapper with `outputExtensions` requires `rewriteRelativeImportExtensions`, and a failing mapper fails quietly — its files are treated as empty.
9. **In-house compiler scripts (optional).** Port code that imported the old Compiler API to `typescript/sync` — numeric enum options, `using` / `dispose()`, `getSourceFileNames()` (`ts7-1-release.md` §7.7).
10. **If you use `--rewriteRelativeImportExtensions`**: note the new `--disableDynamicImportExtensionRewriting` for when a content mapper's `outputExtensions` conflicts with the runtime helper.
11. **Verify**: full test suite, build, and a short editor session. `.tsbuildinfo` files from 7.0 can stay.
12. **Commit.** Rollback is `npm install -D typescript@7.0.x`.

## Rollback Plan Template

For any playbook, before starting:
```bash
git tag pre-ts-migration
git checkout -b migrate-ts-X
# ... work ...
# If something breaks badly:
git checkout main
git branch -D migrate-ts-X
git tag -d pre-ts-migration  # once confident
```

For TS 7 side-by-side: rollback is just removing the npm aliases and reinstalling standard `typescript@^6`.

## Sources

- TS 7.1 release blog: https://devblogs.microsoft.com/typescript/announcing-typescript-7-1/
- TS 6.0 beta blog: https://devblogs.microsoft.com/typescript/announcing-typescript-6-0-beta/
- TS 7.0 release blog: https://devblogs.microsoft.com/typescript/announcing-typescript-7-0/
- ts5to6 codemod: https://github.com/andrewbranch/ts5to6
- CHANGES.md tracker: https://github.com/microsoft/typescript-go/blob/main/CHANGES.md
