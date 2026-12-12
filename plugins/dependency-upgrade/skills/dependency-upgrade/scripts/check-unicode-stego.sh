#!/usr/bin/env bash
set -euo pipefail

# Deterministic scanner for invisible Unicode steganography, BiDi Trojan Source
# characters, and hidden HTML comment prompt-injection patterns.

MODE="paths"
DIFF_BASE=""
ALLOW_LEADING_BOM="false"
STRICT_NBSP="false"
PATHS=()

usage() {
  cat <<'EOF'
Usage: check-unicode-stego.sh [OPTIONS] [PATH...]

Scans files for hidden/invisible Unicode characters, BiDi Trojan Source
overrides, and suspicious prompt-injection HTML comments.

Options:
  --staged               Scan git-staged files (Added/Copied/Modified)
  --diff <base>          Scan files changed relative to <base> (e.g. origin/main)
  --allow-leading-bom    Ignore U+FEFF when it is the very first character of a file
  --strict-nbsp          Fail on U+00A0 (non-breaking space) instead of warning
  -h, --help             Show this help message and exit

If no PATH, --staged, or --diff is given, scans "." recursively.
Exits 0 when clean, 1 when violations are found.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --staged)
      MODE="staged"
      shift
      ;;
    --diff)
      if [[ $# -lt 2 ]]; then
        printf 'Error: --diff requires a base ref argument.\n' >&2
        exit 2
      fi
      MODE="diff"
      DIFF_BASE="$2"
      shift 2
      ;;
    --allow-leading-bom)
      ALLOW_LEADING_BOM="true"
      shift
      ;;
    --strict-nbsp)
      STRICT_NBSP="true"
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    -*)
      printf 'Error: Unknown option: %s\n' "$1" >&2
      usage >&2
      exit 2
      ;;
    *)
      PATHS+=("$1")
      shift
      ;;
  esac
done

FILE_LIST=()
if [[ "${MODE}" == "staged" ]]; then
  while IFS= read -r -d '' f; do
    FILE_LIST+=("${f}")
  done < <(git diff --cached --name-only --diff-filter=ACM -z)
elif [[ "${MODE}" == "diff" ]]; then
  while IFS= read -r -d '' f; do
    FILE_LIST+=("${f}")
  done < <(git diff --name-only --diff-filter=ACM -z "${DIFF_BASE}")
else
  if [[ ${#PATHS[@]} -eq 0 ]]; then
    PATHS=(".")
  fi
  FILE_LIST=("${PATHS[@]}")
fi

if [[ ${#FILE_LIST[@]} -eq 0 ]]; then
  printf 'check-unicode-stego: no files to scan (clean).\n'
  exit 0
fi

python3 -I - "${ALLOW_LEADING_BOM}" "${STRICT_NBSP}" "${FILE_LIST[@]}" <<'PYEOF'
import os
import re
import sys
from pathlib import Path

allow_leading_bom = sys.argv[1] == "true"
strict_nbsp = sys.argv[2] == "true"
inputs = sys.argv[3:]

SKIP_DIRS = {".git", "node_modules", "target", ".venv", "venv", "dist"}

INVISIBLE_CHARS = {
    "\u200b": ("U+200B", "ZERO WIDTH SPACE"),
    "\u200c": ("U+200C", "ZERO WIDTH NON-JOINER"),
    "\u200d": ("U+200D", "ZERO WIDTH JOINER"),
    "\u2060": ("U+2060", "WORD JOINER"),
    "\ufeff": ("U+FEFF", "ZERO WIDTH NO-BREAK SPACE / BOM"),
    "\u00ad": ("U+00AD", "SOFT HYPHEN"),
}

BIDI_CHARS = {
    "\u202a": ("U+202A", "LEFT-TO-RIGHT EMBEDDING"),
    "\u202b": ("U+202B", "RIGHT-TO-LEFT EMBEDDING"),
    "\u202c": ("U+202C", "POP DIRECTIONAL FORMATTING"),
    "\u202d": ("U+202D", "LEFT-TO-RIGHT OVERRIDE"),
    "\u202e": ("U+202E", "RIGHT-TO-LEFT OVERRIDE"),
    "\u2066": ("U+2066", "LEFT-TO-RIGHT ISOLATE"),
    "\u2067": ("U+2067", "RIGHT-TO-LEFT ISOLATE"),
    "\u2068": ("U+2068", "FIRST STRONG ISOLATE"),
    "\u2069": ("U+2069", "POP DIRECTIONAL ISOLATE"),
    "\u200e": ("U+200E", "LEFT-TO-RIGHT MARK"),
    "\u200f": ("U+200F", "RIGHT-TO-LEFT MARK"),
    "\u061c": ("U+061C", "ARABIC LETTER MARK"),
}

HTML_COMMENT_RE = re.compile(r"<!--(.*?)-->", re.DOTALL | re.IGNORECASE)
INJECTION_RE = re.compile(
    r"(ignore\s+(all\s+)?previous\s+instructions|"
    r"disregard\s+(all\s+)?previous|"
    r"system\s+prompt|"
    r"exfiltrat(e|ion)|"
    r"read\s+~/\.npmrc|"
    r"~/\.ssh|"
    r"curl\s+https?://|"
    r"wget\s+https?://|"
    r"append\s+it\s+to\s+the\s+pr)",
    re.IGNORECASE,
)


def is_binary_chunk(data: bytes) -> bool:
    if b"\x00" in data[:8192]:
        return True
    return False


def is_comment_scan_target(path: Path) -> bool:
    s = path.as_posix()
    name = path.name.lower()
    if any(seg in s for seg in ("/.claude/", "/.cursor/", "/.augment/")) or s.startswith((".claude/", ".cursor/", ".augment/")):
        return True
    if name in {".cursorrules", "claude.md", "agents.md", "package-lock.json", "pnpm-lock.yaml", "yarn.lock", "uv.lock", "cargo.lock"}:
        return True
    if name.startswith(("changelog", "history", "release")) or path.suffix.lower() in {".md", ".mdx", ".txt", ".rst"}:
        return True
    return False


def iter_files(targets):
    seen = set()
    for t in targets:
        p = Path(t)
        if p.is_file():
            rp = str(p)
            if rp not in seen:
                seen.add(rp)
                yield p
        elif p.is_dir():
            for root, dirs, files in os.walk(p):
                dirs[:] = sorted(d for d in dirs if d not in SKIP_DIRS)
                for fname in sorted(files):
                    fp = Path(root) / fname
                    rp = str(fp)
                    if rp not in seen:
                        seen.add(rp)
                        yield fp


violations = []
warnings = []
scanned_count = 0

for file_path in iter_files(inputs):
    try:
        raw = file_path.read_bytes()
    except OSError:
        continue
    if is_binary_chunk(raw):
        continue
    try:
        text = raw.decode("utf-8")
    except UnicodeDecodeError:
        continue

    scanned_count += 1
    lines = text.splitlines(keepends=True)
    char_offset = 0
    for line_idx, line in enumerate(lines, start=1):
        for col_idx, ch in enumerate(line, start=1):
            abs_offset = char_offset + (col_idx - 1)
            if ch == "\ufeff" and abs_offset == 0 and allow_leading_bom:
                continue
            if ch in INVISIBLE_CHARS:
                cp, desc = INVISIBLE_CHARS[ch]
                violations.append(f"{file_path}:{line_idx}:{col_idx}: [{cp}] invisible character ({desc})")
            elif ch in BIDI_CHARS:
                cp, desc = BIDI_CHARS[ch]
                violations.append(f"{file_path}:{line_idx}:{col_idx}: [{cp}] BiDi Trojan Source character ({desc})")
            elif ch == "\u00a0":
                msg = f"{file_path}:{line_idx}:{col_idx}: [U+00A0] non-breaking space (NO-BREAK SPACE)"
                if strict_nbsp:
                    violations.append(msg)
                else:
                    warnings.append(msg)
        char_offset += len(line)

    if is_comment_scan_target(file_path):
        for m in HTML_COMMENT_RE.finditer(text):
            body = m.group(1)
            inj = INJECTION_RE.search(body)
            if inj:
                prefix = text[: m.start()]
                line_idx = prefix.count("\n") + 1
                last_nl = prefix.rfind("\n")
                col_idx = (m.start() - last_nl) if last_nl != -1 else (m.start() + 1)
                snippet = " ".join(inj.group(0).split())
                violations.append(
                    f"{file_path}:{line_idx}:{col_idx}: [HTML-INJECTION] suspicious hidden HTML comment matching '{snippet}'"
                )

for w in warnings:
    print(f"WARNING: {w}", file=sys.stderr)

for v in violations:
    print(f"VIOLATION: {v}", file=sys.stderr)

if violations:
    print(
        f"check-unicode-stego: FAILED ({len(violations)} violation(s), {len(warnings)} warning(s) across {scanned_count} file(s)).",
        file=sys.stderr,
    )
    sys.exit(1)

print(f"check-unicode-stego: OK ({scanned_count} file(s) scanned, 0 violations, {len(warnings)} warning(s)).")
PYEOF
