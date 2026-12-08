#!/usr/bin/env python3
"""Validate that architecture decisions are approved before phase planning.

Reads the machine-readable design block:

    <!-- codexminimal:design
    {
      "status": "approved",
      "decisions": [{"decision": "...", "selected_path": "..."}],
      "blocking_questions": [],
      "approved_by": "user",
      "approved_at": "2026-12-08"
    }
    -->

Gate behavior:
- no CodexMinimal runtime: pass (fail open)
- design/phase-plan stage with no design block: fail
- design block present: require status approved, decisions, and no blocking questions
- legacy repo with no block and a later stage: pass with a warning
"""

import argparse
import json
import re
import sys
from pathlib import Path

DESIGN_BLOCK_RE = re.compile(r"<!--\s*codexminimal:design\s*(.*?)-->", re.DOTALL | re.IGNORECASE)
EARLY_STAGES = {"design", "phase-plan", "ready-to-execute"}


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


def resolve_design(repo: Path, state: dict, explicit: str) -> Path | None:
    if explicit:
        path = Path(explicit)
        return path if path.is_absolute() else repo / path

    configured = str(state.get("designPath") or "").strip()
    if configured:
        path = Path(configured)
        return path if path.is_absolute() else repo / path

    spec = str(state.get("specPath") or "").strip()
    if spec:
        path = Path(spec)
        if not path.is_absolute():
            path = repo / path
        if path.is_file() and DESIGN_BLOCK_RE.search(path.read_text(encoding="utf-8")):
            return path

    idsd = repo / "docs" / "codexminimal" / "idsd"
    candidates = []
    if idsd.is_dir():
        candidates.extend(sorted(idsd.glob("*-design.md")))
        candidates.extend(sorted(idsd.glob("*-adr.md")))
    traces = repo / "docs" / "codexminimal" / "idsd-traces"
    if traces.is_dir():
        candidates.extend(sorted(traces.glob("*/adr.md")))
    return candidates[-1] if candidates else None


def validate_block(data: dict, errors: list[str]) -> str:
    if not isinstance(data, dict):
        errors.append("design block must be a JSON object")
        return ""

    status = str(data.get("status") or "").lower()
    if status not in {"draft", "approved"}:
        errors.append("design status must be draft or approved")

    decisions = data.get("decisions")
    if not isinstance(decisions, list):
        errors.append("design decisions must be a list")
        decisions = []

    if status == "approved" and not decisions:
        errors.append("approved design needs at least one decision")

    questions = data.get("blocking_questions", [])
    if not isinstance(questions, list):
        errors.append("design blocking_questions must be a list")
        questions = []

    if status != "approved":
        errors.append("design is not approved; phase planning is blocked")

    if status == "approved":
        if questions:
            errors.append("approved design cannot have blocking questions")
        if not str(data.get("approved_by") or "").strip():
            errors.append("approved design needs approved_by")
        if not str(data.get("approved_at") or "").strip():
            errors.append("approved design needs approved_at")

    return status


def main() -> int:
    parser = argparse.ArgumentParser(description="Validate design approval before phase planning.")
    parser.add_argument("--repo", default="", help="Repository root (default: search from cwd)")
    parser.add_argument("--file", default="", help="Decision ledger path override")
    args = parser.parse_args()

    root = Path(args.repo).resolve() if args.repo else find_root(Path.cwd().resolve())
    if root is None:
        print("PASS: no CodexMinimal runtime; design gate skipped")
        return 0

    state = load_json(root / "docs" / "codexminimal" / "current-work.json")
    stage = str(state.get("currentStage") or "").strip().lower()
    design = resolve_design(root, state, args.file)

    if design is None or not design.is_file():
        if stage in EARLY_STAGES:
            print("FAIL: design/phase-plan stage requires an approved decision ledger with a codexminimal:design block")
            return 1
        print("PASS: no design ledger; legacy gate skipped")
        return 0

    text = design.read_text(encoding="utf-8")
    match = DESIGN_BLOCK_RE.search(text)
    if not match:
        if stage in EARLY_STAGES:
            print(f"FAIL: {design} has no codexminimal:design block")
            return 1
        print(f"PASS: {design} has no design block; legacy gate skipped")
        return 0

    try:
        data = json.loads(match.group(1).strip())
    except json.JSONDecodeError as exc:
        print(f"FAIL: design block is invalid JSON: {exc}")
        return 1

    errors: list[str] = []
    status = validate_block(data, errors)
    if errors:
        for error in errors:
            print(f"FAIL: {error}")
        return 1

    print(f"PASS: design {status} in {design}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
