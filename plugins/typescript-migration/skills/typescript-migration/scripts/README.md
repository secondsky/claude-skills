# typescript-migration scripts

All scripts are **read-only detection/audit helpers**. None modify user source. The only external mutation permitted by the skill is the official `ts5to6` codemod, invoked separately and only with explicit user approval.

| Script | Purpose |
|---|---|
| `detect-ts-version.sh` | Read package.json + node_modules + `tsc --version` to report which TypeScript the `tsc` command really runs (the project-local one first), any `@typescript/*` aliases, and classify the project (5.x / 6.x / 7.0.x / 7.1.x). Warns when `tsc` and `node_modules/typescript` disagree (the npm no-alias trap), and says so when no compiler could be run. |
| `audit-ts7-breakers.sh` | Grep for tooling and tsconfig patterns that break or need attention under TS 7 (Compiler-API tools, Volar/Angular, deprecated options, `module` keyword, `assert` imports). Reads the root `package.json` and nested workspace ones up to 4 levels deep, and matches option values in any case (`"ES5"`, `"Node10"`). Prints the compiler `tsc` starts for the scanned project, labels each finding for TS 7.0 or TS 7.1, and lists registered content mappers as information. |
| `ts6-deprecation-scan.sh` | Run `tsc --noEmit` and tally TS5xxx deprecation/removal diagnostic codes (TS5011, TS5101-5108, TS5111, TS5112). |
| `compare-tsc7-tsc6.sh` | Run TS 7 `tsc` and TS 6 `tsc6` side-by-side and diff diagnostic-code counts. Microsoft's official CI safety-net pattern. |

## Usage

```bash
./scripts/detect-ts-version.sh
./scripts/audit-ts7-breakers.sh [path]
./scripts/ts6-deprecation-scan.sh [tsconfig-path]
./scripts/compare-tsc7-tsc6.sh [tsconfig-path]
```

`detect-ts-version.sh` and `audit-ts7-breakers.sh` read `package.json` with `jq` when it is installed and fall back to `grep` + `awk` when it is not (the fallback sees every `"key": "value"` pair in the file, so it has no section awareness). `ts6-deprecation-scan.sh` and `compare-tsc7-tsc6.sh` do not need `jq`. `compare-tsc7-tsc6.sh` additionally requires `@typescript/typescript6` installed.
