#!/usr/bin/env python3
"""Sync the single VERSION file into every plugin manifest.

Default mode is a check. Use --write after bumping VERSION.
"""

import argparse
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
VERSION_FILE = ROOT / "VERSION"
SEMVER = re.compile(r"^\d+\.\d+\.\d+$")

TARGETS = [
    ROOT / ".codex-plugin" / "plugin.json",
    ROOT / ".claude-plugin" / "plugin.json",
    ROOT / "opencode-plugin" / "package.json",
    ROOT / "opencode-plugin" / "package-lock.json",
]


def read_version() -> str:
    try:
        version = VERSION_FILE.read_text(encoding="utf-8").strip()
    except OSError as exc:
        raise SystemExit(f"FAIL: cannot read VERSION: {exc}")
    if not SEMVER.match(version):
        raise SystemExit(f"FAIL: VERSION must be semver, got {version!r}")
    return version


def apply_version(data: dict, version: str) -> None:
    data["version"] = version
    packages = data.get("packages")
    if isinstance(packages, dict):
        root = packages.get("")
        if isinstance(root, dict) and "version" in root:
            root["version"] = version


def main() -> int:
    parser = argparse.ArgumentParser(description="Sync VERSION into plugin manifests.")
    parser.add_argument("--write", action="store_true", help="Write changes instead of checking")
    parser.add_argument("--check", action="store_true", help="Check only (default)")
    args = parser.parse_args()

    version = read_version()
    mismatches = []
    updated = []

    for path in TARGETS:
        if not path.is_file():
            mismatches.append(f"missing manifest: {path.relative_to(ROOT)}")
            continue
        data = json.loads(path.read_text(encoding="utf-8"))
        current = data.get("version")
        if current == version:
            continue
        mismatches.append(f"{path.relative_to(ROOT)}: {current!r} != {version!r}")
        if args.write:
            apply_version(data, version)
            path.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
            updated.append(str(path.relative_to(ROOT)))

    if args.write:
        if updated:
            print(f"Updated to {version}: {', '.join(updated)}")
        else:
            print(f"All manifests already at {version}")
        return 0

    if mismatches:
        for item in mismatches:
            print(f"FAIL: {item}")
        return 1

    print(f"All manifests match VERSION {version}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
