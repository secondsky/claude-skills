#!/usr/bin/env bash
set -euo pipefail

# Deterministic post-upgrade git diff auditor.
# Checks protected config paths, manifest-vs-lockfile churn ratio,
# and newly introduced install/lifecycle scripts.

BASE_REF="HEAD"
MAX_CHURN_RATIO="50"
ALLOW_SCRIPTS="false"
ALLOW_PATHS=()

usage() {
  cat <<'EOF'
Usage: verify-upgrade-diff.sh [OPTIONS]

Audits a git diff after a dependency upgrade for 3 security invariants:
  1. Protected agent & CI config guard (fails closed unless --allow-path)
  2. Manifest vs. lockfile churn ratio warning (> --max-churn-ratio)
  3. Newly introduced install/lifecycle scripts in manifests/lockfiles

Options:
  --base <ref>              Git diff base/range (default: HEAD; e.g. origin/main...HEAD)
  --allow-path <pattern>    Allowlist pattern for protected paths (repeatable, glob or substring)
  --max-churn-ratio <int>   Max lockfile-to-manifest line ratio before warning (default: 50)
  --allow-scripts           Do not fail on newly introduced lifecycle scripts
  -h, --help                Show this help message and exit
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --base)
      if [[ $# -lt 2 ]]; then
        printf 'Error: --base requires a git ref or range.\n' >&2
        exit 2
      fi
      BASE_REF="$2"
      shift 2
      ;;
    --allow-path)
      if [[ $# -lt 2 ]]; then
        printf 'Error: --allow-path requires a pattern.\n' >&2
        exit 2
      fi
      ALLOW_PATHS+=("$2")
      shift 2
      ;;
    --max-churn-ratio)
      if [[ $# -lt 2 ]]; then
        printf 'Error: --max-churn-ratio requires an integer.\n' >&2
        exit 2
      fi
      MAX_CHURN_RATIO="$2"
      shift 2
      ;;
    --allow-scripts)
      ALLOW_SCRIPTS="true"
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      printf 'Error: Unknown option: %s\n' "$1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

if ! [[ "${MAX_CHURN_RATIO}" =~ ^[0-9]+$ ]] || [[ "${MAX_CHURN_RATIO}" -lt 1 ]]; then
  printf 'Error: --max-churn-ratio must be a positive integer (got "%s").\n' "${MAX_CHURN_RATIO}" >&2
  exit 2
fi

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  printf 'Error: Must be run inside a git repository.\n' >&2
  exit 2
fi

ALLOW_PATHS_STR=""
if [[ ${#ALLOW_PATHS[@]} -gt 0 ]]; then
  ALLOW_PATHS_STR="$(printf '%s\n' "${ALLOW_PATHS[@]}")"
fi

python3 -I - "${BASE_REF}" "${MAX_CHURN_RATIO}" "${ALLOW_SCRIPTS}" "${ALLOW_PATHS_STR}" <<'PYEOF'
import fnmatch
import re
import subprocess
import sys
from pathlib import Path

base_ref = sys.argv[1]
max_churn_ratio = int(sys.argv[2])
allow_scripts = sys.argv[3] == "true"
allow_patterns = [p for p in sys.argv[4].splitlines() if p]

PROTECTED_PREFIXES = (
    ".claude/",
    ".augment/",
    ".cursor/",
    ".github/workflows/",
    ".azuredevops/",
    ".git/hooks/",
)
PROTECTED_EXACT_OR_BASENAME = {
    ".cursorrules",
    "CLAUDE.md",
    ".vscode/tasks.json",
}

MANIFEST_NAMES = {
    "package.json",
    "pyproject.toml",
    "Directory.Packages.props",
    "Cargo.toml",
    "go.mod",
    "pom.xml",
}
LOCKFILE_NAMES = {
    "package-lock.json",
    "pnpm-lock.yaml",
    "yarn.lock",
    "bun.lock",
    "bun.lockb",
    "uv.lock",
    "packages.lock.json",
    "Cargo.lock",
    "go.sum",
    "gradle.lockfile",
}

SCRIPT_RE = re.compile(
    r"""(["']?(preinstall|install|postinstall|prepare|prepublish)["']?\s*[:=]|binding\.gyp|hasInstallScript\s*:\s*true)""",
    re.IGNORECASE,
)


def run_git(args):
    proc = subprocess.run(["git", *args], capture_output=True, text=True)
    if proc.returncode != 0:
        print(f"Error running git {' '.join(args)}: {proc.stderr.strip()}", file=sys.stderr)
        sys.exit(2)
    return proc.stdout


def is_protected(rel_path: str) -> bool:
    norm = rel_path.lstrip("./")
    if norm in PROTECTED_EXACT_OR_BASENAME or Path(norm).name in {".cursorrules", "CLAUDE.md"}:
        return True
    if any(norm.startswith(pref) or f"/{pref}" in f"/{norm}" for pref in PROTECTED_PREFIXES):
        return True
    return False


def is_allowlisted(rel_path: str) -> bool:
    for pat in allow_patterns:
        if fnmatch.fnmatch(rel_path, pat) or pat in rel_path:
            return True
    return False


def is_manifest(rel_path: str) -> bool:
    name = Path(rel_path).name
    return name in MANIFEST_NAMES or name.startswith("build.gradle")


def is_lockfile(rel_path: str) -> bool:
    return Path(rel_path).name in LOCKFILE_NAMES


numstat_out = run_git(["diff", "--numstat", base_ref])
if not numstat_out.strip():
    print(f"verify-upgrade-diff: empty diff against '{base_ref}' (0 files changed). OK.")
    sys.exit(0)

changed_files = []
manifest_lines = 0
lockfile_lines = 0
protected_violations = []

for line in numstat_out.splitlines():
    parts = line.split("\t", 2)
    if len(parts) != 3:
        continue
    added_s, deleted_s, rel_path = parts
    changed_files.append(rel_path)

    added = 0 if added_s == "-" else int(added_s)
    deleted = 0 if deleted_s == "-" else int(deleted_s)
    total = added + deleted

    if is_protected(rel_path) and not is_allowlisted(rel_path):
        protected_violations.append(rel_path)
    if is_manifest(rel_path):
        manifest_lines += total
    if is_lockfile(rel_path):
        lockfile_lines += total

# Check newly introduced install/lifecycle scripts in diffed manifests & lockfiles
dep_files = [f for f in changed_files if is_manifest(f) or is_lockfile(f)]
script_findings = []

if dep_files:
    diff_out = run_git(["diff", "-U0", base_ref, "--", *dep_files])
    current_file = None
    for raw_line in diff_out.splitlines():
        if raw_line.startswith("+++ b/"):
            current_file = raw_line[6:]
        elif raw_line.startswith("+") and not raw_line.startswith("+++"):
            content = raw_line[1:]
            m = SCRIPT_RE.search(content)
            if m and current_file:
                script_findings.append((current_file, m.group(0).strip(), content.strip()[:140]))

print(f"verify-upgrade-diff: audited {len(changed_files)} changed file(s) against '{base_ref}'.")
print(f"  Manifest lines changed: {manifest_lines}")
print(f"  Lockfile lines changed: {lockfile_lines}")

churn_warning = False
if lockfile_lines > 0:
    if manifest_lines == 0:
        print(
            f"WARNING: Lockfile churn ({lockfile_lines} line(s)) with 0 direct manifest lines changed.",
            file=sys.stderr,
        )
        churn_warning = True
    else:
        ratio = lockfile_lines / manifest_lines
        print(f"  Churn ratio (lockfile/manifest): {ratio:.1f}x (threshold: {max_churn_ratio}x)")
        if ratio > max_churn_ratio:
            print(
                f"WARNING: High lockfile-to-manifest churn ratio ({ratio:.1f}x > {max_churn_ratio}x). Review transitive rewrites carefully.",
                file=sys.stderr,
            )
            churn_warning = True

failed = False

if protected_violations:
    failed = True
    print("CRITICAL: Protected agent or CI configuration files modified without --allow-path:", file=sys.stderr)
    for pv in protected_violations:
        print(f"  - {pv}", file=sys.stderr)

if script_findings:
    level = "WARNING" if allow_scripts else "CRITICAL"
    if not allow_scripts:
        failed = True
    print(f"{level}: Newly introduced install/lifecycle script indicators detected:", file=sys.stderr)
    for fpath, token, preview in script_findings:
        print(f"  - {fpath} [{token}]: {preview}", file=sys.stderr)

if failed:
    sys.exit(1)

status_note = "with warnings" if (churn_warning or script_findings) else "clean"
print(f"verify-upgrade-diff: PASSED ({status_note}).")
PYEOF
