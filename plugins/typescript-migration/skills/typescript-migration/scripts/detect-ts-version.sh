#!/bin/bash

# detect-ts-version.sh — Detect the installed TypeScript version
#
# Purpose: Read package.json + node_modules + `tsc --version` to report the
#          installed TypeScript version, any @typescript/* aliases, and classify
#          the project as TS 5.x / 6.x / 7.0.x / 7.1.x. Also warns when the `tsc`
#          command belongs to a different TypeScript than package.json suggests
#          (this happens with npm when TS 7 and @typescript/typescript6 are
#          installed without aliases, or under a name that sorts after
#          `@typescript/old`, e.g. `ts7`).
#
# Read-only: this script never modifies files or installs anything. It reads
#            package.json and node_modules, and invokes `tsc --version`
#            (which writes nothing).
#
# Usage: ./detect-ts-version.sh [path]
#   path  Optional starting directory to search from (defaults to cwd).
#
# Exit codes:
#   0  report produced (even if TS is not declared / not installed)
#   1  no package.json found at or above the starting directory
#
# The only external mutation permitted by the typescript-migration skill is the
# official ts5to6 codemod, invoked separately with explicit user approval.
set -e

START_DIR="${1:-$PWD}"

# --- Find nearest package.json (walk up from START_DIR) -----------------------
find_package_json() {
  local dir
  dir="$(cd "$1" 2>/dev/null && pwd)" || dir="$1"
  while [ "$dir" != "/" ] && [ -n "$dir" ]; do
    if [ -f "$dir/package.json" ]; then
      printf '%s\n' "$dir/package.json"
      return 0
    fi
    dir="$(dirname "$dir")"
  done
  return 1
}

if ! PKG_JSON="$(find_package_json "$START_DIR")"; then
  echo "Error: no package.json found at or above: $START_DIR" >&2
  echo "Usage: $0 [path]" >&2
  exit 1
fi

PROJECT_ROOT="$(dirname "$PKG_JSON")"

# --- JSON helper: prefer jq, fall back to grep+sed ---------------------------
# get_dep <file> <section> <key>
#   e.g. get_dep pkg.json dependencies typescript
#   e.g. get_dep pkg.json devDependencies @typescript/native
get_dep() {
  local file="$1" section="$2" key="$3" result
  if command -v jq >/dev/null 2>&1; then
    result="$(jq -r --arg k "$key" ".${section}[\$k] // empty" "$file" 2>/dev/null)" || result=""
    printf '%s' "$result"
    return 0
  fi
  # Fallback: whole-file grep for the key (may match outside the section).
  grep -o "\"$key\"[[:space:]]*:[[:space:]]*\"[^\"]*\"" "$file" 2>/dev/null \
    | head -n1 \
    | sed -n "s/.*:[[:space:]]*\"\([^\"]*\)\".*/\1/p"
  return 0
}

# Read the top-level "version" field from a package.json.
get_version_field() {
  local file="$1" result
  if command -v jq >/dev/null 2>&1; then
    result="$(jq -r '.version // empty' "$file" 2>/dev/null)" || result=""
    printf '%s' "$result"
    return 0
  fi
  grep -o '"version"[[:space:]]*:[[:space:]]*"[^"]*"' "$file" 2>/dev/null \
    | head -n1 \
    | sed -n 's/.*:[[:space:]]*"\([^"]*\)".*/\1/p'
  return 0
}

# Read the "name" field from a package.json. It differs from the folder name for
# npm aliases: under the side-by-side pattern, node_modules/typescript is really
# @typescript/typescript6.
get_name_field() {
  local file="$1" result
  if command -v jq >/dev/null 2>&1; then
    result="$(jq -r '.name // empty' "$file" 2>/dev/null)" || result=""
    printf '%s' "$result"
    return 0
  fi
  grep -o '"name"[[:space:]]*:[[:space:]]*"[^"]*"' "$file" 2>/dev/null \
    | head -n1 \
    | sed -n 's/.*:[[:space:]]*"\([^"]*\)".*/\1/p'
  return 0
}

# First version number inside a string such as "npm:typescript@^7.1.2" or
# "Version 7.1.2" -> "7.1.2". Prints nothing when there is none.
version_of() {
  local raw="$1"
  case "$raw" in
    *@*) raw="${raw##*@}" ;;
  esac
  printf '%s' "$raw" | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | sed -n '1p' || true
}

major_of() { printf '%s' "${1%%.*}"; }

minor_of() {
  local rest="${1#*.}"
  printf '%s' "${rest%%.*}"
}

# --- Collect inputs -----------------------------------------------------------
DEP_TS="$(get_dep "$PKG_JSON" dependencies typescript)"
DEV_TS="$(get_dep "$PKG_JSON" devDependencies typescript)"

ALIAS_NATIVE="$(get_dep "$PKG_JSON" dependencies @typescript/native)"
DEV_ALIAS_NATIVE="$(get_dep "$PKG_JSON" devDependencies @typescript/native)"
ALIAS_TS6="$(get_dep "$PKG_JSON" dependencies @typescript/typescript6)"
DEV_ALIAS_TS6="$(get_dep "$PKG_JSON" devDependencies @typescript/typescript6)"
ALIAS_PREVIEW="$(get_dep "$PKG_JSON" dependencies @typescript/native-preview)"
DEV_ALIAS_PREVIEW="$(get_dep "$PKG_JSON" devDependencies @typescript/native-preview)"

TS_PKG_FILE="$PROJECT_ROOT/node_modules/typescript/package.json"
NATIVE_PKG_FILE="$PROJECT_ROOT/node_modules/@typescript/native/package.json"

INSTALLED="(not installed)"
INSTALLED_NAME=""
INSTALLED_VER=""
if [ -f "$TS_PKG_FILE" ]; then
  INSTALLED_NAME="$(get_name_field "$TS_PKG_FILE")"
  INSTALLED_VER="$(get_version_field "$TS_PKG_FILE")"
  if [ -n "$INSTALLED_VER" ]; then
    INSTALLED="${INSTALLED_NAME:-typescript}@${INSTALLED_VER}"
  fi
fi

NATIVE_VER=""
NATIVE_INSTALLED="(not installed)"
if [ -f "$NATIVE_PKG_FILE" ]; then
  NATIVE_VER="$(get_version_field "$NATIVE_PKG_FILE")"
  if [ -n "$NATIVE_VER" ]; then
    NATIVE_INSTALLED="$NATIVE_VER"
  fi
fi

# --- Which compiler does `tsc` run? (project-local first) ---------------------
resolve_tsc_version() {
  local out=""
  if [ -x "$PROJECT_ROOT/node_modules/.bin/tsc" ]; then
    out="$("$PROJECT_ROOT/node_modules/.bin/tsc" --version 2>/dev/null | head -n1 | tr -d '\r')" || out=""
  fi
  if [ -z "$out" ] && command -v tsc >/dev/null 2>&1; then
    out="$(tsc --version 2>/dev/null | head -n1 | tr -d '\r')" || out=""
  fi
  if [ -z "$out" ] && command -v npx >/dev/null 2>&1; then
    out="$(npx --no-install tsc --version 2>/dev/null | head -n1 | tr -d '\r')" || out=""
  fi
  printf '%s' "$out"
}

TSC_BIN="$(resolve_tsc_version)"
if [ -z "$TSC_BIN" ]; then
  TSC_BIN="(not available)"
fi
TSC_VER="$(version_of "$TSC_BIN")"

# --- Display helper ----------------------------------------------------------
# display_alias <dep-value> <dev-value>
display_alias() {
  local dep="$1" dev="$2"
  if [ -n "$dep" ] && [ -n "$dev" ]; then
    printf '%s (also devDep: %s)' "$dep" "$dev"
  elif [ -n "$dep" ]; then
    printf '%s' "$dep"
  elif [ -n "$dev" ]; then
    printf '%s (devDep)' "$dev"
  else
    printf '(none)'
  fi
}

# --- Classification -----------------------------------------------------------
# Resolve the version the project's `tsc` really runs, then fall back to what is
# installed or declared. node_modules/typescript is only used when it really is
# the `typescript` package — under the side-by-side pattern it is the TS 6 compat
# package, which provides the old API and `tsc6`, not the `tsc` compiler.
CLASS_RAW=""
CLASS_SOURCE=""
resolve_class_version() {
  if [ -n "$TSC_VER" ]; then
    CLASS_RAW="$TSC_VER"
    CLASS_SOURCE="the tsc command"
    return 0
  fi
  if [ -n "$NATIVE_VER" ]; then
    CLASS_RAW="$NATIVE_VER"
    CLASS_SOURCE="@typescript/native (installed)"
    return 0
  fi
  if [ "$INSTALLED_NAME" = "typescript" ] && [ -n "$INSTALLED_VER" ]; then
    CLASS_RAW="$INSTALLED_VER"
    CLASS_SOURCE="node_modules/typescript"
    return 0
  fi
  local declared="$DEP_TS"
  if [ -z "$declared" ]; then
    declared="$DEV_TS"
  fi
  if [ -n "$ALIAS_NATIVE$DEV_ALIAS_NATIVE" ]; then
    declared="$ALIAS_NATIVE$DEV_ALIAS_NATIVE"
  fi
  CLASS_RAW="$(version_of "$declared")"
  CLASS_SOURCE="package.json (declared)"
}

classify() {
  if [ -z "$CLASS_RAW" ]; then
    printf 'unknown'
    return 0
  fi
  local major minor
  major="$(major_of "$CLASS_RAW")"
  minor="$(minor_of "$CLASS_RAW")"
  case "$major" in
    5) printf 'TS 5.x (migrate to 6 first)' ;;
    6) printf 'TS 6.x (eligible for TS 7)' ;;
    7)
      case "$minor" in
        0) printf 'TS 7.0.x (native Go port; no programmatic API)' ;;
        *) printf 'TS 7.%s.x (native Go port; has the modular API and content mappers)' "$minor" ;;
      esac
      ;;
    *) printf 'unknown' ;;
  esac
}

resolve_class_version
CLASS="$(classify)"

# --- Warnings: package.json vs. the compiler `tsc` really runs -----------------
WARNINGS=""
add_warning() {
  WARNINGS="${WARNINGS}  WARNING: $1"$'\n'
}

if [ -n "$TSC_VER" ] && [ "$INSTALLED_NAME" = "typescript" ] && [ -n "$INSTALLED_VER" ]; then
  if [ "$(major_of "$TSC_VER")" != "$(major_of "$INSTALLED_VER")" ]; then
    add_warning "the tsc command runs TypeScript $TSC_VER, but node_modules/typescript is $INSTALLED_VER. With npm this happens when TS 7 and @typescript/typescript6 are installed without the \`@typescript/native\` alias — see references/ecosystem-compatibility.md."
  fi
fi

if [ -n "$TSC_VER" ] && [ "$(major_of "$TSC_VER")" = "6" ]; then
  if [ -n "$ALIAS_NATIVE$DEV_ALIAS_NATIVE$NATIVE_VER" ]; then
    add_warning "TypeScript 7 is present, but the tsc command still runs $TSC_VER. Keep the alias name exactly \`@typescript/native\` — with npm most other names give \`tsc\` to TypeScript 6 (the name has to sort ahead of \`@typescript/old\`). Then confirm with: npx tsc --version"
  fi
fi

# `typescript` mapped to the TS 6 compat package while no TS 7 `tsc` is in reach.
if [ -z "$ALIAS_NATIVE$DEV_ALIAS_NATIVE$NATIVE_VER" ]; then
  case "$DEP_TS$DEV_TS" in
    *typescript6*)
      if [ -z "$TSC_VER" ] || [ "$(major_of "$TSC_VER")" = "6" ]; then
        add_warning "package.json maps \`typescript\` to the TS 6 compat package and the tsc command runs ${TSC_VER:-no compiler}. If TypeScript 7 was intended, install it under the alias \`@typescript/native\` — with npm most other alias names give \`tsc\` to TypeScript 6. Then confirm with: npx tsc --version"
      fi
      ;;
  esac
fi

# --- Output -------------------------------------------------------------------
echo "TypeScript Version Detection Report"
echo "===================================="
echo "Project root: $PROJECT_ROOT"
echo ""
echo "Declared in package.json:"
printf '  dependencies.typescript:    %s\n' "${DEP_TS:-(not declared)}"
printf '  devDependencies.typescript: %s\n' "${DEV_TS:-(not declared)}"
echo ""
echo "Aliases detected:"
printf '  @typescript/native:          %s\n' "$(display_alias "$ALIAS_NATIVE" "$DEV_ALIAS_NATIVE")"
printf '  @typescript/typescript6:     %s\n' "$(display_alias "$ALIAS_TS6" "$DEV_ALIAS_TS6")"
printf '  @typescript/native-preview:  %s\n' "$(display_alias "$ALIAS_PREVIEW" "$DEV_ALIAS_PREVIEW")"
echo ""
printf 'Installed (node_modules/typescript): %s' "$INSTALLED"
if [ -n "$INSTALLED_NAME" ] && [ "$INSTALLED_NAME" != "typescript" ]; then
  printf '   (alias target: provides the TS 6 API and tsc6 — not the tsc compiler)'
fi
echo ""
printf 'Installed (@typescript/native):      %s\n' "$NATIVE_INSTALLED"
printf 'tsc command:               %s\n' "$TSC_BIN"
printf 'Classification:            %s   (from %s)\n' "$CLASS" "$CLASS_SOURCE"
if [ -z "$TSC_VER" ]; then
  echo ""
  echo "Note: the tsc command could not be run here, so it is unconfirmed which compiler \`tsc\` starts."
  echo "      Run \`npx tsc --version\` inside the project to confirm."
fi
if [ -n "$WARNINGS" ]; then
  echo ""
  echo "Warnings:"
  printf '%s' "$WARNINGS"
fi

exit 0
