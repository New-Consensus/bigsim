#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

echo "[docs-freshness] Checking generated parameter reference"
CHECK=1 julia --project=. scripts/generate_parameter_reference.jl

echo "[docs-freshness] Checking generated registry docs"
CHECK=1 julia --project=. scripts/registry/generate_registry_docs.jl

echo "[docs-freshness] Generated docs are up to date"
