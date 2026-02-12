#!/usr/bin/env bash
# Dev script for CrashLab / EconSim
# Starts both the Julia API server (port 8181) and the Next.js dashboard (port 3434).
# Ctrl+C kills both processes.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

API_PID=""
DASHBOARD_PID=""

cleanup() {
    echo ""
    echo "Shutting down..."
    if [ -n "$API_PID" ] && kill -0 "$API_PID" 2>/dev/null; then
        kill "$API_PID" 2>/dev/null
        echo "  Stopped API server (PID $API_PID)"
    fi
    if [ -n "$DASHBOARD_PID" ] && kill -0 "$DASHBOARD_PID" 2>/dev/null; then
        kill "$DASHBOARD_PID" 2>/dev/null
        echo "  Stopped dashboard (PID $DASHBOARD_PID)"
    fi
    exit 0
}

trap cleanup SIGINT SIGTERM

echo "=== Starting CrashLab dev environment ==="
echo ""

# Start Julia API server in background
echo "Starting API server on port 8181..."
cd "$PROJECT_ROOT"
julia --project=. src/econsim_server.jl &
API_PID=$!

# Start dashboard in background
echo "Starting dashboard on port 3434..."
cd "$PROJECT_ROOT/dashboard"
bun run dev &
DASHBOARD_PID=$!

echo ""
echo "API server PID: $API_PID"
echo "Dashboard PID:  $DASHBOARD_PID"
echo ""
echo "Press Ctrl+C to stop both."
echo ""

# Wait for either process to exit
wait -n "$API_PID" "$DASHBOARD_PID" 2>/dev/null

# If one exited, clean up the other
cleanup
