#!/usr/bin/env bash
set -euo pipefail

# Read-only polyglot dependency & DevOps platform diagnostic helper.
# Never mutates project manifests or installs packages.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILL_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
TEMPLATES_DIR="${SKILL_DIR}/templates"

TARGET_DIR="."
FORMAT="markdown"
DETECT_ONLY="false"

usage() {
  cat <<'EOF'
Usage: generate-dependency-upgrades.sh [OPTIONS]

Read-only diagnostic helper that detects ecosystems, DevOps platforms,
and security posture in a repository, then recommends read-only audit
commands and matching security templates.

Options:
  --dir <path>           Target directory to inspect (default: .)
  --format <type>        Output format: markdown or json (default: markdown)
  --detect-only          Only output detected ecosystems, platforms, and posture
  -h, --help             Show this help message and exit
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dir)
      if [[ $# -lt 2 ]]; then
        printf 'Error: --dir requires a path argument.\n' >&2
        exit 2
      fi
      TARGET_DIR="$2"
      shift 2
      ;;
    --format)
      if [[ $# -lt 2 ]]; then
        printf 'Error: --format requires markdown or json.\n' >&2
        exit 2
      fi
      FORMAT="$2"
      shift 2
      ;;
    --detect-only)
      DETECT_ONLY="true"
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

if [[ "${FORMAT}" != "markdown" && "${FORMAT}" != "json" ]]; then
  printf 'Error: --format must be "markdown" or "json" (got "%s").\n' "${FORMAT}" >&2
  exit 2
fi

if [[ ! -d "${TARGET_DIR}" ]]; then
  printf 'Error: Target directory does not exist: %s\n' "${TARGET_DIR}" >&2
  exit 2
fi

TARGET_DIR="$(cd "${TARGET_DIR}" && pwd)"

python3 -I - "${TARGET_DIR}" "${TEMPLATES_DIR}" "${FORMAT}" "${DETECT_ONLY}" <<'PYEOF'
import json
import os
import sys
from pathlib import Path

target_dir = Path(sys.argv[1])
templates_dir = Path(sys.argv[2])
output_format = sys.argv[3]
detect_only = sys.argv[4] == "true"

SKIP_DIRS = {".git", "node_modules", "target", ".venv", "venv", "dist", "build", "__pycache__", "bin", "obj"}


def has_file(rel: str) -> bool:
    return (target_dir / rel).is_file()


def has_dir(rel: str) -> bool:
    return (target_dir / rel).is_dir()


def find_matching_files(suffixes=(), exact_names=(), max_depth=4):
    matches = []
    base_depth = len(target_dir.parts)
    for root, dirs, files in os.walk(target_dir):
        root_path = Path(root)
        depth = len(root_path.parts) - base_depth
        dirs[:] = [d for d in dirs if d not in SKIP_DIRS]
        if depth > max_depth:
            dirs[:] = []
            continue
        for fname in files:
            if fname in exact_names or any(fname.endswith(s) for s in suffixes):
                matches.append(str((root_path / fname).relative_to(target_dir)))
    return sorted(matches)


def read_text_safe(rel: str) -> str:
    p = target_dir / rel
    if not p.is_file():
        return ""
    try:
        return p.read_text(encoding="utf-8", errors="replace")
    except OSError:
        return ""


ecosystems = {}

# 1. JS/TS
js_files = [
    f for f in [
        "package.json", "bun.lock", "bun.lockb", "pnpm-lock.yaml",
        "package-lock.json", "yarn.lock", "deno.lock",
        ".npmrc", ".yarnrc.yml", "bunfig.toml", "pnpm-workspace.yaml",
    ] if has_file(f)
]
if js_files:
    pm = "npm"
    if has_file("pnpm-lock.yaml") or has_file("pnpm-workspace.yaml"):
        pm = "pnpm"
    elif has_file("bun.lock") or has_file("bun.lockb") or has_file("bunfig.toml"):
        pm = "bun"
    elif has_file("yarn.lock") or has_file(".yarnrc.yml"):
        pm = "yarn"
    elif has_file("deno.lock"):
        pm = "deno"

    npmrc = read_text_safe(".npmrc")
    pnpm_ws = read_text_safe("pnpm-workspace.yaml")
    yarnrc = read_text_safe(".yarnrc.yml")
    bunfig = read_text_safe("bunfig.toml")

    has_lockfile = any(has_file(lf) for lf in ["bun.lock", "bun.lockb", "pnpm-lock.yaml", "package-lock.json", "yarn.lock", "deno.lock"])
    has_script_block = (
        "ignore-scripts=true" in npmrc
        or "enableScripts: false" in yarnrc
        or "onlyBuiltDependencies" in pnpm_ws
        or "ignore-scripts" in bunfig
    )
    has_cooldown = (
        "min-release-age" in npmrc
        or "minimumReleaseAge" in pnpm_ws
        or "npmMinimalAgeGate" in yarnrc
        or "minimumReleaseAge" in bunfig
    )
    ecosystems["javascript_typescript"] = {
        "package_manager": pm,
        "detected_files": js_files,
        "posture": {
            "lockfile_present": has_lockfile,
            "install_scripts_restricted": has_script_block,
            "release_cooldown_configured": has_cooldown,
        },
        "read_only_commands": {
            "npm": ["npm outdated", "npm audit --json"],
            "pnpm": ["pnpm outdated", "pnpm audit --json"],
            "yarn": ["yarn outdated || yarn npm info", "yarn npm audit --json"],
            "bun": ["bun outdated", "bun pm ls"],
            "deno": ["deno outdated"],
        }.get(pm, ["npm outdated"]),
        "recommended_templates": [
            t for t in [
                "npmrc-security.tmpl",
                "pnpm-workspace-security.tmpl",
                "yarnrc-security.tmpl",
                "bunfig-security.tmpl",
            ] if (templates_dir / t).is_file()
        ],
    }

# 2. Python
py_files = [f for f in ["pyproject.toml", "uv.lock", "requirements.txt", "poetry.lock", "uv.toml"] if has_file(f)]
if py_files:
    pyproject = read_text_safe("pyproject.toml")
    uv_toml = read_text_safe("uv.toml")
    py_tool = "uv" if (has_file("uv.lock") or has_file("uv.toml") or "[tool.uv]" in pyproject) else ("poetry" if has_file("poetry.lock") else "pip")
    has_cooldown = "exclude-newer" in pyproject or "exclude-newer" in uv_toml
    ecosystems["python"] = {
        "package_manager": py_tool,
        "detected_files": py_files,
        "posture": {
            "lockfile_present": has_file("uv.lock") or has_file("poetry.lock"),
            "exclude_newer_configured": has_cooldown,
        },
        "read_only_commands": [
            "uv tree --outdated" if py_tool == "uv" else "pip list --outdated",
            "pip-audit || uvx pip-audit",
        ],
        "recommended_templates": [],
    }

# 3. .NET
dotnet_files = []
for fixed in ["Directory.Packages.props", "packages.lock.json", "nuget.config", "NuGet.Config", "global.json"]:
    if has_file(fixed):
        dotnet_files.append(fixed)
dotnet_files.extend(find_matching_files(suffixes=(".csproj", ".sln", ".slnx"), max_depth=3))
dotnet_files = sorted(set(dotnet_files))
if dotnet_files:
    nuget_cfg = read_text_safe("nuget.config") or read_text_safe("NuGet.Config")
    props = read_text_safe("Directory.Packages.props")
    ecosystems["dotnet"] = {
        "detected_files": dotnet_files,
        "posture": {
            "central_package_management": has_file("Directory.Packages.props"),
            "lockfile_present": has_file("packages.lock.json") or "RestorePackagesWithLockFile" in props,
            "package_source_mapping": "packageSourceMapping" in nuget_cfg,
            "nuget_audit_configured": "NuGetAudit" in props,
        },
        "read_only_commands": [
            "dotnet list package --outdated",
            "dotnet list package --vulnerable --include-transitive",
            "dotnet list package --deprecated",
        ],
        "recommended_templates": [],
    }

# 4. Go
go_files = [f for f in ["go.mod", "go.sum"] if has_file(f)]
if go_files:
    ecosystems["go"] = {
        "detected_files": go_files,
        "posture": {
            "go_sum_present": has_file("go.sum"),
        },
        "read_only_commands": [
            "go list -u -m all",
            "govulncheck ./...",
        ],
        "recommended_templates": [],
    }

# 5. Rust
rust_files = [f for f in ["Cargo.toml", "Cargo.lock", "deny.toml", "supply-chain/config.toml"] if has_file(f)]
if rust_files:
    ecosystems["rust"] = {
        "detected_files": rust_files,
        "posture": {
            "cargo_lock_present": has_file("Cargo.lock"),
            "cargo_deny_configured": has_file("deny.toml"),
            "cargo_vet_configured": has_file("supply-chain/config.toml"),
        },
        "read_only_commands": [
            "cargo outdated --depth 1",
            "cargo audit --deny warnings",
            "cargo deny check",
        ],
        "recommended_templates": [],
    }

# 6. Java / JVM
jvm_files = [
    f for f in [
        "build.gradle", "build.gradle.kts", "gradle.lockfile",
        "gradle/verification-metadata.xml", "pom.xml",
    ] if has_file(f)
]
if jvm_files:
    ecosystems["java_jvm"] = {
        "detected_files": jvm_files,
        "posture": {
            "gradle_lockfile_present": has_file("gradle.lockfile"),
            "verification_metadata_present": has_file("gradle/verification-metadata.xml"),
        },
        "read_only_commands": [
            "./gradlew dependencyUpdates" if (has_file("build.gradle") or has_file("build.gradle.kts")) else "mvn versions:display-dependency-updates",
        ],
        "recommended_templates": [],
    }

# 7. Containers / IaC
infra_files = [f for f in ["Dockerfile", "Containerfile", ".terraform.lock.hcl"] if has_file(f)]
if infra_files:
    ecosystems["containers_iac"] = {
        "detected_files": infra_files,
        "posture": {
            "terraform_lock_present": has_file(".terraform.lock.hcl"),
        },
        "read_only_commands": [
            "trivy fs --scanners vuln,misconfig .",
            "osv-scanner scan -r .",
        ],
        "recommended_templates": [
            t for t in ["devcontainer-security.tmpl"] if (templates_dir / t).is_file()
        ],
    }

# DevOps platforms
platforms = {}
if has_dir(".github") or has_dir(".github/workflows") or has_file(".github/dependabot.yml"):
    workflows = []
    wf_dir = target_dir / ".github" / "workflows"
    if wf_dir.is_dir():
        workflows = sorted(p.name for p in wf_dir.iterdir() if p.is_file())
    platforms["github"] = {
        "dependabot_configured": has_file(".github/dependabot.yml") or has_file(".github/dependabot.yaml"),
        "workflows": workflows,
        "recommended_templates": [
            t for t in ["dependabot-security.tmpl", "socket-scan-ci.tmpl", "socket-fix-ci.tmpl"]
            if (templates_dir / t).is_file()
        ],
    }

if has_dir(".azuredevops") or has_file("azure-pipelines.yml") or has_file("azure-pipelines.yaml"):
    platforms["azure_devops"] = {
        "azuredevops_dir": has_dir(".azuredevops"),
        "pipeline_present": has_file("azure-pipelines.yml") or has_file("azure-pipelines.yaml"),
        "recommended_templates": [],
    }

renovate_files = [f for f in ["renovate.json", "renovate.json5", ".github/renovate.json", ".azuredevops/renovate.json"] if has_file(f)]
if renovate_files:
    platforms["renovate"] = {
        "config_files": renovate_files,
        "recommended_templates": [
            t for t in ["renovate-security.tmpl"] if (templates_dir / t).is_file()
        ],
    }

result = {
    "target_dir": str(target_dir),
    "mode": "read_only_diagnostic",
    "ecosystems": ecosystems,
    "devops_platforms": platforms,
}

if detect_only:
    result["note"] = "detect-only mode: omitted command/template expansion"
    for eco in result["ecosystems"].values():
        eco.pop("read_only_commands", None)
        eco.pop("recommended_templates", None)
    for plat in result["devops_platforms"].values():
        plat.pop("recommended_templates", None)

if output_format == "json":
    print(json.dumps(result, indent=2))
else:
    print(f"# Dependency Upgrade Diagnostic Report\n")
    print(f"- **Target**: `{target_dir}`")
    print(f"- **Mode**: Read-only (no files modified, no packages installed)\n")

    print("## Detected Ecosystems")
    if not ecosystems:
        print("- None detected at top levels.")
    for name, info in ecosystems.items():
        print(f"\n### {name}")
        print(f"- **Files**: {', '.join(f'`{f}`' for f in info['detected_files'])}")
        posture_items = [f"{k}={v}" for k, v in info["posture"].items()]
        print(f"- **Security Posture**: {', '.join(posture_items)}")
        if not detect_only:
            if info.get("read_only_commands"):
                print("- **Read-Only Audit / Outdated Commands**:")
                for cmd in info["read_only_commands"]:
                    print(f"  - `{cmd}`")
            if info.get("recommended_templates"):
                print("- **Matching Templates (`templates/`)**:")
                for tmpl in info["recommended_templates"]:
                    print(f"  - `templates/{tmpl}`")

    print("\n## Detected DevOps Platforms")
    if not platforms:
        print("- None detected (`.github/`, `.azuredevops/`, `renovate.json`).")
    for pname, pinfo in platforms.items():
        print(f"\n### {pname}")
        for k, v in pinfo.items():
            if k == "recommended_templates" and detect_only:
                continue
            print(f"- **{k}**: {v}")
PYEOF
