#!/usr/bin/env python3
"""Claude Code PreToolUse hook: block commits without a PASS QA verdict and
shell writes before intent approval.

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
INTENT = PLUGIN_ROOT / "scripts" / "validate_intent_ready.py"
DESIGN = PLUGIN_ROOT / "scripts" / "validate_design_ready.py"
COMMIT_RE = re.compile(r"\bgit\b[^\n;&|]*\bcommit\b")
WRITE_RE = re.compile(
    r"(\s|^)(>>?|tee\b|sed\s+-i\b|perl\s+-pi\b|cp\b|mv\b|rm\b|touch\b|mkdir\b|chmod\b|chown\b)"
    r"|\bgit\s+(apply|checkout\s+--|reset\s+--hard)\b"
    r"|\b(npm|pnpm|yarn|bun)\s+(install|add|remove)\b"
    r"|\bcargo\s+(add|remove)\b|\bpip\s+install\b|\bgo\s+get\b|\bpatch\b"
)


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
    is_commit = bool(COMMIT_RE.search(command))
    is_write = bool(WRITE_RE.search(command))
    if not is_commit and not is_write:
        return 0

    cwd = Path(payload.get("cwd") or os.getcwd()).resolve()
    root = find_runtime_dir(cwd)
    if root is None:
        return 0

    intent = subprocess.run(
        [sys.executable, str(INTENT), "--repo", str(root)],
        capture_output=True,
        text=True,
        check=False,
    )
    if intent.returncode != 0:
        detail = (intent.stdout or intent.stderr).strip().replace("\n", "; ")
        return deny(f"Requirement clarity gate: {detail}")

    design = subprocess.run(
        [sys.executable, str(DESIGN), "--repo", str(root)],
        capture_output=True,
        text=True,
        check=False,
    )
    if design.returncode != 0:
        detail = (design.stdout or design.stderr).strip().replace("\n", "; ")
        return deny(f"Design approval gate: {detail}")

    if not is_commit:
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
