#!/usr/bin/env python3
"""Claude Code TaskCompleted hook for the CodexMinimal QA gate.

Blocks task completion when the active phase tracker lacks a PASS
post-execution QA verdict. Fails open when the repository has no
CodexMinimal runtime state, so unrelated tasks are never blocked.

Contract: Claude Code sends hook input as JSON on stdin. A JSON
``{"decision": "block", "reason": ...}`` on stdout keeps the task open.
"""

import json
import os
import re
import subprocess
import sys
from pathlib import Path

PLUGIN_ROOT = Path(__file__).resolve().parents[2]
VALIDATOR = PLUGIN_ROOT / "scripts" / "validate_qa_verdict.py"
INTENT = PLUGIN_ROOT / "scripts" / "validate_intent_ready.py"
DESIGN = PLUGIN_ROOT / "scripts" / "validate_design_ready.py"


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


def phase_from_subject(subject: str) -> str:
    match = re.search(r"phase[\s\-_]*([0-9]+)", subject, re.IGNORECASE)
    return f"Phase {match.group(1)}" if match else ""


def main() -> int:
    try:
        payload = json.load(sys.stdin)
    except json.JSONDecodeError:
        return 0
    if not isinstance(payload, dict):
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
        print(json.dumps({"decision": "block", "reason": f"Requirement clarity gate: {detail}"}))
        return 0

    design = subprocess.run(
        [sys.executable, str(DESIGN), "--repo", str(root)],
        capture_output=True,
        text=True,
        check=False,
    )
    if design.returncode != 0:
        detail = (design.stdout or design.stderr).strip().replace("\n", "; ")
        print(json.dumps({"decision": "block", "reason": f"Design approval gate: {detail}"}))
        return 0

    state = read_state(root / "docs" / "codexminimal" / "current-work.json")
    tracker = str(state.get("trackerPath") or "").strip()
    if not tracker:
        return 0

    tracker_path = Path(tracker)
    if not tracker_path.is_absolute():
        tracker_path = root / tracker_path
    if not tracker_path.is_file():
        return 0

    command = [
        sys.executable,
        str(VALIDATOR),
        "--tracker",
        str(tracker_path),
        "--require-pass",
    ]
    phase = phase_from_subject(str(payload.get("task_subject") or ""))
    if not phase:
        phase = str(state.get("currentPhase") or "").strip()
    if phase:
        command += ["--phase", phase]

    result = subprocess.run(command, capture_output=True, text=True, check=False)
    if result.returncode == 0:
        return 0

    detail = (result.stdout or result.stderr).strip()
    reason = (
        f"QA gate: {phase or 'the active tracker'} needs a PASS post-execution "
        f"QA verdict (ticket AC vs diff) before this task can complete. {detail}"
    ).strip()
    print(json.dumps({"decision": "block", "reason": reason}))
    return 0


if __name__ == "__main__":
    sys.exit(main())
