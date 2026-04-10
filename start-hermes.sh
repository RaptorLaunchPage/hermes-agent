#!/bin/bash
# Hermes Workspace Startup Script
# Usage: cd hermes-agent && bash start-hermes.sh

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Set HERMES_HOME to local project .hermes (not global ~/.hermes)
export HERMES_HOME="$SCRIPT_DIR/.hermes"
echo "Using HERMES_HOME: $HERMES_HOME"

# Kill old processes (more specific patterns to avoid killing this script)
pkill -f "hermes.*gateway" 2>/dev/null
pkill -f "python.*fastapi_server" 2>/dev/null
pkill -f "node.*vite.*8686" 2>/dev/null
sleep 2

echo "Starting FastAPI Backend (8643)..."
cd "$SCRIPT_DIR"
HERMES_HOME="$SCRIPT_DIR/.hermes" nohup /usr/local/python/3.12.1/bin/python3 -m gateway.fastapi_server </dev/null >/tmp/fastapi.log 2>&1 &
sleep 3

echo "Starting Gateway (8642)..."
HERMES_HOME="$SCRIPT_DIR/.hermes" nohup "$SCRIPT_DIR/.venv/bin/hermes" gateway run </dev/null >/tmp/gw.log 2>&1 &
sleep 6

echo "Starting UI (8686)..."
cd "$SCRIPT_DIR/ui"
# Use FastAPI (8643) for all features - chat, sessions, jobs, skills, memory, config, trading
# Gateway (8642) is ONLY for messaging platforms
setsid bash -c "HERMES_AGENT_PATH='$SCRIPT_DIR' HERMES_API_URL='http://127.0.0.1:8643' HERMES_API_TOKEN='dev-key-123' node node_modules/.bin/vite dev --port 8686 --host 0.0.0.0" </dev/null >/tmp/ui.log 2>&1 &
sleep 15

# Check status
echo ""
echo "=============================================="
echo "  Hermes Workspace Ready!"
echo "=============================================="
netstat -tlnp 2>/dev/null | grep -q 8643 && echo "  ✓ FastAPI:  http://127.0.0.1:8643 (trading, sessions)" || echo "  ✗ FastAPI failed"
netstat -tlnp 2>/dev/null | grep -q 8642 && echo "  ✓ Gateway:  http://127.0.0.1:8642 (messaging)" || echo "  ✗ Gateway failed"
netstat -tlnp 2>/dev/null | grep -q 8686 && echo "  ✓ UI:       http://127.0.0.1:8686" || echo "  ✗ UI failed"
echo "=============================================="
echo ""
echo "Logs: /tmp/fastapi.log, /tmp/gw.log, /tmp/ui.log"