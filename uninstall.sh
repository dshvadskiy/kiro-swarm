#!/usr/bin/env bash
set -euo pipefail

AGENTS=(
  swarm-coordinator.json
  swarm-researcher.json
  swarm-worker.json
  swarm-verifier.json
)

MODE="global"
PROJECT_DIR="."

usage() {
  cat <<'EOF'
Uninstall the Kiro CLI /swarm skill and custom swarm agents.

Usage:
  uninstall.sh [OPTIONS]

Options:
  --global           Uninstall from ${KIRO_HOME:-$HOME/.kiro} (default)
  --project [DIR]    Uninstall from <DIR>/.kiro (defaults to current directory)
  -h, --help         Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --global)
      MODE="global"
      shift
      ;;
    --project)
      MODE="project"
      if [[ $# -gt 1 && "${2}" != -* ]]; then
        PROJECT_DIR="$2"
        shift 2
      else
        PROJECT_DIR="."
        shift
      fi
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Error: unknown option '$1'" >&2
      usage >&2
      exit 1
      ;;
  esac
done

if [[ "$MODE" == "global" ]]; then
  TARGET_DIR="${KIRO_HOME:-$HOME/.kiro}"
else
  if [[ ! -d "$PROJECT_DIR" ]]; then
    echo "Error: project directory '$PROJECT_DIR' does not exist" >&2
    exit 1
  fi
  TARGET_DIR="$(cd "$PROJECT_DIR" && pwd)/.kiro"
fi

removed=()

skill_file="$TARGET_DIR/skills/swarm/SKILL.md"
if [[ -e "$skill_file" || -L "$skill_file" ]]; then
  rm -f "$skill_file"
  removed+=("$skill_file")
fi

if [[ -d "$TARGET_DIR/skills/swarm" ]]; then
  rmdir "$TARGET_DIR/skills/swarm" 2>/dev/null || true
fi

for agent in "${AGENTS[@]}"; do
  agent_file="$TARGET_DIR/agents/${agent}"
  if [[ -e "$agent_file" || -L "$agent_file" ]]; then
    rm -f "$agent_file"
    removed+=("$agent_file")
  fi
done

if [[ ${#removed[@]} -eq 0 ]]; then
  echo "Nothing to remove in: $TARGET_DIR"
else
  echo "Removed kiro-swarm files from: $TARGET_DIR"
  for item in "${removed[@]}"; do
    echo "  - $item"
  done
fi
