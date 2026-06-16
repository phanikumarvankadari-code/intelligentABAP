#!/bin/bash
# IntelligentABAP — VSP MCP Server Start/Restart Script
# Wrapper around vsp.sh tool
# Usage: ./scripts/start-vsp.sh [mode] [--kill]
#   mode: focused, expert (default), or hyperfocused
#   --kill: kill existing VSP process before starting

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

MODE="${1:-expert}"
KILL_FLAG="${2:-}"

# Parse arguments
if [ "$MODE" = "--kill" ]; then
  MODE="expert"
  KILL_FLAG="--kill"
fi

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  VSP MCP Server Startup"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Stop if requested
if [ "$KILL_FLAG" = "--kill" ]; then
  "$PROJECT_ROOT/scripts/vsp.sh" stop > /dev/null 2>&1 || true
fi

# Show what we're about to do
echo "📝 Starting VSP in $MODE mode..."
echo ""

# Start VSP
if "$PROJECT_ROOT/scripts/vsp.sh" start "$MODE"; then
  echo ""
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "  ✅ Ready for pipeline execution"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo ""
  echo "To check status:"
  echo "  ./scripts/vsp.sh status"
  echo ""
  echo "To view logs:"
  echo "  ./scripts/vsp.sh logs 50"
  echo ""
  exit 0
else
  echo ""
  echo "❌ VSP failed to start"
  exit 1
fi
