#!/usr/bin/env python3
"""Unified CodexMinimal CLI.

Subcommands:
  init     bootstrap AGENTS.md, docs/ai, and docs/codexminimal in a repo
  verify   validate context map, runtime state, and the active QA verdict
  doctor   report harness, runtime, and adapter health
  report   summarize telemetry and tracker verdicts
  version  print the harness version
"""

import argparse
import json
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SCRIPTS = ROOT / "scripts"


def read_version() -> str:
    try:
        return (ROOT / "VERSION").read_text(encoding="utf-8").strip()
    except OSError:
        return "unknown"


def run(script: str, *args: str) -> int:
    command = [sys.executable, str(SCRIPTS / script), *map(str, args)]
    result = subprocess.run(command, check=False)
    return result.returncode


def cmd_init(args: argparse.Namespace) -> int:
    repo = Path(args.repo).resolve()
    if not repo.is_dir():
        print(f"FAIL: repository not found: {repo}")
        return 1

    agents = repo / "AGENTS.md"
    if not agents.exists():
        shutil.copyfile(ROOT / "templates" / "AGENTS.md", agents)
        print(f"CREATED {agents}")

    code = run(
        "bootstrap_docs_ai.py",
        "--templates-dir",
        ROOT / "templates" / "docs-ai",
        "--repo-root",
        repo,
    )
    if code != 0:
        return code

    code = run(
        "bootstrap_harness_runtime.py",
        "--templates-dir",
        ROOT / "templates" / "docs-codexminimal",
        "--repo-root",
        repo,
    )
    if code != 0:
        return code

    if args.stack != "generic":
        profile = repo / "docs" / "ai" / "stack-profile.md"
        if profile.is_file():
            text = profile.read_text(encoding="utf-8")
            if "- `generic`" in text:
                profile.write_text(text.replace("- `generic`", f"- `{args.stack}`", 1), encoding="utf-8")
                print(f"UPDATED {profile}")
        context_map = repo / "docs" / "ai" / "context-map.json"
        if context_map.is_file():
            data = json.loads(context_map.read_text(encoding="utf-8"))
            project = data.get("project")
            if isinstance(project, dict) and project.get("stackProfile") == "generic":
                project["stackProfile"] = args.stack
                context_map.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
                print(f"UPDATED {context_map}")

    print("CodexMinimal init complete. Next: run the project-init skill for repository-specific detection.")
    return 0


def cmd_verify(args: argparse.Namespace) -> int:
    repo = Path(args.repo).resolve()
    runtime = repo / "docs" / "codexminimal"
    failures = 0

    context_map = repo / "docs" / "ai" / "context-map.json"
    if context_map.is_file():
        if run("validate_context_map.py", "--file", context_map) != 0:
            failures += 1
    else:
        print(f"SKIP: {context_map} not found")

    if (runtime / "current-work.json").is_file():
        if run("validate_harness_runtime.py", "--repo-root", repo) != 0:
            failures += 1
    else:
        print(f"SKIP: {runtime / 'current-work.json'} not found")

    if run("validate_intent_ready.py", "--repo", repo) != 0:
        failures += 1

    if run("validate_design_ready.py", "--repo", repo) != 0:
        failures += 1

    if run("validate_workflow_mode.py", "--repo", repo) != 0:
        failures += 1

    state = {}
    if (runtime / "current-work.json").is_file():
        try:
            state = json.loads((runtime / "current-work.json").read_text(encoding="utf-8"))
        except json.JSONDecodeError:
            state = {}

    tracker = str(state.get("trackerPath") or "").strip()
    phase = args.phase or str(state.get("currentPhase") or "").strip()
    if tracker and phase:
        tracker_path = Path(tracker)
        if not tracker_path.is_absolute():
            tracker_path = repo / tracker_path
        if run(
            "validate_qa_verdict.py",
            "--tracker",
            tracker_path,
            "--phase",
            phase,
            "--require-pass",
        ) != 0:
            failures += 1
    else:
        print("SKIP: no active tracker and phase")

    if failures:
        print(f"FAIL: {failures} verification check(s) failed")
        return 1
    print("PASS: verify checks")
    return 0


def cmd_doctor(args: argparse.Namespace) -> int:
    repo = Path(args.repo).resolve()
    print(f"CodexMinimal {read_version()}")
    print(f"Repo: {repo}")

    required = ["README.md", "VERSION", "install.sh", "check-codexminimal.sh"]
    missing = [name for name in required if not (ROOT / name).is_file()]
    if missing:
        print(f"FAIL: missing harness files: {', '.join(missing)}")
        return 1

    if run("sync_versions.py", "--check") != 0:
        print("FAIL: plugin manifests do not match VERSION")
        return 1

    runtime = repo / "docs" / "codexminimal"
    for name in ("current-work.json", "artifact-registry.json", "telemetry.json"):
        marker = "OK" if (runtime / name).is_file() else "MISSING"
        print(f"runtime {name}: {marker}")

    opencode_plugin = Path.home() / ".config" / "opencode" / "plugins" / "codexminimal" / "src" / "index.ts"
    opencode_commands = Path.home() / ".config" / "opencode" / "commands" / "codexminimal" / "qa.md"
    print(f"opencode plugin: {'OK' if opencode_plugin.is_file() else 'MISSING'}")
    print(f"opencode commands: {'OK' if opencode_commands.is_file() else 'MISSING'}")

    claude_state = Path.home() / ".claude" / "plugins" / "installed_plugins.json"
    claude_ok = False
    if claude_state.is_file():
        try:
            data = json.loads(claude_state.read_text(encoding="utf-8"))
            claude_ok = "codexminimal" in json.dumps(data)
        except json.JSONDecodeError:
            claude_ok = False
    print(f"claude plugin: {'OK' if claude_ok else 'MISSING'}")

    print("PASS: doctor checks")
    return 0


def cmd_report(args: argparse.Namespace) -> int:
    forwarded = ["--repo", str(Path(args.repo).resolve())]
    if args.json:
        forwarded.append("--json")
    return run("report_telemetry.py", *forwarded)


def main() -> int:
    parser = argparse.ArgumentParser(description="CodexMinimal unified CLI")
    subparsers = parser.add_subparsers(dest="command", required=True)

    init = subparsers.add_parser("init", help="Bootstrap a repository")
    init.add_argument("--repo", default=".", help="Target repository (default: .)")
    init.add_argument("--stack", choices=["generic", "nestjs", "rust"], default="generic")
    init.set_defaults(func=cmd_init)

    verify = subparsers.add_parser("verify", help="Validate harness state")
    verify.add_argument("--repo", default=".", help="Target repository (default: .)")
    verify.add_argument("--phase", default="", help="Phase name (default: current-work phase)")
    verify.set_defaults(func=cmd_verify)

    doctor = subparsers.add_parser("doctor", help="Report harness health")
    doctor.add_argument("--repo", default=".", help="Target repository (default: .)")
    doctor.set_defaults(func=cmd_doctor)

    report = subparsers.add_parser("report", help="Summarize telemetry")
    report.add_argument("--repo", default=".", help="Target repository (default: .)")
    report.add_argument("--json", action="store_true")
    report.set_defaults(func=cmd_report)

    version = subparsers.add_parser("version", help="Print the harness version")
    version.set_defaults(func=lambda _args: print(read_version()) or 0)

    args = parser.parse_args()
    return args.func(args)


if __name__ == "__main__":
    sys.exit(main())
