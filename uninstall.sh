#!/usr/bin/env bash
set -euo pipefail

CODEX_HOME="${CODEX_HOME:-$HOME/.codex}"
OPENCODE_HOME="${OPENCODE_HOME:-$HOME/.config/opencode}"
CLAUDE_HOME="${CLAUDE_HOME:-${CLAUDE_CONFIG_DIR:-$HOME/.claude}}"
CODEX_SKILLS_DIR="$CODEX_HOME/skills"
OPENCODE_SKILLS_DIR="$OPENCODE_HOME/skills"
CLAUDE_SKILLS_DIR="$CLAUDE_HOME/skills"
MARKER_FILE=".codexminimal-owner"
FORCE_UNINSTALL="${CODEXMINIMAL_FORCE:-0}"
TARGET="${CODEXMINIMAL_TARGET:-codex}"
PROJECT_DIR="${CODEXMINIMAL_PROJECT:-}"

usage() {
  cat <<'EOF'
Usage: bash uninstall.sh [--target codex|opencode|claude|all] [--project <dir>]

Targets:
  codex     remove skills from $CODEX_HOME/skills (default)
  opencode  remove skills from $OPENCODE_HOME/skills
  claude    remove skills from $CLAUDE_HOME/skills
  all       remove from all three locations

Options:
  --project <dir>  remove OpenCode assets from <dir>/.opencode only

Environment:
  CODEXMINIMAL_TARGET  same as --target (default: codex)
  CODEXMINIMAL_PROJECT same as --project
  CODEX_HOME           Codex home (default: $HOME/.codex)
  OPENCODE_HOME        OpenCode config home (default: $HOME/.config/opencode)
  CLAUDE_HOME          Claude Code home (default: $CLAUDE_CONFIG_DIR or $HOME/.claude)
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

remove_from() {
  local skills_dir="$1"
  local target_dir

  if [[ -d "$skills_dir" ]]; then
    for target_dir in "$skills_dir"/*; do
      if [[ ! -e "$target_dir" ]]; then
        continue
      fi

      if [[ -f "$target_dir/$MARKER_FILE" || "$FORCE_UNINSTALL" == "1" ]]; then
        rm -rf "$target_dir"
      else
        echo "Skipping unmanaged skill: $target_dir"
      fi
    done
  fi
}

remove_opencode_assets() {
  local base="${1:-$OPENCODE_HOME}"
  local dest
  for dest in "$base/plugins/codexminimal" "$base/commands/codexminimal"; do
    if [[ ! -e "$dest" ]]; then
      continue
    fi
    if [[ -f "$dest/$MARKER_FILE" || "$FORCE_UNINSTALL" == "1" ]]; then
      rm -rf "$dest"
    else
      echo "Skipping unmanaged path: $dest"
    fi
  done
}

echo "Removing CodexMinimal (target: $TARGET) ..."

REMOVED_FROM=()
if [[ -n "$PROJECT_DIR" ]]; then
  remove_from "$PROJECT_DIR/.opencode/skills"
  remove_opencode_assets "$PROJECT_DIR/.opencode"
  REMOVED_FROM+=("$PROJECT_DIR/.opencode")
elif [[ "$TARGET" == "codex" || "$TARGET" == "all" ]]; then
  remove_from "$CODEX_SKILLS_DIR"
  REMOVED_FROM+=("$CODEX_SKILLS_DIR")
fi
if [[ -z "$PROJECT_DIR" && ( "$TARGET" == "opencode" || "$TARGET" == "all" ) ]]; then
  remove_from "$OPENCODE_SKILLS_DIR"
  remove_opencode_assets "$OPENCODE_HOME"
  REMOVED_FROM+=("$OPENCODE_SKILLS_DIR")
fi
if [[ -z "$PROJECT_DIR" && ( "$TARGET" == "claude" || "$TARGET" == "all" ) ]]; then
  remove_from "$CLAUDE_SKILLS_DIR"
  REMOVED_FROM+=("$CLAUDE_SKILLS_DIR")
fi

echo
echo "CodexMinimal removed from:"
for dir in "${REMOVED_FROM[@]}"; do
  echo "  $dir"
done
