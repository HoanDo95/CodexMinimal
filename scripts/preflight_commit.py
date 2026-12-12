#!/usr/bin/env python3
"""Preflight checks before a commit: runtime state and protected paths.

Fails open when a repository has no CodexMinimal runtime, so unrelated repos
are never blocked. Use --runtime-only for task completion gates.
"""

import argparse
import fnmatch
import os
import re
import subprocess
import sys
from pathlib import Path

DEFAULT_PROTECTED = (
    ".env",
    ".env.*",
    "*.pem",
    "*.key",
    "*.p12",
    "*.pfx",
    "id_rsa",
    "id_ed25519",
    "secrets/**",
    "**/secrets/**",
)
TABLE_SKIP = {"path", "---", ":---", "---:", ":---:"}


def find_root(start: Path) -> Path | None:
    for candidate in (start, *start.parents):
        if (candidate / "docs" / "codexminimal" / "current-work.json").is_file():
            return candidate
    return None


def git_changed(root: Path) -> list[str]:
    files: set[str] = set()
    for args in (
        ["git", "-C", str(root), "diff", "--cached", "--name-only", "--diff-filter=ACMR"],
        ["git", "-C", str(root), "diff", "--name-only", "--diff-filter=ACMR"],
    ):
        result = subprocess.run(args, capture_output=True, text=True, check=False)
        if result.returncode == 0:
            files.update(line.strip() for line in result.stdout.splitlines() if line.strip())
    return sorted(files)


def protected_patterns(root: Path) -> list[str]:
    patterns = list(DEFAULT_PROTECTED)
    policy = root / "docs" / "ai" / "protected-files.md"
    if not policy.is_file():
        return patterns

    for line in policy.read_text(encoding="utf-8").splitlines():
        stripped = line.strip()
        if not stripped.startswith("|"):
            continue
        cells = [cell.strip() for cell in stripped.strip("|").split("|")]
        if not cells:
            continue
        candidate = cells[0].strip("`").strip()
        if not candidate or candidate.lower() in TABLE_SKIP:
            continue
        if set(candidate) <= {"-", ":", " "}:
            continue
        if any(marker in candidate for marker in ("<", "Path")):
            continue
        patterns.append(candidate)
    return patterns


def approved(path: str) -> bool:
    raw = os.environ.get("CODEXMINIMAL_APPROVED_PATHS", "")
    approvals = [item.strip() for item in re.split(r"[,\s]+", raw) if item.strip()]
    return any(fnmatch.fnmatch(path, pattern) or fnmatch.fnmatch(Path(path).name, pattern) for pattern in approvals)


def matches(path: str, patterns: list[str]) -> str | None:
    for pattern in patterns:
        if fnmatch.fnmatch(path, pattern) or fnmatch.fnmatch(Path(path).name, pattern):
            return pattern
    return None


def main() -> int:
    parser = argparse.ArgumentParser(description="CodexMinimal preflight checks.")
    parser.add_argument("--repo", default="", help="Repository root (default: search from cwd)")
    parser.add_argument("--runtime-only", action="store_true", help="Skip protected-path checks")
    args = parser.parse_args()

    root = Path(args.repo).resolve() if args.repo else find_root(Path.cwd().resolve())
    if root is None:
        print("PASS: no CodexMinimal runtime; preflight skipped")
        return 0

    runtime = root / "docs" / "codexminimal"
    if not (runtime / "current-work.json").is_file():
        print("PASS: no CodexMinimal runtime; preflight skipped")
        return 0

    errors: list[str] = []

    registry = runtime / "artifact-registry.json"
    telemetry = runtime / "telemetry.json"
    if registry.is_file() and telemetry.is_file():
        validator = Path(__file__).resolve().parent / "validate_harness_runtime.py"
        result = subprocess.run(
            [sys.executable, str(validator), "--repo-root", str(root)],
            capture_output=True,
            text=True,
            check=False,
        )
        if result.returncode != 0:
            detail = (result.stdout or result.stderr).strip().replace("\n", "; ")
            errors.append(f"runtime state invalid: {detail}")
    else:
        print("WARN: runtime registry/telemetry missing; runtime check skipped")

    workflow = Path(__file__).resolve().parent / "validate_workflow_mode.py"
    if workflow.is_file():
        result = subprocess.run(
            [sys.executable, str(workflow), "--repo", str(root)],
            capture_output=True,
            text=True,
            check=False,
        )
        if result.returncode != 0:
            detail = (result.stdout or result.stderr).strip().replace("\n", "; ")
            errors.append(f"workflow mode invalid: {detail}")

    if not args.runtime_only:
        changed = git_changed(root)
        patterns = protected_patterns(root)
        for path in changed:
            pattern = matches(path, patterns)
            if pattern and not approved(path):
                errors.append(
                    f"protected path changed without approval: {path} (pattern {pattern}); "
                    "set CODEXMINIMAL_APPROVED_PATHS to approve explicitly"
                )

    if errors:
        for error in errors:
            print(f"FAIL: {error}")
        return 1

    print("PASS: preflight checks")
    return 0


if __name__ == "__main__":
    sys.exit(main())
