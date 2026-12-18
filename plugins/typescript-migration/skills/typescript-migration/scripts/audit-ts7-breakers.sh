#!/bin/bash

# audit-ts7-breakers.sh — Audit project for TypeScript 7 breakers
#
# Purpose: Detect tooling and tsconfig patterns that will break or require
#          attention under TypeScript 7 (the native Go port). Findings are
#          labelled for TS 7.0 or TS 7.1+: 7.1 ships a new API that each tool
#          must be ported to, and content mappers for embedded-language files.
#
# Read-only — greps package.json files (the root one and nested workspace ones,
#             up to 4 levels deep), tsconfig*.json, and .ts/.d.ts source files.
#             Option values are matched case-insensitively (tsc accepts "ES5"
#             as well as "es5").
#             Never modifies anything. The only external mutation permitted by
#             the typescript-migration skill is the official ts5to6 codemod,
#             invoked separately with explicit user approval.
#
# Usage: ./audit-ts7-breakers.sh [project-root]
#   project-root  Optional path to scan (defaults to cwd).
#
# Exit codes:
#   0  report produced (findings are reported, not errors)
#   1  ROOT is not a directory
set -uo pipefail

ROOT="${1:-$PWD}"
ROOT="$(cd "$ROOT" 2>/dev/null && pwd)" || {
  echo "Error: path does not exist or is not a directory: $1" >&2
  exit 1
}
if [ ! -d "$ROOT" ]; then
  echo "Error: not a directory: $ROOT" >&2
  exit 1
fi

BREAKER_COUNT=0
inc_breakers() { BREAKER_COUNT=$((BREAKER_COUNT + 1)); }

# --- Helper: declared dependencies --------------------------------------------
# One line per declared dependency (dependencies, devDependencies, peerDependencies)
# across the ROOT package.json AND nested ones (workspaces), built once:
#   <name> TAB <version> TAB <relative package.json>
# A tool listed only in packages/app/package.json is found too.
DEP_INDEX=""
DEP_INDEX_READY=0

# dep_index_lines <package.json> <relative path>
#   -> one "name TAB version TAB path" line per declared dependency
dep_index_lines() {
  local f="$1" rel="$2" out=""
  if command -v jq >/dev/null 2>&1; then
    out="$(jq -r --arg f "$rel" '
      [(.dependencies // {}) + (.devDependencies // {}) + (.peerDependencies // {})
        | to_entries[] | [.key, (.value | tostring), $f]] | .[] | @tsv' "$f" 2>/dev/null)" || out=""
    if [ -n "$out" ]; then
      printf '%s\n' "$out"
      return 0
    fi
  fi
  # No jq (or jq could not read the file): every "key": "value" pair in the
  # file, so a key repeated outside the dependency sections may be picked first.
  grep -oE '"[^"]+"[[:space:]]*:[[:space:]]*"[^"]*"' "$f" 2>/dev/null \
    | awk -F'"' -v f="$rel" 'NF >= 4 { print $2 "\t" $4 "\t" f }'
  return 0
}

build_dep_index() {
  DEP_INDEX=""
  local f
  if [ -f "$ROOT/package.json" ]; then
    DEP_INDEX="${DEP_INDEX}$(dep_index_lines "$ROOT/package.json" "package.json")"$'\n'
  fi
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    DEP_INDEX="${DEP_INDEX}$(dep_index_lines "$f" "${f#"$ROOT"/}")"$'\n'
  done < <(find "$ROOT" -mindepth 2 -maxdepth 5 -type f -name package.json \
            -not -path '*/node_modules/*' -not -path '*/dist/*' -not -path '*/.git/*' 2>/dev/null || true)
  DEP_INDEX_READY=1
}

# find_dep <exact package name>  -> "name TAB version TAB path" of the first match, else empty
# find_dep_like <name prefix>    -> same, for the first dependency whose name
#   starts with the prefix. Needed for tooling published under other names,
#   e.g. "@vue/language" -> "@vue/language-core", "@volar/" -> "@volar/language-core".
find_dep() {
  [ "$DEP_INDEX_READY" -eq 1 ] || build_dep_index
  printf '%s' "$DEP_INDEX" | awk -F '\t' -v k="$1" '$1 == k { print; exit }'
}

find_dep_like() {
  [ "$DEP_INDEX_READY" -eq 1 ] || build_dep_index
  printf '%s' "$DEP_INDEX" | awk -F '\t' -v k="$1" 'index($1, k) == 1 { print; exit }'
}

# split_hit "name TAB version TAB path" -> sets NAME / VER / WHERE
split_hit() {
  NAME="$(printf '%s' "$1" | cut -f1)"
  VER="$(printf '%s' "$1" | cut -f2)"
  WHERE="$(printf '%s' "$1" | cut -f3)"
}

# ci <word> -> case-insensitive regular expression for a word: ci es5 -> [eE][sS]5
ci() {
  local ch i out=""
  for ((i = 0; i < ${#1}; i++)); do
    ch="${1:i:1}"
    case "$ch" in
      [a-z]) out="${out}[${ch}$(printf '%s' "$ch" | tr 'a-z' 'A-Z')]" ;;
      [A-Z]) out="${out}[$(printf '%s' "$ch" | tr 'A-Z' 'a-z')${ch}]" ;;
      *) out="${out}${ch}" ;;
    esac
  done
  printf '%s' "$out"
}

report_found() {
  # report_found <pkg> <version> <guidance> [where]
  # "where" is the manifest the dependency was found in; shown when it is not
  # the root package.json.
  local where="${4:-}"
  [ "$where" = "package.json" ] && where=""
  printf '  [FOUND] %-30s -> %s\n' "$1@${2:-?}${where:+ (in $where)}" "$3"
  inc_breakers
}

report_none() {
  printf '  [none]\n'
}

report_info() {
  # report_info <label> <guidance>   (informational — does not count as a breaker)
  printf '  [INFO]  %-30s -> %s\n' "$1" "$2"
}

# --- Installed compiler (context only; never changes the findings) ------------
# Prints the version of the compiler `tsc` starts for THIS project, else empty:
# the project-local node_modules/.bin/tsc first, then the one on PATH, then npx.
installed_tsc_version() {
  local v=""
  if [ -x "$ROOT/node_modules/.bin/tsc" ]; then
    v="$("$ROOT/node_modules/.bin/tsc" --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | sed -n '1p' || true)"
  fi
  if [ -z "$v" ] && command -v tsc >/dev/null 2>&1; then
    v="$(tsc --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | sed -n '1p' || true)"
  fi
  if [ -z "$v" ] && command -v npx >/dev/null 2>&1; then
    v="$(cd "$ROOT" 2>/dev/null && npx --no-install tsc --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | sed -n '1p' || true)"
  fi
  printf '%s' "${v:-}"
}

# --- Category 1: Compiler-API-dependent tools --------------------------------
audit_compiler_api_tools() {
  echo "Compiler-API-dependent tools (break under TS 7.0; on TS 7.1 each needs a release ported to the new API):"
  local found=0
  local -a pkgs=(
    "ts-morph"
    "ts-node"
    "ts-jest"
    "ts-loader"
    "ts-patch"
    "ttypescript"
    "typia"
    "typescript-eslint"
  )
  local -a guides=(
    "keep the @typescript/typescript6 alias until ts-morph's release notes mention the 7.1 API; see references/ecosystem-compatibility.md"
    "replace with tsx (esbuild-based); see references/ecosystem-compatibility.md"
    "pin to @typescript/typescript6 alias or migrate to vitest; see references/ecosystem-compatibility.md"
    "use fork-ts-checker-webpack-plugin with TS 6 alias; see references/ecosystem-compatibility.md"
    "no transformer API is announced for TS 7 — migrate to Oxc/SWC or keep the TS 6 alias; see references/ecosystem-compatibility.md"
    "unmaintained; no transformer API is announced for TS 7 — migrate to Oxc/SWC or keep the TS 6 alias; see references/ecosystem-compatibility.md"
    "keep the @typescript/typescript6 alias until typia's release notes mention the 7.1 API; see references/ecosystem-compatibility.md"
    "keep the @typescript/typescript6 alias until typescript-eslint's release notes mention the 7.1 API; see references/ecosystem-compatibility.md"
  )
  local i pkg guidance hit
  for i in "${!pkgs[@]}"; do
    pkg="${pkgs[$i]}"
    guidance="${guides[$i]}"
    hit="$(find_dep "$pkg")"
    if [ -n "$hit" ]; then
      split_hit "$hit"
      report_found "$NAME" "$VER" "$guidance" "$WHERE"
      found=1
    fi
  done
  [ "$found" -eq 0 ] && report_none
  echo ""
}

# --- Category 2: Embedded-language tools -------------------------------------
audit_embedded_language_tools() {
  echo "Embedded-language tools (TS 7.0: stay on TS 6 - TS 7.1: content mappers exist, all pre-1.0):"
  local found=0 cfg hit spec i
  # "prefix|<name prefix>" matches any dependency name that starts with it;
  # "exact|<name>" matches one package name only (so `astro` does not match `astro-icon`).
  local -a specs=(
    "prefix|@vue/language"
    "exact|vue-tsc"
    "prefix|@volar/"
    "exact|svelte-check"
    "exact|astro"
    "prefix|@mdx-js/"
  )
  local -a guides=(
    "Vue language tooling — TS 7.0: pin to @typescript/typescript6 alias; TS 7.1: optional @vue/content-mapper (alpha)"
    "Vue type-checker — TS 7.0: pin to @typescript/typescript6 alias; TS 7.1: optional @vue/content-mapper (alpha)"
    "Volar-based tooling — TS 7.0: pin to @typescript/typescript6 alias; TS 7.1: check whether a content mapper exists for this framework"
    "Svelte type-checker — TS 7.0: pin to @typescript/typescript6 alias; TS 7.1: optional @sveltejs/ts-content-mapper"
    "Astro — TS 7.0: pin to @typescript/typescript6 alias; TS 7.1: optional @astrojs/ts-content-mapper"
    "MDX tooling — TS 7.0: pin to @typescript/typescript6 alias; TS 7.1: optional @mdx-js/content-mapper"
  )
  for i in "${!specs[@]}"; do
    spec="${specs[$i]}"
    case "$spec" in
      exact\|*) hit="$(find_dep "${spec#exact|}")" ;;
      prefix\|*) hit="$(find_dep_like "${spec#prefix|}")" ;;
    esac
    if [ -n "$hit" ]; then
      split_hit "$hit"
      report_found "$NAME" "$VER" "${guides[$i]}" "$WHERE"
      found=1
    fi
  done
  [ "$found" -eq 0 ] && report_none
  echo ""

  # TS 7.1: content mappers (informational — an opt-in choice, not a breaker).
  local info_found=0 pkg
  echo "Content mappers (TS 7.1 — opt-in, early-stage; informational):"
  local -a mappers=(
    "@vue/content-mapper"
    "@sveltejs/ts-content-mapper"
    "@astrojs/ts-content-mapper"
    "@mdx-js/content-mapper"
    "ember-content-mapper"
    "css-modules-content-mapper"
  )
  for pkg in "${mappers[@]}"; do
    hit="$(find_dep "$pkg")"
    if [ -n "$hit" ]; then
      split_hit "$hit"
      [ "$WHERE" = "package.json" ] && WHERE=""
      report_info "$NAME@$VER${WHERE:+ (in $WHERE)}" \
        "mapper installed — CI must pass --runExternalCode (mappers are ignored without it); packages were pre-1.0 on 2026-12-18; a mapper that declares outputExtensions makes rewriteRelativeImportExtensions mandatory (references/ts7-1-release.md §8.5)"
      info_found=1
    fi
  done
  while IFS= read -r cfg; do
    [ -z "$cfg" ] && continue
    if grep -q '"contentMappers"' "$cfg" 2>/dev/null; then
      report_info "contentMappers" \
        "registered in ${cfg#"$ROOT"/} — run tsc --runExternalCode, or imports of mapped files fail with TS2307"
      info_found=1
    fi
  done < <(find "$ROOT" -maxdepth 5 -type f -name 'tsconfig*.json' \
            -not -path '*/node_modules/*' -not -path '*/dist/*' -not -path '*/.git/*' 2>/dev/null || true)
  [ "$info_found" -eq 0 ] && report_none
  echo ""
}

# --- Category 3: Angular template type-checking ------------------------------
audit_angular() {
  echo "Angular template type-checking (use CLI/editor split — no TS 7.1 change announced):"
  local found=0 hit
  hit="$(find_dep "@angular/compiler-cli")"
  if [ -n "$hit" ]; then
    split_hit "$hit"
    report_found "$NAME" "$VER" \
      "Angular template type-checking consumes the old Compiler API — pin to @typescript/typescript6 alias" "$WHERE"
    found=1
  fi
  [ "$found" -eq 0 ] && report_none
  echo ""
}

# --- Category 4: Browser-based TS (WASM) -------------------------------------
audit_browser_ts() {
  echo "Browser-based TS (WASM — TS 7.0: likely breaks; TS 7.1: experimental @typescript/typescript-wasip1-wasm):"
  local found=0 pkg guidance hit i
  local -a pkgs=(
    "monaco-editor"
    "playground-elements"
  )
  local -a guides=(
    "Monaco bundles a WASM/JS TS — pin editor TS to @typescript/typescript6 alias (TS 7.1's wasip1 wasm package is experimental)"
    "playground-elements bundles TS in-browser — pin to @typescript/typescript6 alias (TS 7.1's wasip1 wasm package is experimental)"
  )
  for i in "${!pkgs[@]}"; do
    pkg="${pkgs[$i]}"
    guidance="${guides[$i]}"
    hit="$(find_dep "$pkg")"
    if [ -n "$hit" ]; then
      split_hit "$hit"
      report_found "$NAME" "$VER" "$guidance" "$WHERE"
      found=1
    fi
  done
  [ "$found" -eq 0 ] && report_none
  echo ""
}

# --- Category 5: Deprecated tsconfig options ---------------------------------
audit_tsconfig_options() {
  echo "Deprecated tsconfig options (HARD ERRORS in TS 7):"

  local -a configs=()
  local f
  while IFS= read -r f; do
    [ -n "$f" ] && configs+=("$f")
  done < <(find "$ROOT" -maxdepth 5 -type f \
            \( -name 'tsconfig*.json' -o -name 'jsconfig*.json' \) \
            -not -path '*/node_modules/*' \
            -not -path '*/dist/*' \
            -not -path '*/.git/*' 2>/dev/null)

  if [ "${#configs[@]}" -eq 0 ]; then
    echo "  (no tsconfig*.json found)"
    echo ""
    return
  fi

  # Patterns and guidance kept in PARALLEL arrays (not delimited by a char
  # that could collide with regex alternation like '|').
  # Option names are case-sensitive in tsconfig, but tsc accepts option VALUES
  # in any case ("ES5", "Node10"), so values are matched case-insensitively.
  local -a pats=(
    '"baseUrl"'
    "\"target\"[[:space:]]*:[[:space:]]*\"($(ci es3)|$(ci es5))\""
    "\"moduleResolution\"[[:space:]]*:[[:space:]]*\"($(ci node)|$(ci node10)|$(ci classic))\""
    "\"module\"[[:space:]]*:[[:space:]]*\"($(ci amd)|$(ci umd)|$(ci system)|$(ci systemjs)|$(ci none))\""
    '"esModuleInterop"[[:space:]]*:[[:space:]]*false'
    '"allowSyntheticDefaultImports"[[:space:]]*:[[:space:]]*false'
    '"alwaysStrict"[[:space:]]*:[[:space:]]*false'
    '"outFile"'
    '"downlevelIteration"'
    '"ignoreDeprecations"'
    '"noDefaultLib"'
  )
  local -a guides=(
    'inline into paths; see references/ts6-breaking-changes.md'
    'migrate to es2015+'
    'use "bundler" or "nodenext"'
    'use "esnext" or "nodenext"'
    'leave default true'
    'leave default true'
    'remove (strict is default)'
    'use a bundler instead'
    'use target es2015+'
    'escape hatch — has no effect in TS 7'
    'removed in TS 7 — control the default libraries with "lib" instead'
  )

  local any_found=0 cfg rel cfg_found pat guidance line hitstr i
  for cfg in "${configs[@]}"; do
    rel="${cfg#$ROOT/}"
    rel="${rel:-$cfg}"
    printf '  %s:\n' "$rel"
    cfg_found=0
    for i in "${!pats[@]}"; do
      pat="${pats[$i]}"
      guidance="${guides[$i]}"
      while IFS= read -r line; do
        [ -z "$line" ] && continue
        hitstr="$(printf '%s' "$line" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')"
        printf '    [FOUND] %-32s -> %s\n' "$hitstr" "$guidance"
        inc_breakers
        cfg_found=1
        any_found=1
      done < <(grep -nE "$pat" "$cfg" 2>/dev/null | sed 's/^[0-9]*://')
    done
    [ "$cfg_found" -eq 0 ] && printf '    (clean)\n'
  done
  [ "$any_found" -eq 0 ] && echo "  (no deprecated options found)"
  echo ""
}

# --- Category 6: `module` keyword for namespaces -----------------------------
audit_module_keyword() {
  echo "Source-level concerns:"
  echo "  'module' keyword for namespaces (hard error in TS 7):"
  local f lnum content found=0
  while IFS= read -r f; do
    while IFS=: read -r lnum content; do
      [ -z "$content" ] && continue
      # Skip quoted ambient modules: declare module "..." / declare module '...'
      case "$content" in
        *'declare module "'*|*'declare module '"'"*) continue ;;
      esac
      printf '    [FOUND] %s:%s %s   -> use the `namespace` keyword\n' \
        "${f#$ROOT/}" "$lnum" "$(printf '%s' "$content" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')"
      inc_breakers
      found=1
    done < <(grep -nE '(^|[^a-zA-Z._])module[[:space:]]+[A-Z][A-Za-z0-9_]*[[:space:]]*\{' "$f" 2>/dev/null)
  done < <(find "$ROOT" -type f \( -name '*.ts' -o -name '*.tsx' -o -name '*.d.ts' \) \
            -not -path '*/node_modules/*' \
            -not -path '*/dist/*' \
            -not -path '*/.git/*' 2>/dev/null)
  [ "$found" -eq 0 ] && echo "    [none]"
}

# --- Category 7: `assert` keyword on imports --------------------------------
audit_assert_imports() {
  echo "  'assert' keyword on imports (deprecated -> removed):"
  local f lnum content found=0
  while IFS= read -r f; do
    while IFS=: read -r lnum content; do
      [ -z "$content" ] && continue
      printf '    [FOUND] %s:%s %s   -> use the `with` keyword (import attributes)\n' \
        "${f#$ROOT/}" "$lnum" "$(printf '%s' "$content" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')"
      inc_breakers
      found=1
    done < <(grep -nE 'import.*assert[[:space:]]*\{' "$f" 2>/dev/null)
  done < <(find "$ROOT" -type f \( -name '*.ts' -o -name '*.tsx' -o -name '*.js' -o -name '*.jsx' \) \
            -not -path '*/node_modules/*' \
            -not -path '*/dist/*' \
            -not -path '*/.git/*' 2>/dev/null)
  [ "$found" -eq 0 ] && echo "    [none]"
  echo ""
}

# --- Main --------------------------------------------------------------------
echo "TS 7 Breaker Audit Report"
echo "========================="
echo "Project root: $ROOT"
TSC_VER="$(installed_tsc_version)"
echo "Installed tsc: ${TSC_VER:-(not detected)}"
case "$TSC_VER" in
  7.0.*) echo "               TS 7.0 has no programmatic API; embedded-language files need TS 6." ;;
  7.*)   echo "               TS 7.1+ has the new API (tools need ported releases) and content mappers (pre-1.0 packages)." ;;
esac
echo ""
audit_compiler_api_tools
audit_embedded_language_tools
audit_angular
audit_browser_ts
audit_tsconfig_options
audit_module_keyword
audit_assert_imports

echo "Summary: $BREAKER_COUNT breaker(s) detected."
echo "See references/ecosystem-compatibility.md and references/ts6-breaking-changes.md for fixes,"
echo "and references/ts7-1-release.md for what TS 7.1 changes."

exit 0
