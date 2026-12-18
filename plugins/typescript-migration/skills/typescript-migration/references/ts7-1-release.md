# TypeScript 7.1 — New API, Content Mappers, `es2026`

> Sourced from Microsoft's official TypeScript 7.1 release announcement (2026-12-17) and verified against the real `typescript@7.1.2` package on 2026-12-18. Statements that come only from the announcement are marked **[post]**; statements that come from Microsoft's handbook pages on content mappers are marked **[handbook]** (no mapper package was installed or run for this skill); everything else was exercised on the compiler. For TS 7.0 basics (install, parallelization flags, 7.0 performance) see `ts7-go-rewrite.md`.

## 1. Release Facts

| | |
|---|---|
| Stable | 2026-12-17 — npm `typescript@7.1.2` |
| Install | `npm install -D typescript` — the standard package is TS 7 |
| Requirement | Node.js `>=16.20.0` (package `engines`) |
| Upgrade from 7.0 | **In place** — no TS 6 step, no new deprecations or removals |
| Microsoft's own wording | "now officially stable and ready for use in all your projects" **[post]**. This reference is more careful about one thing only — content mappers — because their packages are pre-1.0 (§8.3) |
| Next | TypeScript 7.2, focused on build speed and memory **[post]** |

The `typescript` package `exports` map lists: `.` (version info only), `./sync`, `./sync/transport`, `./async`, `./async/transport`, `./fs`, `./path`, `./proto`, `./wasm`, `./vscode`, `./ast`, `./ast/is`, `./ast/factory`, `./ast/clone`, `./ast/utils`, `./ast/scanner`, `./ast/visitor`, and `./schemas/*`. Only the seven entry points in §7 are described by the announcement — do not recommend the others. There is **no** `typescript/transform`, `typescript/compiler`, or `typescript/language-service` entry point (each fails with `ERR_PACKAGE_PATH_NOT_EXPORTED`).

## 2. Breaking and Behavioral Changes (7.0 → 7.1)

The announcement lists one real breaking change plus DOM type updates. Two more things change silently because defaults moved.

### 2.1 Stricter checks on distributive type parameters — `TS2344`

Inside the branches of a distributing conditional type, the type parameter is now treated as a **new** parameter: a subtype of the original, but unrelated to other parameters constrained to the original.

```typescript
type Show<A extends number, B extends A> = `${B} extends ${A}`;

type Issue<A extends number, B extends A> =
    A extends B ?
        never :
        Show<A, B>;
//              ~
// error TS2344: Type 'B' does not satisfy the constraint 'A'.
//   'B' is only assignable to the non-distributed 'A', but 'A' has been distributed here.
```

`A` is distributed here (each union member checked alone), so the `B extends A` constraint no longer holds. A `Cat` is a subtype of `Animal`, but not of every kind of `Animal`. Fixes, all verified on 7.1.2:

```typescript
type Show<A extends number, B extends A> = `${B} extends ${A}`;

// Fix 1 — drop the constraint that only held for the un-distributed parameter.
type Fix1<A extends number, B extends A> = A extends B ? never : `${B} extends ${A}`;

// Fix 2 — keep Show, but do NOT distribute: wrap both sides in a one-element tuple.
type Fix2<A extends number, B extends A> = [A] extends [B] ? never : Show<A, B>;

// Fix 3 — distribute, but call an alias that has no cross-parameter constraint.
type ShowAny<A2 extends number, B2 extends number> = `${B2} extends ${A2}`;
type Fix3<A extends number, B extends A> = A extends B ? never : ShowAny<A, B>;
```

Not a fix: re-binding inside the branch (`A extends infer T ? (T extends B ? never : Show<T, B>) : never`) still errors — `T` fails `Show`'s `number` constraint. The announcement's advice: remove the unnecessary constraint or add conditional type checks that satisfy the other type's constraints **[post]** (issue [#63708](https://github.com/microsoft/TypeScript/issues/63708), PR [#64237](https://github.com/microsoft/TypeScript/pull/64237)).

### 2.2 Default `target` and `lib` move from `es2025` to `es2026`

`--target` defaults to `es2026` on 7.1 (it was `es2025` on 7.0). Because `lib` follows `target`, a tsconfig with **no explicit `target`** gets the `es2026` libraries after the upgrade. Mostly additive, but it is a change: pin `"target"` explicitly if the project's output or library set must stay on `es2025`.

### 2.3 `lib.d.ts` updates

Types generated for the DOM may affect type-checking **[post]** (issue [#63702](https://github.com/microsoft/TypeScript/issues/63702)). Symptom: new type errors in DOM-touching code with no source change.

### 2.4 Dynamic import extension rewriting can now error with content mappers

With `--rewriteRelativeImportExtensions`, TypeScript emits a runtime helper that rewrites extensions in non-literal `import()` / `require()` calls (e.g. `import(dir + "/foo.ts")`). When a content mapper also declares `outputExtensions` plus an `include` filter, the helper cannot rewrite those paths reliably, so that combination is now an error **[post]**. Escape hatch: §3.

### 2.5 What does NOT change

- **No new deprecations or removals.** Every option that was a hard error in 7.0 still is, with the same codes (re-checked on 7.1.2 — see `ts6-breaking-changes.md`).
- A `.tsbuildinfo` written by 7.0 is accepted by 7.1: the first 7.1 run rewrites it, later runs reuse it.
- `preserveConstEnums` still exists and still works (const enums are inlined by default; the flag emits the enum object — and so do `isolatedModules` and `verbatimModuleSyntax`, verified on 7.1.2). `--declarationMap` works.
- `--checkers`, `--builders`, `--singleThreaded`, `--ignoreConfig` are unchanged. `--builders` is only valid together with `--build` (`TS5093` otherwise).

## 3. `--disableDynamicImportExtensionRewriting`

New boolean compiler option, default `false`. Help text: "Disable runtime rewriting of file extensions in non-literal 'import()' and 'require()' calls when 'rewriteRelativeImportExtensions' is enabled."

| | `rewriteRelativeImportExtensions` alone | + `disableDynamicImportExtensionRewriting` |
|---|---|---|
| Static relative imports (`./helper.ts`) | rewritten to `.js` | still rewritten |
| Non-literal dynamic imports (`import(dir + "/foo.ts")`) | wrapped in a `__rewriteRelativeImportExtension` runtime helper | left untouched — **you** own the runtime path |

Use it when a content mapper's `outputExtensions` conflicts with the helper, or when the extra runtime helper is unwanted. The developer or tooling then has to make sure the path resolves at runtime **[post]** (PR [#65289](https://github.com/microsoft/TypeScript/pull/65289)).

## 4. `--target es2026` and Library Additions

`es2026` is a stable `--target` and `--lib` value (and the default target). **Only the library additions are significant** — declarations moved from `esnext` as proposals stabilized **[post]** (PR [#64096](https://github.com/microsoft/TypeScript/pull/64096)):

`Math.sumPrecise()`, `Iterator.concat()`, `JSON.rawJSON()`, a `JSON.parse()` overload for parsing with original text, `Error.isError()`, `Map.prototype.getOrInsert()` / `getOrInsertComputed()` (same two on `WeakMap`), `Uint8Array.prototype.toBase64()` / `setFromBase64()` / `toHex()` / `setFromHex()`, `Uint8Array.fromHex()` / `fromBase64()`, `Array.fromAsync()`.

Still proposals, available only with `esnext` in `--lib`: `Promise.allKeyed`, `Promise.allSettledKeyed`, `Iterator.zip`, `Iterator.zipKeyed`, `Iterator.prototype.chunks`, `Iterator.prototype.join`, `Iterator.prototype.includes` **[post]** (PRs [#64093](https://github.com/microsoft/TypeScript/pull/64093), [#64095](https://github.com/microsoft/TypeScript/pull/64095)).

Migration note: these are **type libraries only**. Setting `--target es2026` does not polyfill anything — the runtime must support the features, or they must be transpiled/polyfilled separately.

`es2026` is a `target` and `lib` value only. `module` has no `es2026` value: `"module": "es2026"` is `TS6046` (valid: `commonjs`, `es6`, `es2015`, `es2020`, `es2022`, `esnext`, `node16`, `node18`, `node20`, `nodenext`, `preserve`).

## 5. Import Attributes in Ambient Modules

Ambient module declarations can now match import attributes with a `with` clause. Missing attributes become errors, and the import is typed by its attribute.

```typescript
// You can write this in a global .d.ts file with no import statements.

declare module "*" with { type: "css" } {
    const content: CSSStyleSheet;
    export default content;
}

declare module "*" with { type: "text" } {
    const content: string;
    export default content;
}

declare module "*" with { type: "bytes" } {
    const content: Uint8Array;
    export default content;
}
```

Rules:

- Imports matched by these declarations are **not** validated against files on disk; failed lookups appear at runtime or during a bundler's build **[post]** (PR [#63931](https://github.com/microsoft/TypeScript/pull/63931)).
- These declarations are **not** in the built-in libraries. Microsoft advises libraries **not** to publish them — end users declare them per project **[post]**.
- Import attributes need `module` set explicitly to an ESM value (`esnext`, `preserve`, or `nodenext` / `node20` / `node18`) and an ESM file. With `module` left unset: `TS2823`. In a CommonJS-format file: `TS2856`.
- The 7.0 announcement says `module` "defaults to esnext". That describes the output (ES `import` / `export` are kept), not the option value this check reads: with `module` unset, `TS2823` appears through a tsconfig file and on the command line (verified on 7.1.2 at `target` es2015, es2022, and the default).
- A missing required attribute: `TS2307` ("Cannot find module …"). A different attribute simply picks the matching declaration, if any.

The old wildcard-by-extension form (`declare module "*.css"`) still works; it just ignores attributes.

## 6. Source Phase Imports

Support for the [source phase imports](https://github.com/tc39/proposal-source-phase-imports) proposal **[post]** (PR [#63915](https://github.com/microsoft/TypeScript/pull/63915)).

```typescript
import source SuperFastThing from "./super-fast-thing.wasm";
import { WASI } from "node:wasi";

// WebAssembly source imports are already supported in recent versions of Node.js.
const wasi = new WASI({ /*...*/ });
const fastThingInstance = await WebAssembly.instantiate(SuperFastThing, {
    wasi_snapshot_preview1: wasi.wasiImport,
});

// Dynamic form:
const SuperFastThing2 = await import.source("./super-fast-thing.wasm");
```

| Rule | If broken |
|---|---|
| Default imports only | `TS18112` for named / namespace imports |
| `module` must be set to `esnext`, `nodenext`, or `preserve` — leaving it unset also fails | `TS18113` |
| The file must be ESM | `TS18115` (a statement that compiles to a CommonJS `require`) |
| `esnext` must be in `lib` (or just `esnext.modulesource`, or `target: esnext`) | `TS2318` "Cannot find global type 'AbstractModuleSource'" — the 7.1 default target (`es2026`) is **not** enough |
| A source import is a value | use `typeof M` in type positions (`TS2749` otherwise) |

Semantics: every source import has the type `AbstractModuleSource` and represents the module after parsing, before its imports are linked or its code runs. Source imports keep their identity, so they work in `Map`s and `Set`s **[post]**. For `.wasm` the value is a `WebAssembly.Module` that can go straight into `WebAssembly.instantiate` **[post]**. JavaScript source imports are largely unsupported by runtimes today **[post]**.

Verified on 7.1.2: TypeScript does not check that the `.wasm` file exists (a missing file gives no error under `bundler` or `nodenext` resolution), and `import source` is emitted unchanged at every `target` tried (es2015 to esnext). The imported value is typed `AbstractModuleSource`, not `string` — assigning it to a `string` is `TS2322`.

## 7. The TypeScript 7.1 API

TS 7.0 shipped no programmatic API. TS 7.1 ships a **new, modular** one. It is not the old Compiler API with a switch flipped — tools written against `import * as ts from "typescript"` must be ported.

### 7.1 Entry points

| Entry point | Purpose |
|---|---|
| `typescript/sync` | Synchronous compiler client: compiler options, type-checker and program APIs |
| `typescript/async` | `Promise`-based equivalent of the sync client |
| `typescript/fs` | Request-scoped full and layered file systems |
| `typescript/ast` | AST node types and enums such as `SyntaxKind` and `ScriptTarget` |
| `typescript/ast/is` | Node type guards |
| `typescript/ast/factory` | `create*` and immutable `update*` functions |
| `typescript/wasm` | **Experimental** `wasip1` entry point, for when `@typescript/typescript-wasip1-wasm` is installed |

The root export (`import … from "typescript"`) carries only `version` and `versionMajorMinor`.

### 7.2 One complete example — type-check files and get the JS in memory

Adapted from the announcement's batch-compilation example. Unlike `tsc`, this does **not** discover or load a `tsconfig.json` and does not support `--project` — file names and options are passed explicitly. Save it as an ES module (`.mts`, or `"type": "module"` in `package.json`): as a CommonJS script the `import` lines fail. Needs a Node version that runs TypeScript directly and supports `using` (verified on Node 24.22).

```typescript
// check.mts — run with: node check.mts a.ts b.ts
import { API, formatDiagnosticsWithColorAndContext, type Diagnostic } from "typescript/sync";

using api = new API();

const reportErrors = (diagnostics: readonly Diagnostic[]) => {
    console.log(formatDiagnosticsWithColorAndContext(diagnostics, api));
};

// 1. Parse command-line filenames and compiler options, report any errors.
const commandLineArgs = process.argv.slice(2);
const parsedCommandLine = api.parseCommandLine(commandLineArgs);
if (parsedCommandLine.errors.length > 0) {
    reportErrors(parsedCommandLine.errors);
    process.exit(1);
}

// 2. Create the program by resolving and parsing all files in the entry points.
using program = api.createProgram(parsedCommandLine.fileNames, parsedCommandLine.options);

// 3. Collect and report every diagnostic.
const diagnostics = [
    ...program.getGlobalDiagnostics(),
    ...program.getProgramDiagnostics(),
    ...program.getSyntacticDiagnostics(),
    ...program.getSemanticDiagnostics(),
];
if (diagnostics.length > 0) {
    reportErrors(diagnostics);
}

// 4. Emit to memory instead of disk. Returns { emitSkipped, diagnostics, outputFiles }.
//    `outputFiles` is a Map keyed by the ABSOLUTE output path — e.g. /Users/you/app/a.js —
//    even when relative file names were passed. Value: { text, sourceFileName, ... }.
//    Match with endsWith(), not equality against "a.js".
const emitResult = program.emitToString();
for (const [fileName, file] of emitResult.outputFiles) {
    if (!fileName.endsWith("a.js")) continue; // example filter
    console.log(`--- ${fileName} ---\n${file.text}`);
}
```

`program.emit()` (no arguments) writes to disk and returns `{ emitSkipped, diagnostics, emittedFiles, fileSystem }`.

**`noEmitOnError` is honored by both `emit()` and `emitToString()`** (verified with a file containing one type error): with `noEmitOnError: true`, `emitToString()` returns `emitSkipped: true` and an empty `outputFiles`; with the default (`false`) the JS is still returned next to the diagnostics. So check `emitSkipped` and `emitResult.diagnostics` before using the output.

### 7.3 Dispose everything

`API`, `Program`, and `Snapshot` objects hold memory on the Go side. They are `Disposable`: either declare them with `using` (as above), or call `api.close()`, `program.dispose()`, or `api[Symbol.dispose]()`. Without that, the Go side leaks — the announcement's wording: "we'll leak on the Go side" **[post]**. A disposed object cannot be used again (a disposed program throws `api: client error: snapshot N not found`); disposing twice is safe. `using` is a JavaScript syntax feature — on older runtimes call the explicit methods instead.

### 7.4 Gotchas verified on 7.1.2

- **Options take numbers, not strings.** `createProgram(fileNames, { target: "es2022" })` throws `panic: interface conversion: interface {} is string, not float64`. Import the enums: `ScriptTarget` from `typescript/ast`, `ModuleKind` and `ModuleResolutionKind` from `typescript/proto` (`ScriptTarget.ES2022`, `ModuleKind.ESNext`, `ModuleResolutionKind.Bundler`).
- **`emitToString()` keys are absolute paths.** Relative file names are accepted by `createProgram`, but `outputFiles` is keyed by the full output path, so `fileName === "a.js"` never matches — use `fileName.endsWith("a.js")`. Each value is `{ text, sourceFileName, … }`.
- **No `program.getSourceFiles()` and no `program.getTypeChecker()`** — use `program.getSourceFileNames()` + `program.getSourceFile(name)`. A `Checker` class is exported from `typescript/sync`, but the announcement does not document how to obtain one.
- **Loading a tsconfig is explicit:** `api.parseConfigFile("<path to tsconfig.json>")` returns `{ fileNames, options, compileOnSave, raw, errors }`, ready for `createProgram`. (`api.readConfigFile(path)` returns `{ config }`.) Verified on 7.1.2, but not part of the announcement — check the API docs before relying on it.
- `api.transpileModule`, `api.createSourceFile`, `api.transpileDeclaration`, `BuildOrchestrator`, and `LanguageService` exist on 7.1.2 but are not described by the announcement — treat as undocumented.
- `instantiateWasmSync()` without `@typescript/typescript-wasip1-wasm` installed fails with a bare `WebAssembly.Instance(): Argument 0 must be a WebAssembly.Module`.

### 7.5 Snapshots — changes over time

A snapshot is the state of all projects and programs at one point in time. `api.createSnapshot(...)` makes a fresh one; `snapshot.update(...)` derives the next one from it, which saves rebuilding the world. Programs and projects have `id`s that persist across updates. You can keep querying an earlier snapshot, but never mix objects from different snapshots' programs, projects, or checkers **[post]**.

```typescript
import { ScriptTarget } from "typescript/ast";
import { createFileSystemLayer, createFileSystemWithLib } from "typescript/fs";
import { API } from "typescript/sync";
import { resolve } from "node:path";

const fileName = resolve("snapshot-example.ts");

using api = new API();
using before = api.createSnapshot({
    fileSystem: createFileSystemWithLib([
        [fileName, 'export const answer: number = "forty-two";'],
    ]),
    createPrograms: [
        {
            rootFiles: [fileName],
            compilerOptions: {
                strict: true,
                noEmit: true,
                target: ScriptTarget.ES2022,
            },
        },
    ],
});

using beforeProgram = before.operation.createdPrograms[0];
console.log("before:", beforeProgram.getSemanticDiagnostics().length);

using after = before.update({
    fileSystem: createFileSystemLayer([
        [fileName, "export const answer: number = 42;"],
    ]),
    ensurePrograms: [beforeProgram.id],
});

using afterProgram = after.getProgram(beforeProgram.id);
if (!afterProgram) {
    throw new Error("The updated program was not found.");
}

console.log("after:", afterProgram.getSemanticDiagnostics().length);
console.log("before again:", beforeProgram.getSemanticDiagnostics().length);

// Outputs:
//  before: 1
//  after: 0
//  before again: 1
```

`ensurePrograms` names the programs whose updates you want forced in the new snapshot; the default is lazier and lets you stack `update()` calls **[post]**.

### 7.6 File system APIs

By default the API works on the host file system. From `typescript/fs`:

| Function | Behavior |
|---|---|
| `createFileSystem(files)` | Defines a complete file system. Unlisted files are absent, unless explicitly mounted. |
| `createFileSystemWithLib(files)` | Same, plus a read-only mount of the compiler's default libraries. |
| `createFileSystemLayer(files)` | Overrides selected files, falling back to the base snapshot's file system or the host file system. |
| `createFileSystemFromSnapshot(oldSnapshot, extraFSLayer?)` | Reapplies the synthetic overrides of an earlier snapshot onto a newer one, optionally layering more changes. |

`removedPaths` blocks lookups to the underlying system. File watching is not included: report creations, deletions, and modifications through the `fileNotifications` option of `snapshot.update()`; changes that are not in the host file system need another layer **[post]**.

### 7.7 Porting table (old Compiler API → 7.1 API)

| TS ≤ 6 | TS 7.1 |
|---|---|
| `import * as ts from "typescript"` | `import { API } from "typescript/sync"` |
| `ts.createProgram(fileNames, options)` | `api.createProgram(fileNames, options)` — numeric enum options |
| `program.getSourceFiles()` | `program.getSourceFileNames()` + `program.getSourceFile(name)` |
| `ts.getPreEmitDiagnostics(program)` | the four `get*Diagnostics()` methods (global, program, syntactic, semantic) |
| `program.emit(sourceFile, writeFile)` | `program.emit()` (disk) or `program.emitToString()` (memory) |
| `ts.readConfigFile` + `ts.parseJsonConfigFileContent` | `api.parseConfigFile(path)` (probe-verified, see §7.4) |
| `ts.transform`, `ts.factory`, custom transformers | **no equivalent announced** |
| nothing to release | `using` / `dispose()` / `close()` required |

### 7.8 The API and the side-by-side pattern

The alias pattern makes `typescript` resolve to `@typescript/typescript6`. Under it, `import "typescript/sync"` **fails** (`ERR_MODULE_NOT_FOUND`); a tool ported to the 7.1 API has to import `@typescript/native/sync` instead, or the project has to drop the alias. So the alias is for tools that still use the **old** API — remove it once every such tool has shipped a release that states it supports the 7.1 API.

## 8. Content Mappers

A **content mapper** is a plugin registered for a file extension. It produces a virtual TypeScript/JavaScript view of a file — think `.vue`, `.astro`, `.svelte`, `.mdx` — with regions mapped back to the original, so errors and spans line up. It makes Volar's model a first-class part of the compiler, and lets plain `tsc` check these files from the command line **[post]** (write-up: [typescript-go#4712](https://github.com/microsoft/typescript-go/pull/4712)). Text edits are more limited than error reporting — see §8.5 **[handbook]**.

### 8.1 Setup

```jsonc
// tsconfig.json
{
  "compilerOptions": {
    // ...
  },
  "include": ["src"],   // must cover the mapped extensions; "src/**/*.ts" will not pick up .vue  [handbook]
  "contentMappers": [
    { "package": "@vue/content-mapper", "options": { "target": 3.5 } },
    { "package": "css-modules-content-mapper", "extensions": [".module.css"] }
  ]
}
```

- `contentMappers` is a **top-level** tsconfig property; placed under `compilerOptions` it is `TS5023` "Unknown compiler option" (verified on 7.1.2). Each entry allows `package` (required), `extensions`, `include`, `outputExtensions`, `options` — shape per `properties.contentMappers` in the `schemas/tsconfig.schema.json` shipped in the `typescript` package.
- `extensions` narrows or replaces the mapper's own defaults (declared as `typescript.contentMapper.extensions` in the mapper's package manifest). `include` narrows which files it handles (schema and **[handbook]**).
- Shared configs: put `contentMappers` in the base config that others `extends` **[handbook]**.
- Run with **`tsc --runExternalCode`**. Without it TypeScript ignores content mappers **[post]** **[handbook]**, and imports of the mapped files fail with `TS2307` (that error was reproduced with no mapper installed).
- A mapper entry whose package is not installed: `TS18075` "The content mapper package '…' could not be resolved."
- Relative imports of mapped files must include the extension (`./UserList.vue`) **[handbook]**.
- Editors: the VS Code TypeScript 7 extension runs mappers only in a **trusted** workspace after a content-mapper permission, and can switch them off with the `js/ts.contentMappers.enabled` setting **[post]**.

### 8.2 Safety rule

> Content mappers are effectively arbitrary executables that TypeScript dispatches to **[post]**.

Register only mapper packages the project deliberately depends on and trusts, and do not add `--runExternalCode` to CI for a repository whose dependencies you have not reviewed. The flag exists to make this explicit.

The same applies to pull requests: a CI job that runs `tsc --runExternalCode` on code from pull requests you do not control lets the pull request pick the mapper package, because it can edit `tsconfig.json` and `package.json`. Keep the flag out of such jobs, whatever the CI trigger is. Check pull requests without the flag (for example with `vue-tsc`), and run the mapper check only after the change is reviewed.

### 8.3 Mapper packages (npm, 2026-12-18)

| For | Package | Version | Status |
|---|---|---|---|
| Vue | `@vue/content-mapper` | `4.0.0-alpha.x` | **alpha only** — even the `latest` tag is a pre-release |
| Svelte | `@sveltejs/ts-content-mapper` | 0.2.1 | pre-1.0 |
| Astro | `@astrojs/ts-content-mapper` | 0.2.1 | pre-1.0 |
| MDX | `@mdx-js/content-mapper` | 0.1.0 | pre-1.0 |
| Ember | `ember-content-mapper` | 0.7.0 | pre-1.0 |
| CSS Modules | `css-modules-content-mapper` | 0.6.0 | pre-1.0 |

None of these had a 1.0 release when TypeScript 7.1 shipped ("some of these are only published as pre-releases" **[post]**). Mappers also exist beyond these — SQL, GraphQL, and an [HTML sample](https://github.com/DanielRosenwasser/content-mapper-sample) **[post]**.

### 8.4 What this means for Vue / Svelte / Astro / MDX projects

| You are on | Do this |
|---|---|
| TS 7.0 | Unchanged: stay on TS 6 for these workflows (see `ts7-go-rewrite.md` §5) |
| TS 7.1, conservative | Keep `vue-tsc` / `astro check` / `svelte-check` on the side-by-side alias — they still use the TS 6 API. Nothing breaks by upgrading to 7.1. |
| TS 7.1, want plain `tsc` | Pilot a content mapper on a branch. Expect API churn and bugs while the packages are pre-1.0; do not present it as production-ready |

The announcement does not say whether `vue-tsc` or the other CLIs are replaced, changed, or deprecated — do not claim either way.

### 8.5 Running content mappers — what to expect **[handbook]**

Everything in this subsection comes from Microsoft's "Implementing content mappers" handbook page. None of it was exercised for this skill — no mapper package was installed or run. Read it before switching a project to plain `tsc` with a mapper.

**Output**

- Mapped virtual files are **not emitted as JavaScript**. With `--declaration`, declaration files are emitted from the transformed content: `App.svelte` → `App.d.svelte.ts` by default, or whatever name the mapper's `outputExtensions` specifies. Supplemental outputs become `App.svelte.0.d.ts`, `App.svelte.1.d.ts`, … and are referenced automatically. Declaration maps are supported.
- A mapper that declares `outputExtensions` makes **`--rewriteRelativeImportExtensions` mandatory**. That flag is what gives declarations the right name (`Component.gts` → `Component.d.ts`, not `Component.d.gts.ts`) and rewrites emitted relative imports to `.js` (`"./Component.gts"` → `"./Component.js"`). The handbook's example is Ember `.gts` components.

**Caching (`--incremental`, `--build`, `--watch`)**

- Mappers are supported in all three modes. Each project records a transform identity in `.tsbuildinfo`: the mapper's package name and version, the tsconfig entry's `options`, the compiler options named in the mapper's manifest, and — for a `dynamicConfig` mapper — the `configIdentity` it returns on `openProject`. A change re-transforms that mapper's files.
- Editing a mapper's code locally (one without `dynamicConfig`) does not change its identity: bump its `package.json` version, or use `--force` / `--clean`, when testing with `--incremental` or `--build`.
- A `dynamicConfig` mapper can register `watchedFiles`; when one changes, TypeScript closes and reopens that project's mapper session.

**When a mapper misbehaves**

- If a mapper crashes or breaks the protocol, TypeScript reports a diagnostic and treats the file as an **empty TypeScript file**. After **five failures in one project** it stops using that mapper and issues a final diagnostic.
- Command line: set the `TS_CONTENT_MAPPER_DEBUG` environment variable — the JSON-RPC traffic is logged and the mapper's stderr is passed through to tsc's stderr.
- VS Code: set the TypeScript LSP log level to Trace and read the **"TypeScript 7"** output channel; at lower log levels the mapper's stderr is discarded. The Content Mapper Inspector extension shows the virtual content and span mappings.
- Editing limits: text edits (rename, code actions, completion, formatting) are written back only through exact, length-preserving verbatim spans. Microsoft calls mappers "a baseline editing experience" — a framework may still ship its own language server.

**For tool authors (JavaScript API)**

- On a content-mapped source file: `file.text` is the transformed text, `file.originalText` the original, and `file.spanMap` maps between them (`file.spanMap.virtualToOriginalPosition(offset)` → `{ position, fidelity }`). Positions through the API are always UTF-16, whatever encoding the mapper uses. Supplemental outputs are listed on `file.supplementalSourceFileNames` and can be fetched with `program.getSourceFile(fileName)`.

## 9. Experimental WebAssembly (`wasip1`)

A new package, `@typescript/typescript-wasip1-wasm` (versioned with TypeScript, `7.1.2` at release), contains `lib/tsc.wasm`. It can be used as a library (e.g. `instantiateWasm` from `typescript/wasm`) or run as a WASI command for the `tsc` CLI or the LSP server under wasmtime, wasmer, or wazero. It is what lets TypeScript 7.1 run in the TypeScript Playground and, experimentally, in VS Code for the Web **[post]** (PR [#64174](https://github.com/microsoft/TypeScript/pull/64174)). Relevant for in-browser TypeScript (Monaco, playground-elements), which was "likely broken" on 7.0.

## 10. Performance (7.1 vs 7.0) **[post]**

About 90 further optimizations. Default of 4 type-checker threads, `--noEmit`:

| Codebase | TS 7.0 | TS 7.1 | Speedup | Time reduction |
|---|---|---|---|---|
| bluesky | 3.97s | 3.3s | 1.2x | 16.9% |
| mui-docs | 19.1s | 8.77s | 2.2x | 54.2% |
| sentry | 17.5s | 12.8s | 1.4x | 26.6% |
| t3code-server | 23s | 16.9s | 1.4x | 26.5% |
| vscode | 19.4s | 14.9s | 1.3x | 23.0% |

| Codebase | TS 7.0 | TS 7.1 | Memory reduction |
|---|---|---|---|
| bluesky | 2,036 MiB | 1,466 MiB | 28.0% |
| mui-docs | 7,043 MiB | 3,580 MiB | 49.2% |
| sentry | 6,459 MiB | 4,668 MiB | 27.7% |
| t3code-server | 6,716 MiB | 4,768 MiB | 29.0% |
| vscode | 8,401 MiB | 6,162 MiB | 26.6% |

## 11. What the Announcement Does Not Say

The 7.1 post names **no** release of any of these for the new API. Do not tell a user they work on 7.1 — tell them to check the tool's own release notes:

typescript-eslint · ts-morph · ts-node · ts-jest · ts-loader · typia · ts-patch / ttypescript (no transformer API is announced) · Angular template type-checking · Volar-based language tools as a whole (only the mapper packages above are named).

A web search on 2026-12-18 found no announced release either. That is absence of evidence: say "not announced", never "unsupported". The only hard facts are the npm versions in §8.3.

## 12. Error Codes Introduced or Commonly Hit on 7.1

| Code | Meaning | Fix |
|---|---|---|
| `TS2344` | Distributive type-parameter constraint (§2.1) | One of the three fixes in §2.1 |
| `TS2318` | Global type missing — `AbstractModuleSource`, `Disposable` | Add `esnext` (or `esnext.modulesource` / `esnext.disposable`) to `lib` |
| `TS2339`, `TS2550`, `TS2551` | Built-in missing from the chosen `lib` | Raise `lib` / `target`, or stop using the API |
| `TS2749` | A source import used as a type | Use `typeof M` |
| `TS2823` | Import attributes while `module` is unset or not an ESM value | Set `module` explicitly: `esnext`, `preserve`, or `node18` / `node20` / `nodenext` (with an ESM file) |
| `TS2856` | Import attributes in a CommonJS-format file | Make the file ESM |
| `TS18113`, `TS18112`, `TS18115` | Source phase import misuse (§6) — `TS18113` also when `module` is unset | See the rules table in §6 |
| `TS18075` | Content mapper package not resolvable | Install the package or remove the entry |
| `TS2307` | Cannot find module — also a missing import attribute or an ignored/missing mapper | Add the attribute; pass `--runExternalCode`; register the mapper |
| `TS5023` | Unknown compiler option — also `contentMappers` placed under `compilerOptions` | Move it to the top level |
| `TS5093` | `--builders` without `--build` | Use `tsc --build` |
| `TS6046` | Invalid option value — e.g. `module: "es2026"`, which is not a `module` value | Use `module: "esnext"` or `preserve` |

## 13. Sources

- Official TS 7.1 release (2026-12-17): https://devblogs.microsoft.com/typescript/announcing-typescript-7-1/
- TS 7.1 RC (2026-12-04): https://devblogs.microsoft.com/typescript/announcing-typescript-7-1-rc/
- TS 7.1 Beta (2026-10-20): https://devblogs.microsoft.com/typescript/announcing-typescript-7-1-beta/
- API documentation (review PR #65981): https://github.com/microsoft/TypeScript/pull/65981
- Content mappers — using: https://www.typescriptlang.org/docs/handbook/content-mappers/introduction.html
- Content mappers — implementing: https://www.typescriptlang.org/docs/handbook/content-mappers/implementation.html
- Content Mapper Inspector (VS Code): https://marketplace.visualstudio.com/items?itemName=andrewbranch.vscode-content-mapper-inspector
- HTML sample content mapper: https://github.com/DanielRosenwasser/content-mapper-sample
- npm dist-tags and versions as of 2026-12-18: `typescript@7.1.2`, `@typescript/typescript6@6.0.2`, `@typescript/typescript-wasip1-wasm@7.1.2`
