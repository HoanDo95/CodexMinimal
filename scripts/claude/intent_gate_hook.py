#!/usr/bin/env python3
"""Claude Code PreToolUse hook: block product edits before intent approval.

Documentation paths remain editable so the agent can record the intent contract
and clarify requirements. Non-CodexMinimal repositories fail open.
"""

import json
import os
import subprocess
import sys
from pathlib import Path

PLUGIN_ROOT = Path(__file__).resolve().parents[2]
VALIDATOR = PLUGIN_ROOT / "scripts" / "validate_intent_ready.py"
DESIGN = PLUGIN_ROOT / "scripts" / "validate_design_ready.py"
DOC_SUFFIXES = ("AGENTS.md", "CLAUDE.md")


def find_runtime_dir(cwd: Path) -> Path | None:
    for candidate in (cwd, *cwd.parents):
        if (candidate / "docs" / "codexminimal" / "current-work.json").is_file():
            return candidate
    return None


def is_doc_path(path: str) -> bool:
    normalized = path.replace("\\", "/")
    return (
        normalized.startswith("docs/")
        or "/docs/" in normalized
        or normalized.startswith(".opencode/")
        or "/.opencode/" in normalized
        or normalized.endswith(DOC_SUFFIXES)
    )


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
    if os.environ.get("CODEXMINIMAL_SKIP_INTENT_GATE") == "1":
        return 0

    try:
        payload = json.load(sys.stdin)
    except json.JSONDecodeError:
        return 0
    if not isinstance(payload, dict):
        return 0

    tool_input = payload.get("tool_input") or {}
    path = str(tool_input.get("file_path") or tool_input.get("path") or "")
    if path and is_doc_path(path):
        return 0

    cwd = Path(payload.get("cwd") or os.getcwd()).resolve()
    root = find_runtime_dir(cwd)
    if root is None:
        return 0

    result = subprocess.run(
        [sys.executable, str(VALIDATOR), "--repo", str(root), "--gate", "edit"],
        capture_output=True,
        text=True,
        check=False,
    )
    if result.returncode == 0:
        design = subprocess.run(
            [sys.executable, str(DESIGN), "--repo", str(root)],
            capture_output=True,
            text=True,
            check=False,
        )
        if design.returncode != 0:
            detail = (design.stdout or design.stderr).strip().replace("\n", "; ")
            return deny(f"Design approval gate: {detail}")
        return 0

    detail = (result.stdout or result.stderr).strip().replace("\n", "; ")
    return deny(f"Requirement clarity gate: {detail}")


if __name__ == "__main__":
    sys.exit(main())
