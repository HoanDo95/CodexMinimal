#!/usr/bin/env python3
"""Summarize CodexMinimal runtime telemetry and tracker QA verdicts.

Read-only. Works without an LLM and is safe to run in CI.
"""

import argparse
import json
import re
import sys
from collections import Counter
from pathlib import Path

PHASE_RE = re.compile(r"^#{1,6}\s*(Phase\s+\d+[^\n]*)$", re.IGNORECASE | re.MULTILINE)
VERDICT_RE = re.compile(r"verdict\s*[:\-]\s*(PASS|FAIL|BLOCKED)", re.IGNORECASE)


def load_json(path: Path) -> dict:
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        return {}
    return data if isinstance(data, dict) else {}


def phase_slices(text: str) -> list[tuple[str, str]]:
    matches = list(PHASE_RE.finditer(text))
    slices = []
    for index, match in enumerate(matches):
        start = match.start()
        end = matches[index + 1].start() if index + 1 < len(matches) else len(text)
        slices.append((match.group(1).strip(), text[start:end]))
    return slices


def main() -> int:
    parser = argparse.ArgumentParser(description="Report CodexMinimal telemetry.")
    parser.add_argument("--repo", default=".", help="Repository root (default: .)")
    parser.add_argument("--json", action="store_true", help="Print JSON instead of text")
    args = parser.parse_args()

    root = Path(args.repo).resolve()
    runtime = root / "docs" / "codexminimal"
    current = load_json(runtime / "current-work.json")
    telemetry = load_json(runtime / "telemetry.json")

    tracker_path = str(current.get("trackerPath") or "").strip()
    if tracker_path and not Path(tracker_path).is_absolute():
        tracker_path = str(root / tracker_path)

    verdicts = Counter()
    phases = []
    tracker_text = ""
    if tracker_path and Path(tracker_path).is_file():
        tracker_text = Path(tracker_path).read_text(encoding="utf-8")
        for name, section in phase_slices(tracker_text):
            match = VERDICT_RE.search(section)
            verdict = match.group(1).upper() if match else "MISSING"
            verdicts[verdict] += 1
            phases.append({"phase": name, "verdict": verdict})

    events = telemetry.get("phaseEvents")
    events = events if isinstance(events, list) else []
    outcomes = Counter()
    for event in events:
        if not isinstance(event, dict):
            continue
        status = str(event.get("status") or event.get("outcome") or event.get("type") or "unknown")
        outcomes[status] += 1

    sessions = telemetry.get("sessions")
    report = {
        "repo": str(root),
        "topic": current.get("topic", ""),
        "status": current.get("status", ""),
        "stage": current.get("currentStage", ""),
        "phase": current.get("currentPhase", ""),
        "trackerPath": tracker_path,
        "sessions": len(sessions) if isinstance(sessions, list) else 0,
        "phaseEvents": len(events),
        "phaseOutcomes": dict(outcomes),
        "verdicts": dict(verdicts),
        "phases": phases,
        "updatedAt": telemetry.get("updatedAt", ""),
    }

    if args.json:
        print(json.dumps(report, indent=2))
        return 0

    print("CodexMinimal telemetry")
    print(f"Repo: {report['repo']}")
    print(f"Topic: {report['topic'] or '(none)'}")
    print(f"Stage / phase: {report['stage'] or '(none)'} / {report['phase'] or '(none)'}")
    print(f"Status: {report['status'] or '(none)'}")
    print(f"Sessions: {report['sessions']}")
    print(f"Phase events: {report['phaseEvents']} {dict(outcomes) if outcomes else ''}".rstrip())
    if phases:
        label = ", ".join(f"{key} {value}" for key, value in sorted(verdicts.items()))
        print(f"QA verdicts: {label}")
        for item in phases:
            print(f"  - {item['phase']}: {item['verdict']}")
    else:
        print("QA verdicts: no tracker phases found")
    print(f"Telemetry updated: {report['updatedAt'] or '(none)'}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
