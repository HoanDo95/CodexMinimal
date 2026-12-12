#!/usr/bin/env bash
set -euo pipefail

FAILED=0
WARNED=0
CORE_SKILL_LINE_LIMIT=200
PROFILE_SKILL_LINE_LIMIT=120

pass() { echo "✅ PASS: $1"; }
warn() { echo "⚠️  WARN: $1"; WARNED=1; }
fail() { echo "❌ FAIL: $1"; FAILED=1; }

check_file() {
  [[ -f "$1" ]] && pass "$1 exists" || fail "$1 missing"
}

check_nonempty_file() {
  [[ -s "$1" ]] && pass "$1 is non-empty" || fail "$1 is empty or missing"
}

check_dir() {
  [[ -d "$1" ]] && pass "$1 exists" || fail "$1 missing"
}

check_contains() {
  local file="$1"
  local text="$2"

  if [[ ! -f "$file" ]]; then
    fail "$file missing"
    return
  fi

  grep -q "$text" "$file" \
    && pass "$file contains: $text" \
    || fail "$file missing required text: $text"
}

check_script_syntax() {
  local file="$1"

  if bash -n "$file" >/dev/null 2>&1; then
    pass "$file parses with bash -n"
  else
    fail "$file has shell syntax errors"
  fi
}

check_json_file() {
  local file="$1"

  if command -v python3 >/dev/null 2>&1; then
    python3 -m json.tool "$file" >/dev/null \
      && pass "$file is valid JSON" \
      || fail "$file is invalid JSON"
  else
    warn "python3 not found, skipped JSON validation for $file"
  fi
}

check_markdown_links() {
  local files=("$@")

  if ! command -v python3 >/dev/null 2>&1; then
    warn "python3 not found, skipped Markdown link validation"
    return
  fi

  if python3 - "${files[@]}" <<'PY'
import re
import sys
from pathlib import Path
from urllib.parse import unquote

root = Path.cwd()
missing = []
pattern = re.compile(r"(?<!!)\[[^\]]+\]\(([^)]+)\)")

for raw_file in sys.argv[1:]:
    source = Path(raw_file)
    text = source.read_text(encoding="utf-8")
    for match in pattern.finditer(text):
        raw_target = match.group(1).strip()
        if not raw_target or raw_target.startswith(("#", "http://", "https://", "mailto:")):
            continue
        target = raw_target.split("#", 1)[0].strip()
        if not target:
            continue
        if target.startswith("<") and target.endswith(">"):
            target = target[1:-1]
        target = unquote(target)
        path = Path(target)
        resolved = path if path.is_absolute() else source.parent / path
        try:
            resolved.relative_to(root)
        except ValueError:
            continue
        if not resolved.exists():
            missing.append(f"{source}:{raw_target}")

if missing:
    for item in missing:
        print(item)
    raise SystemExit(1)
PY
  then
    pass "Markdown local links resolve"
  else
    fail "Markdown local links contain missing targets"
  fi
}

check_skill_line_budget() {
  local file="$1"
  local max_lines="$2"
  local label="$3"

  if [[ ! -f "$file" ]]; then
    fail "$file missing for line-budget check"
    return
  fi

  local line_count
  line_count="$(wc -l < "$file" | tr -d ' ')"
  if [[ "$line_count" -le "$max_lines" ]]; then
    pass "$file has $line_count lines within $label budget ($max_lines)"
  else
    fail "$file has $line_count lines, exceeds $label budget ($max_lines)"
  fi
}

check_skill_frontmatter_yaml() {
  local file="$1"

  if ! command -v python3 >/dev/null 2>&1; then
    warn "python3 not found, skipped YAML validation for $file"
    return
  fi

  if python3 - "$file" >/dev/null 2>&1 <<'PY'
import sys
from pathlib import Path

try:
    import yaml
except Exception:
    sys.exit(2)

path = Path(sys.argv[1])
text = path.read_text(encoding="utf-8")
if not text.startswith("---\n"):
    raise SystemExit(1)

parts = text.split("---", 2)
if len(parts) < 3:
    raise SystemExit(1)

yaml.safe_load(parts[1])
PY
  then
    pass "$file has valid YAML front matter"
  else
    local py_yaml_status=$?
    if [[ "$py_yaml_status" -eq 2 ]]; then
      warn "PyYAML not available, skipped YAML validation for $file"
    else
      fail "$file has invalid YAML front matter"
    fi
  fi
}

check_skill_opencode_compat() {
  local skill="$1"
  local file="skills/$skill/SKILL.md"

  if ! command -v python3 >/dev/null 2>&1; then
    warn "python3 not found, skipped OpenCode compat validation for $file"
    return
  fi

  if python3 - "$skill" "$file" >/dev/null 2>&1 <<'PY'
import re
import sys

skill, path = sys.argv[1], sys.argv[2]
text = open(path, encoding="utf-8").read()
if not text.startswith("---\n"):
    raise SystemExit(1)
parts = text.split("---", 2)
if len(parts) < 3:
    raise SystemExit(1)
name = None
desc = None
for line in parts[1].splitlines():
    if line.startswith("name:"):
        name = line.split(":", 1)[1].strip().strip("'\"")
    elif line.startswith("description:"):
        desc = line.split(":", 1)[1].strip().strip("'\"")
if name != skill:
    raise SystemExit(1)
if not re.fullmatch(r"[a-z0-9]+(-[a-z0-9]+)*", name or ""):
    raise SystemExit(1)
if desc is None or not (1 <= len(desc) <= 1024):
    raise SystemExit(1)
PY
  then
    pass "$file is OpenCode skill-compatible (name matches dir, description 1-1024)"
  else
    fail "$file is not OpenCode skill-compatible"
  fi
}

run_target_install_smoke() {
  local label="$1"
  local target="$2"
  local profiles="$3"
  shift 3

  local tmp_home
  local log_file
  tmp_home="$(mktemp -d "/tmp/codexminimal-target-${label}-XXXXXX")"
  log_file="$tmp_home/install.log"

  if CODEX_HOME="$tmp_home/.codex" \
      OPENCODE_HOME="$tmp_home/.config/opencode" \
      CLAUDE_HOME="$tmp_home/.claude" \
      CODEXMINIMAL_TARGET="$target" \
      CODEXMINIMAL_INSTALL_PROFILES="$profiles" \
      CODEXMINIMAL_SKIP_READINESS=1 \
      bash install.sh >"$log_file" 2>&1; then
    pass "install smoke passes for $label (target $target)"
  else
    cat "$log_file"
    fail "install smoke failed for $label (target $target)"
    rm -rf "$tmp_home"
    return
  fi

  local expected_dirs=""
  case "$target" in
    codex) expected_dirs="$tmp_home/.codex/skills" ;;
    opencode) expected_dirs="$tmp_home/.config/opencode/skills" ;;
    claude) expected_dirs="$tmp_home/.claude/skills" ;;
    all) expected_dirs="$tmp_home/.codex/skills $tmp_home/.config/opencode/skills $tmp_home/.claude/skills" ;;
  esac

  local dir
  local skill
  for dir in $expected_dirs; do
    for skill in "${CORE_SKILLS[@]}"; do
      if [[ -f "$dir/$skill/SKILL.md" ]]; then
        pass "$label install includes core skill $skill in $dir"
      else
        fail "$label install missing core skill $skill in $dir"
      fi
    done

    for skill in "$@"; do
      if [[ -f "$dir/$skill/SKILL.md" ]]; then
        pass "$label install includes profile skill $skill in $dir"
      else
        fail "$label install missing profile skill $skill in $dir"
      fi
    done

    local expected_profile_skills=" $* "
    for skill in "${OPTIONAL_SKILLS[@]}"; do
      if [[ "$expected_profile_skills" != *" $skill "* && -e "$dir/$skill" ]]; then
        fail "$label install unexpectedly includes profile skill $skill in $dir"
      fi
    done

    if [[ -f "$dir/project-init/assets/AGENTS.template.md" \
        && -f "$dir/project-indexer/assets/context-map.template.json" \
        && -f "$dir/project-init/scripts/bootstrap_docs_ai.py" ]]; then
      pass "$label install materializes shared skill assets in $dir"
    else
      fail "$label install missing materialized shared skill assets in $dir"
    fi
  done

  if [[ "$target" == "opencode" || "$target" == "all" ]]; then
    if [[ -f "$tmp_home/.config/opencode/plugins/codexminimal/package.json" \
        && -f "$tmp_home/.config/opencode/plugins/codexminimal/src/index.ts" ]]; then
      pass "$label install includes the OpenCode QA plugin"
    else
      fail "$label install missing the OpenCode QA plugin"
    fi
    if [[ -f "$tmp_home/.config/opencode/commands/codexminimal/qa.md" ]]; then
      pass "$label install includes OpenCode commands"
    else
      fail "$label install missing OpenCode commands"
    fi
  fi

  local unexpected_dirs=""
  case "$target" in
    codex) unexpected_dirs="$tmp_home/.config/opencode/skills $tmp_home/.claude/skills" ;;
    opencode) unexpected_dirs="$tmp_home/.codex/skills $tmp_home/.claude/skills" ;;
    claude) unexpected_dirs="$tmp_home/.codex/skills $tmp_home/.config/opencode/skills" ;;
    all) unexpected_dirs="" ;;
  esac

  local unexpected_dir
  local leaked=0
  for unexpected_dir in $unexpected_dirs; do
    if [[ -e "$unexpected_dir" ]]; then
      fail "$label install unexpectedly created $unexpected_dir"
      leaked=1
    fi
  done
  if [[ "$leaked" -eq 0 ]]; then
    pass "$label install touches only target skills dir(s)"
  fi

  rm -rf "$tmp_home"
}

run_install_smoke() {
  local label="$1"
  local profiles="$2"
  local forbidden="$3"
  shift 3

  local tmp_home
  local log_file
  tmp_home="$(mktemp -d "/tmp/codexminimal-install-${label}-XXXXXX")"
  log_file="$tmp_home/install.log"

  if CODEX_HOME="$tmp_home/.codex" \
      CODEXMINIMAL_INSTALL_PROFILES="$profiles" \
      CODEXMINIMAL_SKIP_READINESS=1 \
      bash install.sh >"$log_file" 2>&1; then
    pass "install smoke passes for $label"
  else
    cat "$log_file"
    fail "install smoke failed for $label"
    rm -rf "$tmp_home"
    return
  fi

  local skill
  for skill in "${CORE_SKILLS[@]}"; do
    if [[ -f "$tmp_home/.codex/skills/$skill/SKILL.md" ]]; then
      pass "$label install includes core skill $skill"
    else
      fail "$label install missing core skill $skill"
    fi
  done

  for skill in "$@"; do
    if [[ -f "$tmp_home/.codex/skills/$skill/SKILL.md" ]]; then
      pass "$label install includes profile skill $skill"
    else
      fail "$label install missing profile skill $skill"
    fi
  done

  local expected_profile_skills=" $* "
  for skill in "${OPTIONAL_SKILLS[@]}"; do
    if [[ "$expected_profile_skills" != *" $skill "* && -e "$tmp_home/.codex/skills/$skill" ]]; then
      fail "$label install unexpectedly includes profile skill $skill"
    fi
  done

  if [[ -f "$tmp_home/.codex/skills/project-init/assets/AGENTS.template.md" \
      && -f "$tmp_home/.codex/skills/project-indexer/assets/context-map.template.json" \
      && -f "$tmp_home/.codex/skills/project-init/scripts/bootstrap_docs_ai.py" ]]; then
    pass "$label install materializes shared skill assets from single sources"
  else
    fail "$label install missing materialized shared skill assets"
  fi

  local forbidden_skills=" $forbidden "
  for skill in $forbidden_skills; do
    if [[ -e "$tmp_home/.codex/skills/$skill" ]]; then
      fail "$label install unexpectedly includes forbidden skill $skill"
    else
      pass "$label install omits forbidden skill $skill"
    fi
  done

  rm -rf "$tmp_home"
}

run_idsd_scaffold_smoke() {
  local tmp_home
  tmp_home="$(mktemp -d "/tmp/codexminimal-idsd-smoke-XXXXXX")"

  if python3 scripts/scaffold_idsd_intent.py \
      --repo-root "$tmp_home" \
      --topic "billing rollout" \
      --intent "Charge teams fairly while admins understand every charge." \
      --business-rule "Usage must map to an auditable charge." \
      --acceptance-criterion "Given usage exists, when the admin views charges, then each charge shows its usage source." \
      --agent-card planner \
      --agent-card verifier >/dev/null; then
    pass "IDSD scaffold helper creates an intent package"
  else
    fail "IDSD scaffold helper failed to create an intent package"
    rm -rf "$tmp_home"
    return
  fi

  local expected="$tmp_home/docs/codexminimal/idsd/billing-rollout-intent.md"
  if [[ -f "$expected" ]]; then
    pass "IDSD scaffold helper writes expected slugged file"
  else
    fail "IDSD scaffold helper missing expected file"
  fi

  if grep -q "Charge teams fairly" "$expected" && grep -q "planner" "$expected"; then
    pass "IDSD scaffold helper writes intent and agent cards"
  else
    fail "IDSD scaffold helper output missing intent or agent cards"
  fi

  rm -rf "$tmp_home"
}

run_idsd_trace_smoke() {
  local tmp_home
  tmp_home="$(mktemp -d "/tmp/codexminimal-idsd-trace-XXXXXX")"

  if python3 scripts/start_idsd_trace.py \
      --repo-root "$tmp_home" \
      --topic "checkout cleanup" \
      --intent "Make checkout easier to complete." \
      --stack nestjs \
      --task-type feature >/dev/null; then
    pass "IDSD trace helper creates a trace folder"
  else
    fail "IDSD trace helper failed to create a trace folder"
    rm -rf "$tmp_home"
    return
  fi

  local trace_dir="$tmp_home/docs/codexminimal/idsd-traces/checkout-cleanup"
  if [[ -f "$trace_dir/trace.json" \
      && -f "$trace_dir/intent-package.md" \
      && -f "$trace_dir/adr.md" \
      && -f "$trace_dir/solution-review.md" \
      && -f "$trace_dir/system-design.md" \
      && -f "$trace_dir/specification.md" \
      && -f "$trace_dir/task-breakdown.md" \
      && -f "$trace_dir/qa-evidence.md" \
      && -f "$trace_dir/tests.md" \
      && -f "$trace_dir/implementation.md" \
      && -f "$trace_dir/verification.md" ]]; then
    pass "IDSD trace helper writes expected trace files"
  else
    fail "IDSD trace helper missing expected trace files"
  fi

  if grep -q '"stack": "nestjs"' "$trace_dir/trace.json" && grep -q "Make checkout easier" "$trace_dir/intent-package.md"; then
    pass "IDSD trace helper records stack and intent"
  else
    fail "IDSD trace helper output missing stack or intent"
  fi

  rm -rf "$tmp_home"
}

run_qa_verdict_smoke() {
  local tmp_home
  tmp_home="$(mktemp -d "/tmp/codexminimal-qa-verdict-XXXXXX")"

  cat > "$tmp_home/pass-tracker.md" <<'EOF'
# Tracker

## QA verdict

- Verdict: PASS
- AC-coverage: 3/3 AC mapped to code
- Affected flows: checkout, refund
- Error-prone edge cases: concurrent refund
- Test gaps: none remaining
EOF

  printf '# Tracker\n\nNo verdict here.\n' > "$tmp_home/none-tracker.md"

  cat > "$tmp_home/multi-tracker.md" <<'EOF'
# Tracker

## Phase 1

### QA verdict

- Verdict: PASS
- AC-coverage: 1/1
- Affected flows: checkout
- Error-prone edge cases: empty cart
- Test gaps: none

## Phase 2

### QA verdict

- Verdict: FAIL
- AC-coverage: 1/2
- Affected flows: refund
- Error-prone edge cases: partial refund
- Test gaps: refund negative path
EOF

  if python3 scripts/validate_qa_verdict.py \
      --tracker "$tmp_home/pass-tracker.md" --require-pass >/dev/null; then
    pass "QA verdict helper accepts a PASS tracker with --require-pass"
  else
    fail "QA verdict helper rejected a valid PASS tracker"
    rm -rf "$tmp_home"
    return
  fi

  if python3 scripts/validate_qa_verdict.py \
      --tracker "$tmp_home/none-tracker.md" --require-pass >/dev/null 2>&1; then
    fail "QA verdict helper accepted a tracker without a verdict"
  else
    pass "QA verdict helper rejects a tracker without a verdict"
  fi

  if python3 scripts/validate_qa_verdict.py \
      --tracker "$tmp_home/multi-tracker.md" --phase "Phase 1" --require-pass >/dev/null 2>&1; then
    pass "QA verdict helper accepts a PASS phase section"
  else
    fail "QA verdict helper rejected a PASS phase section"
  fi

  if python3 scripts/validate_qa_verdict.py \
      --tracker "$tmp_home/multi-tracker.md" --phase "Phase 2" --require-pass >/dev/null 2>&1; then
    fail "QA verdict helper accepted a FAIL phase section"
  else
    pass "QA verdict helper rejects a FAIL phase section"
  fi

  cat > "$tmp_home/block-pass.md" <<'EOF'
# Tracker

## Phase 1

### QA verdict

<!-- codexminimal:qa
{
  "verdict": "PASS",
  "ac_coverage": {"covered": 1, "total": 1, "missing": []},
  "affected_flows": ["checkout"],
  "edge_cases": ["empty cart"],
  "test_gaps": []
}
-->
EOF

  if python3 scripts/validate_qa_verdict.py \
      --tracker "$tmp_home/block-pass.md" --phase "Phase 1" --require-pass >/dev/null 2>&1; then
    pass "QA verdict helper accepts a machine PASS block"
  else
    fail "QA verdict helper rejected a machine PASS block"
  fi

  python3 - "$tmp_home/block-pass.md" "$tmp_home/block-fail.md" <<'PY'
import sys
from pathlib import Path
text = Path(sys.argv[1]).read_text(encoding="utf-8")
text = text.replace('"verdict": "PASS"', '"verdict": "FAIL"')
text = text.replace('"covered": 1, "total": 1, "missing": []', '"covered": 0, "total": 1, "missing": ["checkout"]')
text = text.replace('"test_gaps": []', '"test_gaps": ["checkout"], "required_changes": ["implement checkout"]')
Path(sys.argv[2]).write_text(text, encoding="utf-8")
PY

  if python3 scripts/validate_qa_verdict.py \
      --tracker "$tmp_home/block-fail.md" --phase "Phase 1" --require-pass >/dev/null 2>&1; then
    fail "QA verdict helper accepted a machine FAIL block"
  else
    pass "QA verdict helper rejects a machine FAIL block"
  fi

  rm -rf "$tmp_home"
}

run_preflight_smoke() {
  local tmp_home
  local repo
  tmp_home="$(mktemp -d "/tmp/codexminimal-preflight-XXXXXX")"
  repo="$tmp_home/repo"
  mkdir -p "$repo/docs/codexminimal" "$repo/docs/ai" "$repo/secrets"

  git -C "$repo" init -q
  git -C "$repo" config user.email "test@example.com"
  git -C "$repo" config user.name "Test"

  cat > "$repo/docs/codexminimal/current-work.json" <<'EOF'
{"version": 1, "topic": "smoke", "status": "idle", "currentStage": "", "currentPhase": ""}
EOF

  cat > "$repo/docs/ai/protected-files.md" <<'EOF'
# Protected Files

## Critical

| Path | Reason | Approval Required |
|---|---|---|
| `secrets/app.env` | secret | yes |
EOF

  printf 'secret\n' > "$repo/secrets/app.env"
  git -C "$repo" add secrets/app.env

  local output
  output="$(python3 scripts/preflight_commit.py --repo "$repo" 2>&1 || true)"
  if grep -q "protected path changed" <<<"$output"; then
    pass "Preflight blocks a changed protected path"
  else
    fail "Preflight allowed a changed protected path"
  fi

  if CODEXMINIMAL_APPROVED_PATHS="secrets/app.env" \
      python3 scripts/preflight_commit.py --repo "$repo" >/dev/null 2>&1; then
    pass "Preflight allows an explicitly approved protected path"
  else
    fail "Preflight rejected an explicitly approved protected path"
  fi

  printf '{}\n' > "$repo/docs/codexminimal/artifact-registry.json"
  printf '{}\n' > "$repo/docs/codexminimal/telemetry.json"

  output="$(python3 scripts/preflight_commit.py --repo "$repo" 2>&1 || true)"
  if grep -q "runtime state invalid" <<<"$output"; then
    pass "Preflight blocks stale runtime state"
  else
    fail "Preflight allowed stale runtime state"
  fi

  rm -rf "$tmp_home"
}

run_cli_smoke() {
  local tmp_home
  local repo
  tmp_home="$(mktemp -d "/tmp/codexminimal-cli-XXXXXX")"
  repo="$tmp_home/repo"
  mkdir -p "$repo"

  if python3 scripts/codexminimal.py init --repo "$repo" >/dev/null 2>&1 \
      && [[ -f "$repo/AGENTS.md" \
      && -f "$repo/docs/ai/context-map.json" \
      && -f "$repo/docs/codexminimal/current-work.json" ]]; then
    pass "CLI init bootstraps a repository"
  else
    fail "CLI init failed to bootstrap a repository"
  fi

  if python3 scripts/codexminimal.py verify --repo "$repo" >/dev/null 2>&1; then
    pass "CLI verify passes on a bootstrapped repository"
  else
    fail "CLI verify failed on a bootstrapped repository"
  fi

  if python3 scripts/codexminimal.py doctor --repo "$repo" >/dev/null 2>&1; then
    pass "CLI doctor reports harness health"
  else
    fail "CLI doctor failed on a bootstrapped repository"
  fi

  local output
  output="$(python3 scripts/codexminimal.py report --repo "$repo" --json 2>/dev/null || true)"
  if grep -q '"repo"' <<<"$output"; then
    pass "CLI report returns JSON telemetry"
  else
    fail "CLI report did not return JSON telemetry"
  fi

  rm -rf "$tmp_home"
}

run_intent_gate_smoke() {
  local tmp_home
  local repo
  tmp_home="$(mktemp -d "/tmp/codexminimal-intent-XXXXXX")"
  repo="$tmp_home/repo"
  mkdir -p "$repo/docs/codexminimal/idsd"

  cat > "$repo/docs/codexminimal/current-work.json" <<'EOF'
{"version": 1, "topic": "smoke", "status": "active", "currentStage": "intake", "currentPhase": "", "specPath": "docs/codexminimal/idsd/topic-intent.md"}
EOF

  if python3 scripts/validate_intent_ready.py --repo "$repo" >/dev/null 2>&1; then
    fail "Intent gate allowed intake without an intent contract"
  else
    pass "Intent gate blocks intake without an intent contract"
  fi

  cat > "$repo/docs/codexminimal/idsd/topic-intent.md" <<'EOF'
# Intent

<!-- codexminimal:intent
{
  "status": "draft",
  "blocking_questions": [
    {"question": "Who is the user?", "why_it_matters": "Changes AC", "default_if_silent": "Admins"}
  ],
  "assumptions": [],
  "approved_by": "",
  "approved_at": ""
}
-->
EOF

  if python3 scripts/validate_intent_ready.py --repo "$repo" >/dev/null 2>&1; then
    fail "Intent gate allowed a draft intent with blocking questions"
  else
    pass "Intent gate blocks a draft intent with blocking questions"
  fi

  python3 - "$repo/docs/codexminimal/idsd/topic-intent.md" <<'PY'
import sys
from pathlib import Path
path = Path(sys.argv[1])
text = path.read_text(encoding="utf-8")
text = text.replace('"status": "draft"', '"status": "approved"')
text = text.replace('"approved_by": ""', '"approved_by": "user"')
text = text.replace('"approved_at": ""', '"approved_at": "2026-12-08"')
path.write_text(text, encoding="utf-8")
PY

  if python3 scripts/validate_intent_ready.py --repo "$repo" >/dev/null 2>&1; then
    fail "Intent gate allowed approved intent with blocking questions"
  else
    pass "Intent gate blocks approved intent with blocking questions"
  fi

  python3 - "$repo/docs/codexminimal/idsd/topic-intent.md" <<'PY'
import sys
from pathlib import Path
path = Path(sys.argv[1])
text = path.read_text(encoding="utf-8")
text = text.replace('"blocking_questions": [\n    {"question": "Who is the user?", "why_it_matters": "Changes AC", "default_if_silent": "Admins"}\n  ]', '"blocking_questions": []')
path.write_text(text, encoding="utf-8")
PY

  if python3 scripts/validate_intent_ready.py --repo "$repo" >/dev/null 2>&1; then
    pass "Intent gate accepts an approved intent with no blocking questions"
  else
    fail "Intent gate rejected a valid approved intent"
  fi

  local hook="scripts/claude/intent_gate_hook.py"
  local output
  python3 - "$repo/docs/codexminimal/idsd/topic-intent.md" <<'PY'
import sys
from pathlib import Path
path = Path(sys.argv[1])
text = path.read_text(encoding="utf-8")
text = text.replace('"status": "approved"', '"status": "draft"')
text = text.replace('"blocking_questions": []', '"blocking_questions": [{"question": "Who is the user?"}]')
path.write_text(text, encoding="utf-8")
PY
  output="$(printf '{"cwd":"%s","tool_name":"Edit","tool_input":{"file_path":"%s/src/a.ts"}}' "$repo" "$repo" | python3 "$hook" 2>&1 || true)"
  if grep -q "permissionDecision" <<<"$output"; then
    pass "Claude intent hook blocks product edits before approval"
  else
    fail "Claude intent hook allowed product edits before approval"
  fi

  output="$(printf '{"cwd":"%s","tool_name":"Edit","tool_input":{"file_path":"%s/docs/codexminimal/idsd/topic-intent.md"}}' "$repo" "$repo" | python3 "$hook" 2>&1 || true)"
  if grep -q "permissionDecision" <<<"$output"; then
    fail "Claude intent hook blocked a documentation edit"
  else
    pass "Claude intent hook allows intent-contract edits"
  fi

  output="$(printf '{"cwd":"%s","tool_name":"Bash","tool_input":{"command":"echo test >> src/a.ts"}}' "$repo" | python3 scripts/claude/commit_gate_hook.py 2>&1 || true)"
  if grep -q "Requirement clarity gate" <<<"$output"; then
    pass "Claude hook blocks shell writes before approval"
  else
    fail "Claude hook allowed a shell write before approval"
  fi

  rm -rf "$tmp_home"
}

run_design_gate_smoke() {
  local tmp_home
  local repo
  tmp_home="$(mktemp -d "/tmp/codexminimal-design-XXXXXX")"
  repo="$tmp_home/repo"
  mkdir -p "$repo/docs/codexminimal/idsd"

  cat > "$repo/docs/codexminimal/current-work.json" <<'EOF'
{"version": 1, "topic": "smoke", "status": "active", "currentStage": "design", "currentPhase": "", "specPath": "docs/codexminimal/idsd/topic-intent.md"}
EOF

  cat > "$repo/docs/codexminimal/idsd/topic-intent.md" <<'EOF'
# Intent

<!-- codexminimal:intent
{
  "status": "approved",
  "blocking_questions": [],
  "assumptions": [],
  "approved_by": "user",
  "approved_at": "2026-12-08"
}
-->
EOF

  if python3 scripts/validate_design_ready.py --repo "$repo" >/dev/null 2>&1; then
    fail "Design gate allowed design stage without a decision ledger"
  else
    pass "Design gate blocks design stage without a decision ledger"
  fi

  cat > "$repo/docs/codexminimal/idsd/topic-design.md" <<'EOF'
# Decision Ledger

<!-- codexminimal:design
{
  "status": "draft",
  "decisions": [{"decision": "Where refund state lives", "selected_path": "ledger"}],
  "blocking_questions": ["Where should refund state live?"],
  "approved_by": "",
  "approved_at": ""
}
-->
EOF

  if python3 scripts/validate_design_ready.py --repo "$repo" >/dev/null 2>&1; then
    fail "Design gate allowed a draft decision ledger"
  else
    pass "Design gate blocks a draft decision ledger"
  fi

  python3 - "$repo/docs/codexminimal/idsd/topic-design.md" <<'PY'
import sys
from pathlib import Path
path = Path(sys.argv[1])
text = path.read_text(encoding="utf-8")
text = text.replace('"status": "draft"', '"status": "approved"')
text = text.replace('"approved_by": ""', '"approved_by": "user"')
text = text.replace('"approved_at": ""', '"approved_at": "2026-12-08"')
path.write_text(text, encoding="utf-8")
PY

  if python3 scripts/validate_design_ready.py --repo "$repo" >/dev/null 2>&1; then
    fail "Design gate allowed approved design with blocking questions"
  else
    pass "Design gate blocks approved design with blocking questions"
  fi

  python3 - "$repo/docs/codexminimal/idsd/topic-design.md" <<'PY'
import sys
from pathlib import Path
path = Path(sys.argv[1])
text = path.read_text(encoding="utf-8")
text = text.replace('"blocking_questions": ["Where should refund state live?"]', '"blocking_questions": []')
path.write_text(text, encoding="utf-8")
PY

  if python3 scripts/validate_design_ready.py --repo "$repo" >/dev/null 2>&1; then
    pass "Design gate accepts an approved decision ledger"
  else
    fail "Design gate rejected a valid approved decision ledger"
  fi

  python3 - "$repo/docs/codexminimal/idsd/topic-design.md" <<'PY'
import sys
from pathlib import Path
path = Path(sys.argv[1])
text = path.read_text(encoding="utf-8")
text = text.replace('"status": "approved"', '"status": "draft"')
text = text.replace('"blocking_questions": []', '"blocking_questions": ["Where should refund state live?"]')
path.write_text(text, encoding="utf-8")
PY

  local output
  output="$(printf '{"cwd":"%s","tool_name":"Edit","tool_input":{"file_path":"%s/src/a.ts"}}' "$repo" "$repo" | python3 scripts/claude/intent_gate_hook.py 2>&1 || true)"
  if grep -q "Design approval gate" <<<"$output"; then
    pass "Claude hook blocks product edits while design is draft"
  else
    fail "Claude hook allowed product edits while design is draft"
  fi

  rm -rf "$tmp_home"
}

run_workflow_mode_smoke() {
  local tmp_home
  local repo
  tmp_home="$(mktemp -d "/tmp/codexminimal-mode-XXXXXX")"
  repo="$tmp_home/repo"
  mkdir -p "$repo/docs/codexminimal"

  cat > "$repo/docs/codexminimal/current-work.json" <<'EOF'
{"version": 1, "workflowMode": "lite", "modeReason": "one component, one AC", "modeSignals": {"files": 2, "modules": 1, "acceptanceCriteria": 1, "touchesApi": false, "touchesSchema": false, "touchesAuth": false, "addsDependency": false, "touchesProtected": false}}
EOF

  if python3 scripts/validate_workflow_mode.py --repo "$repo" >/dev/null 2>&1; then
    pass "Workflow mode accepts a valid lite work item"
  else
    fail "Workflow mode rejected a valid lite work item"
  fi

  python3 - "$repo/docs/codexminimal/current-work.json" <<'PY'
import json, sys
from pathlib import Path
p=Path(sys.argv[1]); d=json.loads(p.read_text()); d["modeSignals"]["files"]=5; p.write_text(json.dumps(d))
PY

  if python3 scripts/validate_workflow_mode.py --repo "$repo" >/dev/null 2>&1; then
    fail "Workflow mode allowed lite with too many files"
  else
    pass "Workflow mode blocks lite with too many files"
  fi

  python3 - "$repo/docs/codexminimal/current-work.json" <<'PY'
import json, sys
from pathlib import Path
p=Path(sys.argv[1]); d=json.loads(p.read_text()); d["modeSignals"]["files"]=2; d["modeSignals"]["touchesSchema"]=True; p.write_text(json.dumps(d))
PY

  if python3 scripts/validate_workflow_mode.py --repo "$repo" >/dev/null 2>&1; then
    fail "Workflow mode allowed lite with a schema change"
  else
    pass "Workflow mode blocks lite with a schema change"
  fi

  python3 - "$repo/docs/codexminimal/current-work.json" <<'PY'
import json, sys
from pathlib import Path
p=Path(sys.argv[1]); d=json.loads(p.read_text()); d["workflowMode"]="full"; p.write_text(json.dumps(d))
PY

  if python3 scripts/validate_workflow_mode.py --repo "$repo" >/dev/null 2>&1; then
    pass "Workflow mode accepts full mode"
  else
    fail "Workflow mode rejected full mode"
  fi

  rm -rf "$tmp_home"
}

run_telemetry_report_smoke() {
  local tmp_home
  tmp_home="$(mktemp -d "/tmp/codexminimal-telemetry-XXXXXX")"
  mkdir -p "$tmp_home/docs/codexminimal/trackers"

  cat > "$tmp_home/docs/codexminimal/current-work.json" <<'EOF'
{"version": 1, "topic": "smoke", "status": "active", "currentStage": "verification", "currentPhase": "Phase 1", "trackerPath": "docs/codexminimal/trackers/tracker.md"}
EOF

  cat > "$tmp_home/docs/codexminimal/telemetry.json" <<'EOF'
{"version": 1, "updatedAt": "2026-12-08T00:00:00Z", "sessions": [{"id": "s1"}], "phaseEvents": [{"phase": "Phase 1", "status": "verified"}]}
EOF

  cat > "$tmp_home/docs/codexminimal/trackers/tracker.md" <<'EOF'
# Tracker

## Phase 1

### QA verdict

- Verdict: PASS
- AC-coverage: 1/1
- Affected flows: checkout
- Error-prone edge cases: empty cart
- Test gaps: none
EOF

  if python3 scripts/report_telemetry.py --repo "$tmp_home" --json 2>/dev/null \
      | grep -q '"PASS"'; then
    pass "Telemetry report reads tracker verdicts"
  else
    fail "Telemetry report failed on a valid tracker"
  fi

  rm -rf "$tmp_home"
}

run_opencode_project_smoke() {
  local tmp_home
  local project
  tmp_home="$(mktemp -d "/tmp/codexminimal-oc-project-XXXXXX")"
  project="$tmp_home/project"
  mkdir -p "$project"

  if OPENCODE_HOME="$tmp_home/.config/opencode" \
      CODEXMINIMAL_INSTALL_PROFILES="nestjs" \
      CODEXMINIMAL_SKIP_READINESS=1 \
      bash install.sh --target opencode --project "$project" >/dev/null 2>&1; then
    pass "OpenCode project install succeeds"
  else
    fail "OpenCode project install failed"
    rm -rf "$tmp_home"
    return
  fi

  if [[ -f "$project/.opencode/skills/task-router/SKILL.md" \
      && -f "$project/.opencode/skills/nestjs-tdd-builder/SKILL.md" \
      && -f "$project/.opencode/plugins/codexminimal/package.json" \
      && -f "$project/.opencode/commands/codexminimal/qa.md" ]]; then
    pass "OpenCode project install writes scoped skills, plugin, and commands"
  else
    fail "OpenCode project install missing scoped assets"
  fi

  if [[ ! -e "$tmp_home/.config/opencode" ]]; then
    pass "OpenCode project install leaves the global config untouched"
  else
    fail "OpenCode project install wrote to the global config"
  fi

  if CODEXMINIMAL_SKIP_READINESS=1 \
      bash uninstall.sh --target opencode --project "$project" >/dev/null 2>&1 \
      && [[ ! -e "$project/.opencode/skills/task-router" \
      && ! -e "$project/.opencode/plugins/codexminimal" ]]; then
    pass "OpenCode project uninstall removes scoped assets"
  else
    fail "OpenCode project uninstall left scoped assets"
  fi

  rm -rf "$tmp_home"
}

run_claude_hook_smoke() {
  local tmp_home
  tmp_home="$(mktemp -d "/tmp/codexminimal-claude-hook-XXXXXX")"
  mkdir -p "$tmp_home/docs/codexminimal/trackers"

  cat > "$tmp_home/docs/codexminimal/current-work.json" <<'EOF'
{"version": 1, "trackerPath": "docs/codexminimal/trackers/tracker.md", "currentStage": "execution", "currentPhase": "Phase 1"}
EOF

  cat > "$tmp_home/docs/codexminimal/trackers/tracker.md" <<'EOF'
# Tracker

## Phase 1

### QA verdict

- Verdict: PASS
- AC-coverage: 1/1
- Affected flows: checkout
- Error-prone edge cases: empty cart
- Test gaps: none
EOF

  local hook="scripts/claude/qa_verdict_hook.py"

  if printf '{"cwd":"%s","task_subject":"Phase 1: implement","hook_event_name":"TaskCompleted"}' "$tmp_home" \
      | python3 "$hook" | grep -q "decision"; then
    fail "Claude hook blocked a task with a PASS verdict"
  else
    pass "Claude hook allows a task with a PASS verdict"
  fi

  local commit_hook="scripts/claude/commit_gate_hook.py"

  if printf '{"cwd":"%s","tool_name":"Bash","tool_input":{"command":"git commit -m ok"}}' "$tmp_home" \
      | python3 "$commit_hook" | grep -q "permissionDecision"; then
    fail "Claude commit gate blocked a commit with a PASS verdict"
  else
    pass "Claude commit gate allows a commit with a PASS verdict"
  fi

  python3 - "$tmp_home/docs/codexminimal/trackers/tracker.md" <<'PY'
import sys
from pathlib import Path
path = Path(sys.argv[1])
path.write_text(path.read_text(encoding="utf-8").replace("Verdict: PASS", "Verdict: FAIL"), encoding="utf-8")
PY

  if printf '{"cwd":"%s","task_subject":"Phase 1: implement","hook_event_name":"TaskCompleted"}' "$tmp_home" \
      | python3 "$hook" | grep -q '"decision": "block"'; then
    pass "Claude hook blocks a task with a FAIL verdict"
  else
    fail "Claude hook did not block a task with a FAIL verdict"
  fi

  if printf '{"cwd":"%s","tool_name":"Bash","tool_input":{"command":"git commit -m bad"}}' "$tmp_home" \
      | python3 "$commit_hook" | grep -q '"permissionDecision": "deny"'; then
    pass "Claude commit gate blocks a commit with a FAIL verdict"
  else
    fail "Claude commit gate did not block a commit with a FAIL verdict"
  fi

  rm -rf "$tmp_home"
}

echo "== CodexMinimal Local Readiness Check =="

echo
echo "== Root files =="
check_file README.md
check_file VERSION
check_file install.sh
check_file uninstall.sh
check_file release.sh
check_file .github/workflows/ci.yml
check_file .github/dependabot.yml
check_file .codex-plugin/plugin.json
check_file .claude-plugin/plugin.json
check_file .claude-plugin/marketplace.json
check_file hooks/hooks.json
check_file scripts/claude/qa_verdict_hook.py
check_file scripts/claude/commit_gate_hook.py
check_file scripts/claude/intent_gate_hook.py
check_file agents/requirements-analyst.md
check_file agents/senior-qa.md
check_file agents/verifier.md
check_file agents/reviewer.md
check_file agents/security-auditor.md
check_file opencode-plugin/package.json
check_file opencode-plugin/src/index.ts
check_file opencode-commands/clarify.md
check_file opencode-commands/design.md
check_file opencode-commands/lite.md
check_file opencode-commands/01-prd.md
check_file opencode-commands/09-security-audit.md
check_file opencode-commands/13-commit.md
check_file opencode-commands/15-skill.md
check_file opencode-commands/qa.md
check_file opencode-commands/verify.md
check_file opencode-commands/idsd.md
check_file skills/repo-phase-orchestrator/assets/qa-verdict-block.md
check_file skills/idsd-orchestrator/assets/lite-package.template.md
check_file templates/AGENTS.md
check_nonempty_file README.md
check_nonempty_file docs/idsd-architecture-report.html

echo
echo "== Version Consistency =="

if python3 scripts/sync_versions.py --check >/dev/null 2>&1; then
  pass "plugin manifests match VERSION"
else
  fail "plugin manifests do not match VERSION"
fi

echo
echo "== Required core skills =="

CORE_SKILLS=(
  task-router
  idsd-orchestrator
  project-init
  project-indexer
  repo-phase-orchestrator
  security-audit
)

for skill in "${CORE_SKILLS[@]}"; do
  check_dir "skills/$skill"
  check_file "skills/$skill/SKILL.md"
  check_dir "skills/$skill/references"
  check_dir "skills/$skill/assets"
  check_skill_frontmatter_yaml "skills/$skill/SKILL.md"
  check_contains "skills/$skill/SKILL.md" "## Goal"
  check_contains "skills/$skill/SKILL.md" "## Use When"
  check_contains "skills/$skill/SKILL.md" "## Output Format"
done

echo
echo "== Optional profile skills =="

NESTJS_PROFILE_SKILLS=(
  nestjs-tdd-builder
  nestjs-bug-fixer
  nestjs-code-reviewer
  nestjs-refactor-guardian
)

RUST_PROFILE_SKILLS=(
  rust-tdd-builder
  rust-bug-fixer
  rust-code-reviewer
  rust-refactor-guardian
)

OPTIONAL_SKILLS=(
  "${NESTJS_PROFILE_SKILLS[@]}"
  "${RUST_PROFILE_SKILLS[@]}"
)

for skill in "${OPTIONAL_SKILLS[@]}"; do
  if [[ -d "skills/$skill" ]]; then
    check_dir "skills/$skill"
    check_file "skills/$skill/SKILL.md"
    check_dir "skills/$skill/references"
    check_dir "skills/$skill/assets"
    check_skill_frontmatter_yaml "skills/$skill/SKILL.md"
    check_contains "skills/$skill/SKILL.md" "## Goal"
    check_contains "skills/$skill/SKILL.md" "## Use When"
    check_contains "skills/$skill/SKILL.md" "## Output Format"
  else
    warn "optional profile skill not present: skills/$skill"
  fi
done

echo
echo "== Skill Size Budget =="

for skill in "${CORE_SKILLS[@]}"; do
  check_skill_line_budget "skills/$skill/SKILL.md" "$CORE_SKILL_LINE_LIMIT" "core"
done

for skill in "${OPTIONAL_SKILLS[@]}"; do
  if [[ -d "skills/$skill" ]]; then
    check_skill_line_budget "skills/$skill/SKILL.md" "$PROFILE_SKILL_LINE_LIMIT" "profile"
  fi
done

echo
echo "== OpenCode Skill Compatibility =="

for skill in "${CORE_SKILLS[@]}"; do
  check_skill_opencode_compat "$skill"
done

for skill in "${OPTIONAL_SKILLS[@]}"; do
  if [[ -d "skills/$skill" ]]; then
    check_skill_opencode_compat "$skill"
  fi
done

echo
echo "== Templates docs-ai =="

DOCS_AI=(
  project-index.md
  module-index.md
  route-index.md
  entity-index.md
  test-index.md
  dependency-index.md
  protected-files.md
  rule-registry.md
  stack-profile.md
  architecture-notes.md
  refactor-log.md
  context-map.json
)

for file in "${DOCS_AI[@]}"; do
  check_file "templates/docs-ai/$file"
done

echo
echo "== Documentation =="

DOCS=(
  docs/setup.md
  docs/skills.md
  docs/flows.md
  docs/model-routing.md
  docs/model-compatibility.md
  docs/idsd.md
  docs/idsd-usage-guide.md
  docs/profiles.md
  docs/action-risk.md
  docs/compact-mode.md
  docs/context-budget.md
  docs/indexing.md
  docs/rule-registry.md
  docs/evals.md
  docs/tool-adapter-playbook.md
  docs/opencode-adapter.md
  docs/claude-code-adapter.md
  docs/cli.md
  docs/README.md
  docs/review-policy.md
  docs/benchmark.md
  docs/artifacts.md
  docs/harness-state.md
  docs/release-readiness-plan.md
  docs/dogfood/README.md
  docs/dogfood/template.md
  docs/dogfood/2026-12-opencode-qa-gate.md
  docs/dogfood/2026-12-intent-gate.md
  docs/dogfood/2026-12-design-gate.md
  docs/lifecycle-playbook.md
  docs/workflow-modes.md
  docs/evidence.md
)

for file in "${DOCS[@]}"; do
  check_nonempty_file "$file"
done

MARKDOWN_DOCS=(README.md docs/*.md)
check_markdown_links "${MARKDOWN_DOCS[@]}"

echo
echo "== Eval Assets =="

check_nonempty_file evals/README.md
check_nonempty_file evals/task-router-golden-cases.json
check_nonempty_file evals/idsd-orchestrator-golden-cases.json
check_nonempty_file evals/project-init-golden-cases.json
check_nonempty_file evals/project-indexer-golden-cases.json
check_nonempty_file evals/repo-phase-orchestrator-golden-cases.json
check_nonempty_file evals/run-golden-evals.py
check_nonempty_file evals/run-sample-evals.sh
check_nonempty_file .codex-plugin/plugin.json
check_nonempty_file scripts/scaffold_idsd_intent.py
check_nonempty_file scripts/start_idsd_trace.py
check_nonempty_file evals/samples/task-router-results.sample.json
check_nonempty_file evals/samples/idsd-orchestrator-results.sample.json
check_nonempty_file evals/samples/project-init-results.sample.json
check_nonempty_file evals/samples/project-indexer-results.sample.json
check_nonempty_file evals/samples/repo-phase-orchestrator-results.sample.json

echo
echo "== Shell syntax =="

SCRIPTS=(
  install.sh
  uninstall.sh
  release.sh
  check-codexminimal.sh
  evals/run-sample-evals.sh
)

for file in "${SCRIPTS[@]}"; do
  check_file "$file"
  check_script_syntax "$file"
done

if command -v python3 >/dev/null 2>&1; then
  python3 -m py_compile evals/run-golden-evals.py >/dev/null \
    && pass "evals/run-golden-evals.py compiles with python3" \
    || fail "evals/run-golden-evals.py has python syntax errors"
else
  warn "python3 not found, skipped Python syntax validation"
fi

echo
echo "== Helper scripts =="

PY_SCRIPTS=(
  scripts/sync_agents_blocks.py
  scripts/bootstrap_docs_ai.py
  scripts/validate_context_map.py
  scripts/validate_qa_verdict.py
  scripts/validate_intent_ready.py
  scripts/validate_design_ready.py
  scripts/validate_workflow_mode.py
  scripts/preflight_commit.py
  scripts/codexminimal.py
  scripts/sync_versions.py
  scripts/report_telemetry.py
  scripts/claude/qa_verdict_hook.py
  scripts/claude/commit_gate_hook.py
  scripts/bootstrap_harness_runtime.py
  scripts/validate_harness_runtime.py
  scripts/render_index_stubs.py
  scripts/scaffold_idsd_intent.py
  scripts/start_idsd_trace.py
  evals/run-golden-evals.py
)

for file in "${PY_SCRIPTS[@]}"; do
  check_nonempty_file "$file"
  if command -v python3 >/dev/null 2>&1; then
    python3 -m py_compile "$file" >/dev/null \
      && pass "$file compiles with python3" \
      || fail "$file has python syntax errors"
  else
    warn "python3 not found, skipped Python syntax validation for $file"
  fi
done

echo
echo "== AGENTS.md template required blocks =="

check_contains templates/AGENTS.md "CODEXMINIMAL:ROUTING START"
check_contains templates/AGENTS.md "Always-On Task Router Protocol"
check_contains templates/AGENTS.md "CODEXMINIMAL:MODEL_ROUTING START"
check_contains templates/AGENTS.md "CODEXMINIMAL:CONTEXT_BUDGET START"
check_contains templates/AGENTS.md "CODEXMINIMAL:SEARCH_POLICY START"
check_contains templates/AGENTS.md "CODEXMINIMAL:SKILL_POLICY START"
check_contains templates/AGENTS.md "CODEXMINIMAL:TESTING_SPEC START"
check_contains templates/AGENTS.md "CODEXMINIMAL:PROTECTED_FILES START"
check_contains templates/AGENTS.md "CODEXMINIMAL:USER_RULE_MUTATION START"

echo
echo "== context-map schema =="

check_contains templates/docs-ai/context-map.json '"version": 2'
check_contains templates/docs-ai/context-map.json '"stackProfile"'
check_contains templates/docs-ai/context-map.json '"detectedStack"'
check_contains templates/docs-ai/context-map.json '"entrypoints"'
check_contains templates/docs-ai/context-map.json '"modules"'
check_contains templates/docs-ai/context-map.json '"handlers"'
check_contains templates/docs-ai/context-map.json '"controllers"'
check_contains templates/docs-ai/context-map.json '"services"'
check_contains templates/docs-ai/context-map.json '"dataAccess"'
check_contains templates/docs-ai/context-map.json '"repositories"'
check_contains templates/docs-ai/context-map.json '"entities"'
check_contains templates/docs-ai/context-map.json '"dtos"'
check_contains templates/docs-ai/context-map.json '"contracts"'
check_contains templates/docs-ai/context-map.json '"routes"'
check_contains templates/docs-ai/context-map.json '"jobs"'
check_contains templates/docs-ai/context-map.json '"integrations"'
check_contains templates/docs-ai/context-map.json '"configuration"'
check_contains templates/docs-ai/context-map.json '"surfaces"'
check_contains templates/docs-ai/context-map.json '"verification"'
check_contains templates/docs-ai/context-map.json '"protectedPaths"'

if command -v python3 >/dev/null 2>&1; then
  check_json_file templates/docs-ai/context-map.json
  check_json_file templates/docs-codexminimal/current-work.json
  check_json_file templates/docs-codexminimal/artifact-registry.json
  check_json_file templates/docs-codexminimal/telemetry.json
check_json_file .codex-plugin/plugin.json
check_json_file .claude-plugin/plugin.json
check_json_file .claude-plugin/marketplace.json
check_json_file hooks/hooks.json
check_json_file opencode-plugin/package.json
check_json_file skills/task-router/assets/router-output.schema.json
  check_json_file skills/idsd-orchestrator/assets/idsd-output.schema.json
  check_json_file skills/project-init/assets/init-output.schema.json
  check_json_file skills/project-indexer/assets/indexer-output.schema.json
  check_json_file evals/task-router-golden-cases.json
  check_json_file evals/idsd-orchestrator-golden-cases.json
  check_json_file evals/project-init-golden-cases.json
  check_json_file evals/project-indexer-golden-cases.json
  check_json_file evals/repo-phase-orchestrator-golden-cases.json
  check_json_file evals/samples/task-router-results.sample.json
  check_json_file evals/samples/idsd-orchestrator-results.sample.json
  check_json_file evals/samples/project-init-results.sample.json
  check_json_file evals/samples/project-indexer-results.sample.json
  check_json_file evals/samples/repo-phase-orchestrator-results.sample.json
else
  warn "python3 not found, skipped JSON validation"
fi

if command -v python3 >/dev/null 2>&1; then
  if python3 scripts/validate_context_map.py --file templates/docs-ai/context-map.json >/dev/null; then
    pass "context-map helper validates template context-map"
  else
    fail "context-map helper failed on template context-map"
  fi
else
  warn "python3 not found, skipped context-map helper validation"
fi

if command -v python3 >/dev/null 2>&1; then
  run_idsd_scaffold_smoke
  run_idsd_trace_smoke
  run_qa_verdict_smoke
  run_preflight_smoke
  run_intent_gate_smoke
  run_design_gate_smoke
  run_workflow_mode_smoke
  run_claude_hook_smoke
  run_opencode_project_smoke
  run_telemetry_report_smoke
  run_cli_smoke
else
  warn "python3 not found, skipped IDSD helper smokes"
fi

if command -v python3 >/dev/null 2>&1; then
  TMP_REPO="$(mktemp -d /tmp/codexminimal-harness-XXXXXX)"
  python3 scripts/bootstrap_harness_runtime.py --templates-dir templates/docs-codexminimal --repo-root "$TMP_REPO" >/dev/null
  if python3 scripts/validate_harness_runtime.py --repo-root "$TMP_REPO" >/dev/null; then
    pass "harness runtime helpers bootstrap and validate correctly"
  else
    fail "harness runtime helpers failed on a temp repo"
  fi
  rm -rf "$TMP_REPO"
else
  warn "python3 not found, skipped harness runtime helper validation"
fi

echo
echo "== protected-files categories =="

check_contains templates/docs-ai/protected-files.md "## Critical"
check_contains templates/docs-ai/protected-files.md "## Sensitive"
check_contains templates/docs-ai/protected-files.md "## Integration"

echo
echo "== Empty Reference Guard =="

EMPTY_SKILL_FILES="$(find skills -type f -empty | sort || true)"
if [[ -n "$EMPTY_SKILL_FILES" ]]; then
  echo "$EMPTY_SKILL_FILES"
  fail "empty skill asset/reference files found"
else
  pass "no empty skill asset/reference files"
fi

echo
echo "== Single-Source Skill Assets =="

check_file skill-assets.manifest

MANIFEST_OK=1
while IFS= read -r line || [[ -n "$line" ]]; do
  case "$line" in
    ""|"#"*) continue ;;
  esac
  left="${line%%|*}"
  right="skills/${line##*|}"
  if [[ ! -f "$left" ]]; then
    fail "manifest source missing: $left"
    MANIFEST_OK=0
    continue
  fi
  if [[ -e "$right" ]]; then
    fail "committed duplicate must go single-source, delete $right (materialized from $left at install)"
    MANIFEST_OK=0
  fi
done < skill-assets.manifest

if [[ "$MANIFEST_OK" -eq 1 ]]; then
  pass "skill-assets.manifest sources exist and no committed duplicates remain"
fi

TMP_MAT="$(mktemp -d /tmp/codexminimal-materialize-XXXXXX)"
while IFS= read -r line || [[ -n "$line" ]]; do
  case "$line" in
    ""|"#"*) continue ;;
  esac
  left="${line%%|*}"
  right="$TMP_MAT/skills/${line##*|}"
  mkdir -p "$(dirname "$right")"
  cp "$left" "$right"
done < skill-assets.manifest
MAT_COUNT="$(find "$TMP_MAT/skills" -type f | wc -l | tr -d ' ')"
if [[ "$MAT_COUNT" -gt 0 ]] && diff -q "$TMP_MAT/skills/project-init/assets/AGENTS.template.md" templates/AGENTS.md >/dev/null 2>&1; then
  pass "manifest materializes $MAT_COUNT skill-local files from single sources"
else
  fail "manifest materialization smoke failed"
fi
rm -rf "$TMP_MAT"

echo
echo "== Claude Code Plugin Validation =="

if command -v claude >/dev/null 2>&1; then
  if claude plugin validate "$PWD" >/dev/null 2>&1; then
    pass "claude plugin validate accepts the plugin marketplace"
  else
    fail "claude plugin validate rejected the plugin marketplace"
  fi
else
  warn "claude CLI not found, skipped claude plugin validation"
fi

echo
echo "== OpenCode Plugin Typecheck =="

if [[ -x opencode-plugin/node_modules/.bin/tsc ]]; then
  if (cd opencode-plugin && ./node_modules/.bin/tsc --noEmit >/dev/null 2>&1); then
    pass "opencode-plugin typechecks with tsc"
  else
    fail "opencode-plugin has TypeScript errors"
  fi
else
  warn "opencode-plugin deps not installed; run npm install --prefix opencode-plugin to enable typecheck"
fi

echo
echo "== Install Smoke Tests =="

run_install_smoke "core" "" ""
run_install_smoke "nestjs" "nestjs" "" "${NESTJS_PROFILE_SKILLS[@]}"
run_install_smoke "rust" "rust" "" "${RUST_PROFILE_SKILLS[@]}"
run_install_smoke "nestjs-rust" "nestjs,rust" "" "${NESTJS_PROFILE_SKILLS[@]}" "${RUST_PROFILE_SKILLS[@]}"
run_target_install_smoke "opencode-core" "opencode" ""
run_target_install_smoke "claude-core" "claude" ""
run_target_install_smoke "all-profiles" "all" "nestjs,rust" "${NESTJS_PROFILE_SKILLS[@]}" "${RUST_PROFILE_SKILLS[@]}"

echo
echo "== install target preview =="

CODEX_HOME="${CODEX_HOME:-$HOME/.codex}"
SKILLS_DIR="$CODEX_HOME/skills"

echo "Codex skills target: $SKILLS_DIR"

if [[ -d "$SKILLS_DIR" ]]; then
  pass "$SKILLS_DIR exists"
else
  warn "$SKILLS_DIR does not exist yet; install.sh should create it"
fi

echo
echo "== Result =="

if [[ "$FAILED" -eq 1 ]]; then
  echo "❌ CodexMinimal is NOT ready."
  exit 1
fi

if [[ "$WARNED" -eq 1 ]]; then
  echo "⚠️  CodexMinimal is structurally ready with warnings."
  exit 0
fi

echo "✅ CodexMinimal is ready for local install and testing."
