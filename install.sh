#!/usr/bin/env bash
set -euo pipefail

# Anno for OpenClaw — installer script
# Usage: curl -fsSL https://raw.githubusercontent.com/evo-hydra/openclaw-anno/main/install.sh | bash

ANNO_SKILL_DIR="$HOME/.openclaw/skills/anno"
ANNO_PORT="${ANNO_PORT:-5213}"
ANNO_BASE_URL="${ANNO_BASE_URL:-http://localhost:$ANNO_PORT}"
SKILL_URL="https://raw.githubusercontent.com/evo-hydra/openclaw-anno/main/SKILL.md"

info()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
ok()    { printf '\033[1;32m==>\033[0m %s\n' "$*"; }
warn()  { printf '\033[1;33m==>\033[0m %s\n' "$*"; }
error() { printf '\033[1;31m==>\033[0m %s\n' "$*" >&2; }

# ── Step 1: Check for Anno ──────────────────────────────────────────────────

if command -v anno &>/dev/null; then
  ok "Anno is installed: $(anno --version 2>/dev/null || echo 'unknown version')"
else
  info "Anno not found. Installing via npm..."
  if command -v npm &>/dev/null; then
    npm install -g @evointel/anno --legacy-peer-deps
    ok "Anno installed"
  else
    error "npm not found. Install Node.js 18+ first: https://nodejs.org"
    exit 1
  fi
fi

# ── Step 2: Install the skill ───────────────────────────────────────────────

info "Installing Anno skill for OpenClaw..."
mkdir -p "$ANNO_SKILL_DIR"

if command -v anno &>/dev/null; then
  # Use anno setup if available (includes latest skill from npm package)
  anno setup openclaw
else
  # Fallback: download SKILL.md directly
  curl -fsSL "$SKILL_URL" -o "$ANNO_SKILL_DIR/SKILL.md"
  ok "Skill installed to $ANNO_SKILL_DIR/SKILL.md"
fi

# ── Step 3: Check if Anno server is running ─────────────────────────────────

if curl -sf "$ANNO_BASE_URL/health" &>/dev/null; then
  ok "Anno server is running at $ANNO_BASE_URL"
else
  warn "Anno server is not running."
  info "Start it with: anno start"
  info "Or run as a service — see: https://github.com/evo-hydra/openclaw-anno#keep-anno-running"
fi

# ── Done ────────────────────────────────────────────────────────────────────

echo ""
ok "Anno skill for OpenClaw is ready!"
echo ""
echo "  Next steps:"
echo "    1. Start Anno (if not running):  anno start"
echo "    2. Restart OpenClaw to pick up the new skill"
echo ""
echo "  Token savings: 93% average reduction on web page fetches."
echo "  Your LLM will automatically route web fetches through Anno."
echo ""
