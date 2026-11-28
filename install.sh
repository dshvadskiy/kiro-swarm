#!/usr/bin/env bash
set -euo pipefail

REPO="${KIRO_SWARM_REPO:-dshvadskiy/kiro-swarm}"
REF="${KIRO_SWARM_REF:-main}"
AGENTS=(
  swarm-coordinator.json
  swarm-researcher.json
  swarm-worker.json
  swarm-verifier.json
)

MODE="global"
PROJECT_DIR="."
LINK=false
VALIDATE=true

usage() {
  cat <<'EOF'
Install the Kiro CLI /swarm skill and custom swarm agents.

Usage:
  install.sh [OPTIONS]

Options:
  --global           Install globally to ${KIRO_HOME:-$HOME/.kiro} (default)
  --project [DIR]    Install to <DIR>/.kiro (defaults to current directory)
  --link             Symlink files from a local checkout instead of copying
  --no-validate      Skip `kiro-cli agent validate` checks
  -h, --help         Show this help message

Environment overrides:
  KIRO_HOME          Override global Kiro directory (default: ~/.kiro)
  KIRO_SWARM_REPO    GitHub repo when installing via curl (default: dshvadskiy/kiro-swarm)
  KIRO_SWARM_REF     Git branch/tag when installing via curl (default: main)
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
    --link)
      LINK=true
      shift
      ;;
    --no-validate)
      VALIDATE=false
      shift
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

SRC_DIR=""
TMP_DIR=""
cleanup() {
  if [[ -n "$TMP_DIR" && -d "$TMP_DIR" ]]; then
    rm -rf "$TMP_DIR"
  fi
}
trap cleanup EXIT

if [[ -n "${BASH_SOURCE[0]:-}" && -f "${BASH_SOURCE[0]}" ]]; then
  SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  if [[ -f "$SCRIPT_DIR/skills/swarm/SKILL.md" && -f "$SCRIPT_DIR/agents/swarm-coordinator.json" ]]; then
    SRC_DIR="$SCRIPT_DIR"
  fi
fi

if [[ -z "$SRC_DIR" ]]; then
  if [[ "$LINK" == true ]]; then
    echo "Error: --link requires running install.sh from a local checkout" >&2
    exit 1
  fi
  if ! command -v curl >/dev/null 2>&1; then
    echo "Error: curl is required to download kiro-swarm" >&2
    exit 1
  fi

  TMP_DIR="$(mktemp -d)"
  BASE_URL="https://raw.githubusercontent.com/${REPO}/${REF}"
  mkdir -p "$TMP_DIR/skills/swarm" "$TMP_DIR/agents"

  echo "Downloading kiro-swarm from ${REPO}@${REF}..."
  curl -fsSL "${BASE_URL}/skills/swarm/SKILL.md" -o "$TMP_DIR/skills/swarm/SKILL.md"
  for agent in "${AGENTS[@]}"; do
    curl -fsSL "${BASE_URL}/agents/${agent}" -o "$TMP_DIR/agents/${agent}"
  done
  SRC_DIR="$TMP_DIR"
fi

mkdir -p "$TARGET_DIR/skills/swarm" "$TARGET_DIR/agents"

install_file() {
  local src="$1"
  local dst="$2"
  if [[ "$LINK" == true ]]; then
    ln -sfn "$src" "$dst"
  else
    cp "$src" "$dst"
  fi
}

install_file "$SRC_DIR/skills/swarm/SKILL.md" "$TARGET_DIR/skills/swarm/SKILL.md"
for agent in "${AGENTS[@]}"; do
  install_file "$SRC_DIR/agents/${agent}" "$TARGET_DIR/agents/${agent}"
done

if [[ "$VALIDATE" == true ]]; then
  if command -v kiro-cli >/dev/null 2>&1; then
    for agent in "${AGENTS[@]}"; do
      kiro-cli agent validate --path "$TARGET_DIR/agents/${agent}"
    done
  else
    echo "Note: kiro-cli not found in PATH; skipping agent validation."
  fi
fi

echo ""
echo "Installed kiro-swarm into: $TARGET_DIR"
echo "  - $TARGET_DIR/skills/swarm/SKILL.md"
for agent in "${AGENTS[@]}"; do
  echo "  - $TARGET_DIR/agents/${agent}"
done
echo ""
echo "Next steps:"
echo "  1. Start Kiro and run /swarm <your task>"
echo "  2. Or launch the coordinator directly: kiro-cli --agent swarm-coordinator"
