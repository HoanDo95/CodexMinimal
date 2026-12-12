#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
MARKER_FILE=".codexminimal-owner"
FORCE_INSTALL="${CODEXMINIMAL_FORCE:-0}"
INSTALL_PROFILES_RAW="${CODEXMINIMAL_INSTALL_PROFILES:-}"
TARGET="${CODEXMINIMAL_TARGET:-codex}"
PROJECT_DIR="${CODEXMINIMAL_PROJECT:-}"

usage() {
  cat <<'EOF'
Usage: bash install.sh [--target codex|opencode|claude|all] [--project <dir>]

Targets:
  codex     install skills into $CODEX_HOME/skills (default)
  opencode  install skills into $OPENCODE_HOME/skills
  claude    install skills into $CLAUDE_HOME/skills
  all       install into all three locations

Options:
  --project <dir>  install OpenCode assets into <dir>/.opencode instead of
                   the global config. Requires --target opencode.

Environment:
  CODEXMINIMAL_TARGET            same as --target (default: codex)
  CODEXMINIMAL_PROJECT           same as --project
  CODEX_HOME                     Codex home (default: $HOME/.codex)
  OPENCODE_HOME                  OpenCode config home (default: $HOME/.config/opencode)
  CLAUDE_HOME                    Claude Code home (default: $CLAUDE_CONFIG_DIR or $HOME/.claude)
  CLAUDE_CONFIG_DIR              Claude Code config home (used when CLAUDE_HOME is unset)
  CODEXMINIMAL_INSTALL_PROFILES  comma list: nestjs, rust, all
  CODEXMINIMAL_FORCE=1           overwrite unmanaged skills
  CODEXMINIMAL_SKIP_READINESS=1  skip readiness check
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --target)
      TARGET="${2:-}"
      shift 2
      ;;
    --target=*)
      TARGET="${1#--target=}"
      shift
      ;;
    --project)
      PROJECT_DIR="${2:-}"
      shift 2
      ;;
    --project=*)
      PROJECT_DIR="${1#--project=}"
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown argument: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

case "$TARGET" in
  codex|opencode|claude|all) ;;
  *)
    echo "Invalid target: $TARGET (expected codex, opencode, claude, or all)" >&2
    exit 1
    ;;
esac

if [[ -n "$PROJECT_DIR" ]]; then
  if [[ "$TARGET" != "opencode" ]]; then
    echo "--project requires --target opencode" >&2
    exit 1
  fi
  if [[ ! -d "$PROJECT_DIR" ]]; then
    echo "Project directory not found: $PROJECT_DIR" >&2
    exit 1
  fi
  PROJECT_DIR="$(cd "$PROJECT_DIR" && pwd)"
fi

CORE_SKILLS=(
  task-router
  idsd-orchestrator
  project-init
  project-indexer
  repo-phase-orchestrator
  security-audit
)
NESTJS_PROFILE_SKILLS=(
  tdd-builder
  bug-fixer
  code-reviewer
  refactor-guardian
)
RUST_PROFILE_SKILLS=(
  tdd-builder
  bug-fixer
  code-reviewer
  refactor-guardian
)

CODEX_HOME="${CODEX_HOME:-$HOME/.codex}"
OPENCODE_HOME="${OPENCODE_HOME:-$HOME/.config/opencode}"
CLAUDE_HOME="${CLAUDE_HOME:-${CLAUDE_CONFIG_DIR:-$HOME/.claude}}"
CODEX_SKILLS_DIR="$CODEX_HOME/skills"
OPENCODE_SKILLS_DIR="$OPENCODE_HOME/skills"
CLAUDE_SKILLS_DIR="$CLAUDE_HOME/skills"
READINESS_LOG="$(mktemp)"

cleanup() {
  rm -f "$READINESS_LOG"
}

trap cleanup EXIT

profile_requested() {
  local profile="$1"
  case ",$INSTALL_PROFILES_RAW," in
    *,all,*|*,"$profile",*)
      return 0
      ;;
    *)
      return 1
      ;;
  esac
}

if [[ -x "$ROOT_DIR/check-codexminimal.sh" && "${CODEXMINIMAL_SKIP_READINESS:-0}" != "1" ]]; then
  echo "Checking local readiness..."
  if "$ROOT_DIR/check-codexminimal.sh" >"$READINESS_LOG" 2>&1; then
    echo "Readiness check: pass"
  else
    echo "Readiness check: fail"
    echo
    cat "$READINESS_LOG"
    exit 1
  fi
fi

echo "Installing skills (target: $TARGET) ..."

INSTALL_SKILLS=("${CORE_SKILLS[@]}")
ACTIVE_PROFILES=()
if profile_requested "nestjs"; then
  INSTALL_SKILLS+=("${NESTJS_PROFILE_SKILLS[@]}")
  ACTIVE_PROFILES+=("nestjs")
fi
if profile_requested "rust"; then
  INSTALL_SKILLS+=("${RUST_PROFILE_SKILLS[@]}")
  ACTIVE_PROFILES+=("rust")
fi

UNIQUE_SKILLS=()
for skill in "${INSTALL_SKILLS[@]}"; do
  if [[ " ${UNIQUE_SKILLS[*]} " != *" $skill "* ]]; then
    UNIQUE_SKILLS+=("$skill")
  fi
done
INSTALL_SKILLS=("${UNIQUE_SKILLS[@]}")

for skill in "${INSTALL_SKILLS[@]}"; do
  skill_dir="$ROOT_DIR/skills/$skill"

  if [[ ! -d "$skill_dir" ]]; then
    echo "Missing bundled skill for requested profile: $skill"
    echo "Complete the profile implementation before installing it."
    exit 1
  fi
done

install_into() {
  local dest_skills_dir="$1"
  local skill skill_dir target_dir src target

  mkdir -p "$dest_skills_dir"

  echo "Installing skills into $dest_skills_dir ..."

  for skill in "${INSTALL_SKILLS[@]}"; do
    target_dir="$dest_skills_dir/$skill"

    if [[ -e "$target_dir" && ! -f "$target_dir/$MARKER_FILE" && "$FORCE_INSTALL" != "1" ]]; then
      echo "Refusing to overwrite existing unmanaged skill: $target_dir"
      echo "Set CODEXMINIMAL_FORCE=1 to overwrite intentionally."
      exit 1
    fi
  done

  for skill in "${INSTALL_SKILLS[@]}"; do
    skill_dir="$ROOT_DIR/skills/$skill"
    target_dir="$dest_skills_dir/$skill"

    rm -rf "$target_dir"
    cp -R "$skill_dir" "$dest_skills_dir/"
    printf 'CodexMinimal\n' > "$target_dir/$MARKER_FILE"
  done

  echo "Materializing shared skill assets from single sources into $dest_skills_dir ..."
  while IFS= read -r line || [[ -n "$line" ]]; do
    case "$line" in
      ""|"#"*) continue ;;
    esac
    src="$ROOT_DIR/${line%%|*}"
    target="$dest_skills_dir/${line##*|}"
    mkdir -p "$(dirname "$target")"
    cp "$src" "$target"
  done < "$ROOT_DIR/skill-assets.manifest"

  local existing name
  for existing in "$dest_skills_dir"/*; do
    [[ -d "$existing" ]] || continue
    [[ -f "$existing/$MARKER_FILE" ]] || continue
    name="$(basename "$existing")"
    if [[ " ${INSTALL_SKILLS[*]} " != *" $name "* ]]; then
      rm -rf "$existing"
      echo "Removed obsolete managed skill: $name"
    fi
  done
}

install_opencode_assets() {
  local base="${1:-$OPENCODE_HOME}"
  local plugin_src="$ROOT_DIR/opencode-plugin"
  local plugin_dest="$base/plugins/codexminimal"
  local command_src="$ROOT_DIR/opencode-commands"
  local command_dest="$base/commands/codexminimal"

  if [[ -e "$plugin_dest" && ! -f "$plugin_dest/$MARKER_FILE" && "$FORCE_INSTALL" != "1" ]]; then
    echo "Refusing to overwrite existing unmanaged plugin: $plugin_dest"
    echo "Set CODEXMINIMAL_FORCE=1 to overwrite intentionally."
    exit 1
  fi
  if [[ -e "$command_dest" && ! -f "$command_dest/$MARKER_FILE" && "$FORCE_INSTALL" != "1" ]]; then
    echo "Refusing to overwrite existing unmanaged commands: $command_dest"
    echo "Set CODEXMINIMAL_FORCE=1 to overwrite intentionally."
    exit 1
  fi

  mkdir -p "$base/plugins" "$base/commands"
  echo "Installing OpenCode QA plugin into $plugin_dest ..."
  rm -rf "$plugin_dest"
  mkdir -p "$plugin_dest"
  cp -R "$plugin_src/src" "$plugin_dest/src"
  cp "$plugin_src/package.json" "$plugin_dest/package.json"
  if [[ -f "$plugin_src/README.md" ]]; then
    cp "$plugin_src/README.md" "$plugin_dest/README.md"
  fi
  printf 'CodexMinimal\n' > "$plugin_dest/$MARKER_FILE"

  echo "Installing OpenCode commands into $command_dest ..."
  rm -rf "$command_dest"
  mkdir -p "$command_dest"
  for name in clarify design idsd lite qa verify; do
    cp "$command_src/$name.md" "$command_dest/"
  done
  if [[ "${CODEXMINIMAL_INSTALL_PROMPTS:-0}" == "1" ]]; then
    cp "$command_src"/[0-9][0-9]-*.md "$command_dest/"
  fi
  printf 'CodexMinimal\n' > "$command_dest/$MARKER_FILE"
}

TARGET_DIRS=()
if [[ -n "$PROJECT_DIR" ]]; then
  TARGET_DIRS+=("$PROJECT_DIR/.opencode/skills")
else
  if [[ "$TARGET" == "codex" || "$TARGET" == "all" ]]; then
    TARGET_DIRS+=("$CODEX_SKILLS_DIR")
  fi
  if [[ "$TARGET" == "opencode" || "$TARGET" == "all" ]]; then
    TARGET_DIRS+=("$OPENCODE_SKILLS_DIR")
  fi
  if [[ "$TARGET" == "claude" || "$TARGET" == "all" ]]; then
    TARGET_DIRS+=("$CLAUDE_SKILLS_DIR")
  fi
fi

for dir in "${TARGET_DIRS[@]}"; do
  install_into "$dir"
done

if [[ -n "$PROJECT_DIR" ]]; then
  install_opencode_assets "$PROJECT_DIR/.opencode"
elif [[ "$TARGET" == "opencode" || "$TARGET" == "all" ]]; then
  install_opencode_assets "$OPENCODE_HOME"
fi

echo
echo "CodexMinimal installed successfully."
echo
if [[ -n "$PROJECT_DIR" ]]; then
  echo "Target: opencode (project scope: $PROJECT_DIR)"
else
  echo "Targets: $TARGET"
fi
for dir in "${TARGET_DIRS[@]}"; do
  echo "Location: $dir"
done
if [[ "${#ACTIVE_PROFILES[@]}" -gt 0 ]]; then
  echo "Mode: Core + profiles"
else
  echo "Mode: Core"
fi
echo "Includes: CodexMinimal core skills and bundled skill-local helpers"
if [[ "${#ACTIVE_PROFILES[@]}" -gt 0 ]]; then
  echo "Profiles: ${ACTIVE_PROFILES[*]}"
else
  echo "Profiles: none"
fi
echo "Plugin manifest: $ROOT_DIR/.codex-plugin/plugin.json"
if [[ "$TARGET" == "claude" || "$TARGET" == "all" ]]; then
  echo "Claude Code plugin manifest: $ROOT_DIR/.claude-plugin/plugin.json"
  echo "Note: QA hooks are installed only through the Claude Code plugin. See docs/claude-code-adapter.md."
fi
if [[ -n "$PROJECT_DIR" ]]; then
  echo "OpenCode QA plugin: $PROJECT_DIR/.opencode/plugins/codexminimal"
  echo "OpenCode commands: $PROJECT_DIR/.opencode/commands/codexminimal"
elif [[ "$TARGET" == "opencode" || "$TARGET" == "all" ]]; then
  echo "OpenCode QA plugin: $OPENCODE_HOME/plugins/codexminimal"
  echo "OpenCode commands: $OPENCODE_HOME/commands/codexminimal"
fi
