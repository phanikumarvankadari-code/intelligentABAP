#!/bin/bash
# IntelligentABAP — VSP Tool (unified interface for VSP operations)
# Usage: ./scripts/vsp.sh <command> [options]
#   Commands:
#     start [mode]      - Start VSP (mode: focused, expert, hyperfocused; default: expert)
#     stop              - Stop VSP process
#     restart [mode]    - Stop and start VSP (default: expert)
#     status            - Check if VSP is running
#     logs [lines]      - Tail VSP logs (default: 20 lines)
#     kill              - Force kill VSP process

set -e

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_ROOT"

COMMAND="${1:-status}"
shift || true

# Helper functions
vsp_is_running() {
  pgrep -f "vibing-steampunk/build/vsp" > /dev/null 2>&1
}

vsp_get_pid() {
  pgrep -f "vibing-steampunk/build/vsp" || echo ""
}

vsp_check_prerequisites() {
  if [ ! -f "$PROJECT_ROOT/vibing-steampunk/build/vsp" ]; then
    echo "❌ VSP binary not found at vibing-steampunk/build/vsp"
    return 1
  fi

  if [ ! -f "$PROJECT_ROOT/.env" ]; then
    echo "❌ .env file not found"
    return 1
  fi

  return 0
}

# Commands
case "$COMMAND" in
  start)
    MODE="${1:-expert}"

    # Validate mode
    case "$MODE" in
      focused|expert|hyperfocused) ;;
      *)
        echo "❌ Invalid mode: $MODE"
        echo "Usage: $0 start [focused|expert|hyperfocused]"
        exit 1
        ;;
    esac

    # Check prerequisites
    if ! vsp_check_prerequisites; then
      exit 1
    fi

    # Load environment
    export $(grep "^SAP_" "$PROJECT_ROOT/.env" | xargs)
    export $(grep "^JIRA_\|^CONFLUENCE_" "$PROJECT_ROOT/.env" 2>/dev/null | xargs) || true
    export SAP_MODE="$MODE"

    # Verify SAP credentials
    if [ -z "$SAP_URL" ] || [ -z "$SAP_USER" ] || [ -z "$SAP_PASSWORD" ]; then
      echo "❌ Missing required SAP environment variables in .env"
      exit 1
    fi

    # Start process
    "$PROJECT_ROOT/vibing-steampunk/build/vsp" > /tmp/vsp.log 2>&1 &
    VSP_PID=$!

    sleep 2

    # Verify
    if kill -0 $VSP_PID 2>/dev/null; then
      echo "✅ VSP started (PID: $VSP_PID, Mode: $MODE)"
      exit 0
    else
      echo "❌ VSP failed to start"
      tail -5 /tmp/vsp.log 2>/dev/null || echo "No log available"
      exit 1
    fi
    ;;

  stop)
    if vsp_is_running; then
      PID=$(vsp_get_pid)
      kill $PID 2>/dev/null || true
      sleep 1

      if ! vsp_is_running; then
        echo "✅ VSP stopped (was PID: $PID)"
        exit 0
      else
        echo "⚠️ VSP still running, trying force kill..."
        kill -9 $PID 2>/dev/null || true
        sleep 1

        if vsp_is_running; then
          echo "❌ Failed to stop VSP"
          exit 1
        else
          echo "✅ VSP force stopped"
          exit 0
        fi
      fi
    else
      echo "ℹ️ VSP is not running"
      exit 0
    fi
    ;;

  restart)
    MODE="${1:-expert}"

    # Stop first
    if vsp_is_running; then
      echo "🛑 Stopping existing VSP..."
      PID=$(vsp_get_pid)
      kill -9 $PID 2>/dev/null || true
      sleep 1
    fi

    # Start fresh
    echo "🚀 Starting VSP in $MODE mode..."
    "$0" start "$MODE"
    ;;

  status)
    if vsp_is_running; then
      PID=$(vsp_get_pid)
      echo "✅ VSP is running (PID: $PID)"

      # Show SAP mode from logs if available
      if [ -f "/tmp/vsp.log" ]; then
        MODE=$(tail -50 /tmp/vsp.log 2>/dev/null | grep -i "mode" | tail -1 || echo "unknown")
        if [ -n "$MODE" ]; then
          echo "   Mode: $MODE"
        fi
      fi
      exit 0
    else
      echo "❌ VSP is not running"
      exit 1
    fi
    ;;

  logs)
    LINES="${1:-20}"

    if [ -f "/tmp/vsp.log" ]; then
      echo "📋 VSP Log (last $LINES lines):"
      echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
      tail -"$LINES" /tmp/vsp.log
      echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    else
      echo "❌ No log file found at /tmp/vsp.log"
      exit 1
    fi
    ;;

  kill)
    if vsp_is_running; then
      PID=$(vsp_get_pid)
      kill -9 $PID 2>/dev/null || true
      sleep 1

      if ! vsp_is_running; then
        echo "✅ VSP force killed (was PID: $PID)"
        exit 0
      else
        echo "❌ Failed to kill VSP"
        exit 1
      fi
    else
      echo "ℹ️ VSP is not running"
      exit 0
    fi
    ;;

  *)
    echo "Usage: $0 <command> [options]"
    echo ""
    echo "Commands:"
    echo "  start [mode]      - Start VSP (focused|expert|hyperfocused, default: expert)"
    echo "  stop              - Stop VSP process gracefully"
    echo "  restart [mode]    - Stop and start VSP (default: expert)"
    echo "  status            - Check if VSP is running"
    echo "  logs [lines]      - Tail VSP logs (default: 20 lines)"
    echo "  kill              - Force kill VSP process"
    echo ""
    exit 1
    ;;
esac
