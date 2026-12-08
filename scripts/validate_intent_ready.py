#!/usr/bin/env python3
"""Validate that a feature intent is clarified and approved before coding.

Reads the machine-readable intent block:

    <!-- codexminimal:intent
    {
      "status": "approved",
      "blocking_questions": [],
      "assumptions": [],
      "approved_by": "user",
      "approved_at": "2026-12-08"
    }
    -->

Gate behavior:
- no CodexMinimal runtime: pass (fail open)
- intake/clarify stage with no intent contract: fail
- intent block present: require status approved and no blocking questions
- legacy repo with no block and a later stage: pass with a warning
"""

import argparse
import json
import re
import sys
from pathlib import Path

INTENT_BLOCK_RE = re.compile(r"<!--\s*codexminimal:intent\s*(.*?)-->", re.DOTALL | re.IGNORECASE)
EARLY_STAGES = {"intake", "clarify", "requirements"}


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


def resolve_intent(repo: Path, state: dict, explicit: str) -> Path | None:
    if explicit:
        path = Path(explicit)
        return path if path.is_absolute() else repo / path
    spec = str(state.get("specPath") or "").strip()
    if spec:
        path = Path(spec)
        return path if path.is_absolute() else repo / path
    candidates = sorted((repo / "docs" / "codexminimal" / "idsd").glob("*-intent.md"))
    return candidates[-1] if candidates else None


def validate_block(data: dict, errors: list[str]) -> str:
    if not isinstance(data, dict):
        errors.append("intent block must be a JSON object")
        return ""

    status = str(data.get("status") or "").lower()
    if status not in {"draft", "clarified", "approved"}:
        errors.append("intent status must be draft, clarified, or approved")

    questions = data.get("blocking_questions")
    if not isinstance(questions, list):
        errors.append("intent blocking_questions must be a list")
        questions = []

    for index, question in enumerate(questions):
        if isinstance(question, str) and question.strip():
            continue
        if isinstance(question, dict) and str(question.get("question") or "").strip():
            continue
        errors.append(f"intent blocking_questions[{index}] needs a question string")

    if status != "approved":
        errors.append("intent is not approved; implementation is blocked")

    if status == "approved":
        if questions:
            errors.append("approved intent cannot have blocking questions")
        if not str(data.get("approved_by") or "").strip():
            errors.append("approved intent needs approved_by")
        if not str(data.get("approved_at") or "").strip():
            errors.append("approved intent needs approved_at")

    if not isinstance(data.get("assumptions", []), list):
        errors.append("intent assumptions must be a list")

    return status


def main() -> int:
    parser = argparse.ArgumentParser(description="Validate intent clarity before implementation.")
    parser.add_argument("--repo", default="", help="Repository root (default: search from cwd)")
    parser.add_argument("--file", default="", help="Intent contract path override")
    parser.add_argument(
        "--gate",
        choices=["edit", "commit", "all"],
        default="all",
        help="Gate context; currently informational",
    )
    args = parser.parse_args()

    root = Path(args.repo).resolve() if args.repo else find_root(Path.cwd().resolve())
    if root is None:
        print("PASS: no CodexMinimal runtime; intent gate skipped")
        return 0

    state = load_json(root / "docs" / "codexminimal" / "current-work.json")
    stage = str(state.get("currentStage") or "").strip().lower()
    intent = resolve_intent(root, state, args.file)

    if intent is None or not intent.is_file():
        if stage in EARLY_STAGES:
            print("FAIL: intake/clarify stage requires an intent contract with a codexminimal:intent block")
            return 1
        print("PASS: no intent contract; legacy gate skipped")
        return 0

    text = intent.read_text(encoding="utf-8")
    match = INTENT_BLOCK_RE.search(text)
    if not match:
        if stage in EARLY_STAGES:
            print(f"FAIL: {intent} has no codexminimal:intent block")
            return 1
        print(f"PASS: {intent} has no intent block; legacy gate skipped")
        return 0

    try:
        data = json.loads(match.group(1).strip())
    except json.JSONDecodeError as exc:
        print(f"FAIL: intent block is invalid JSON: {exc}")
        return 1

    errors: list[str] = []
    status = validate_block(data, errors)
    if errors:
        for error in errors:
            print(f"FAIL: {error}")
        return 1

    print(f"PASS: intent {status} in {intent}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
