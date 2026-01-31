#!/bin/bash
# Start the Julia simulation server for the dashboard

cd "$(dirname "$0")"

echo "Installing Julia dependencies..."
julia --project=. -e 'using Pkg; Pkg.instantiate()'

echo ""
echo "Starting BeforeIT simulation server..."
julia --project=. src/server.jl
