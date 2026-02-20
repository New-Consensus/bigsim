#!/usr/bin/env bash
set -euo pipefail

PORT="${PORT:-3876}"

if command -v lsof >/dev/null 2>&1; then
  PIDS="$(lsof -ti tcp:${PORT} || true)"
  if [ -n "${PIDS}" ]; then
    echo "Killing process(es) on port ${PORT}: ${PIDS}"
    kill -9 ${PIDS} || true
  fi
else
  echo "Warning: lsof not found; skipping port cleanup for ${PORT}."
fi

echo "Starting dashboard on http://localhost:${PORT}"
next dev --port "${PORT}"
