#!/usr/bin/env python3
"""Claude Code PreToolUse hook: block git commit without a PASS QA verdict.

Only active repositories with a current phase and a tracker are gated. A
repository without CodexMinimal runtime state, or with no current phase, is
left alone. Set ``CODEXMINIMAL_SKIP_COMMIT_GATE=1`` to bypass intentionally.

Contract: Claude Code sends hook input as JSON on stdin. A PreToolUse denial
uses ``hookSpecificOutput.permissionDecision = "deny"``.
"""

import json
import os
import re
import subprocess
import sys
from pathlib import Path

PLUGIN_ROOT = Path(__file__).resolve().parents[2]
VALIDATOR = PLUGIN_ROOT / "scripts" / "validate_qa_verdict.py"
PREFLIGHT = PLUGIN_ROOT / "scripts" / "preflight_commit.py"
COMMIT_RE = re.compile(r"\bgit\b[^\n;&|]*\bcommit\b")


def find_runtime_dir(cwd: Path) -> Path | None:
    for candidate in (cwd, *cwd.parents):
        if (candidate / "docs" / "codexminimal" / "current-work.json").is_file():
            return candidate
    return None


def read_state(path: Path) -> dict:
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        return {}
    return data if isinstance(data, dict) else {}


def deny(reason: str) -> int:
    print(
        json.dumps(
            {
                "hookSpecificOutput": {
                    "hookEventName": "PreToolUse",
                    "permissionDecision": "deny",
                    "permissionDecisionReason": reason,
                }
            }
        )
    )
    return 0


def main() -> int:
    if os.environ.get("CODEXMINIMAL_SKIP_COMMIT_GATE") == "1":
        return 0

    try:
        payload = json.load(sys.stdin)
    except json.JSONDecodeError:
        return 0
    if not isinstance(payload, dict):
        return 0
    if payload.get("tool_name") != "Bash":
        return 0

    command = str((payload.get("tool_input") or {}).get("command") or "")
    if not COMMIT_RE.search(command):
        return 0

    cwd = Path(payload.get("cwd") or os.getcwd()).resolve()
    root = find_runtime_dir(cwd)
    if root is None:
        return 0

    preflight = subprocess.run(
        [sys.executable, str(PREFLIGHT), "--repo", str(root)],
        capture_output=True,
        text=True,
        check=False,
    )
    if preflight.returncode != 0:
        detail = (preflight.stdout or preflight.stderr).strip().replace("\n", "; ")
        return deny(f"Preflight blocked commit: {detail}")

    state = read_state(root / "docs" / "codexminimal" / "current-work.json")
    phase = str(state.get("currentPhase") or "").strip()
    tracker = str(state.get("trackerPath") or "").strip()
    if not phase or not tracker:
        return 0

    tracker_path = Path(tracker)
    if not tracker_path.is_absolute():
        tracker_path = root / tracker_path
    if not tracker_path.is_file():
        return 0

    command_line = [
        sys.executable,
        str(VALIDATOR),
        "--tracker",
        str(tracker_path),
        "--phase",
        phase,
        "--require-pass",
    ]
    result = subprocess.run(command_line, capture_output=True, text=True, check=False)
    if result.returncode == 0:
        return 0

    detail = (result.stdout or result.stderr).strip()
    return deny(
        f"QA gate: {phase} needs a PASS post-execution QA verdict before commit. "
        f"{detail}. Set CODEXMINIMAL_SKIP_COMMIT_GATE=1 to bypass intentionally."
    )


if __name__ == "__main__":
    sys.exit(main())
