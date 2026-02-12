#!/usr/bin/env bash
# Setup script for CrashLab / EconSim
# Installs Julia dependencies and dashboard dependencies.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "=== Installing Julia dependencies ==="
cd "$PROJECT_ROOT"
julia --project=. -e 'using Pkg; Pkg.instantiate()'

echo ""
echo "=== Installing dashboard dependencies ==="
cd "$PROJECT_ROOT/dashboard"
bun install

echo ""
echo "=== Setup complete ==="
