#!/usr/bin/env python3
"""Validate that a lite work item still fits the lite rubric.

Missing mode or mode=full passes. mode=lite requires complete, conservative
signals; anything unknown or above the limit fails so the work is promoted.
"""

import argparse
import json
import sys
from pathlib import Path

LIMITS = {"files": 3, "modules": 1, "acceptanceCriteria": 3}
RISK_FLAGS = ("touchesApi", "touchesSchema", "touchesAuth", "addsDependency", "touchesProtected")


def find_root(start: Path) -> Path | None:
    for candidate in (start, *start.parents):
        if (candidate / "docs" / "codexminimal" / "current-work.json").is_file():
            return candidate
    return None


def load_json(path: Path) -> dict:
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        return {}
    return data if isinstance(data, dict) else {}


def main() -> int:
    parser = argparse.ArgumentParser(description="Validate CodexMinimal workflow mode.")
    parser.add_argument("--repo", default="", help="Repository root (default: search from cwd)")
    args = parser.parse_args()

    root = Path(args.repo).resolve() if args.repo else find_root(Path.cwd().resolve())
    if root is None:
        print("PASS: no CodexMinimal runtime; workflow mode check skipped")
        return 0

    state = load_json(root / "docs" / "codexminimal" / "current-work.json")
    mode = str(state.get("workflowMode") or "full").strip().lower()
    if mode not in {"lite", "full"}:
        print(f"FAIL: workflowMode must be lite or full, got {mode!r}")
        return 1
    if mode == "full":
        print("PASS: workflow mode full")
        return 0

    signals = state.get("modeSignals")
    if not isinstance(signals, dict):
        print("FAIL: lite mode requires modeSignals; promote to full")
        return 1

    errors: list[str] = []
    for key, limit in LIMITS.items():
        value = signals.get(key)
        if not isinstance(value, int):
            errors.append(f"modeSignals.{key} must be an integer")
        elif value > limit:
            errors.append(f"modeSignals.{key}={value} exceeds lite limit {limit}")

    for key in RISK_FLAGS:
        value = signals.get(key)
        if not isinstance(value, bool):
            errors.append(f"modeSignals.{key} must be true or false")
        elif value:
            errors.append(f"modeSignals.{key}=true requires full mode")

    reason = str(state.get("modeReason") or "").strip()
    if not reason:
        errors.append("modeReason is required for lite mode")

    if errors:
        for error in errors:
            print(f"FAIL: {error}")
        print("FAIL: lite mode is not valid; promote to full")
        return 1

    print("PASS: workflow mode lite")
    return 0


if __name__ == "__main__":
    sys.exit(main())
