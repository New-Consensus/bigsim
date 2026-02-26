#!/usr/bin/env bash
# Generate a model inventory snapshot for the Cartographer outer loop.
# Outputs a markdown document summarizing everything the model currently has.

set -euo pipefail
REPO="$(cd "$(dirname "$0")/.." && pwd)"

echo "# BeforeIT-Sim Model Inventory Snapshot"
echo "Generated: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo ""

echo "## 1. Entity Registry ($(grep -c '^- id:' "$REPO/docs/registry/data/entities.yaml") entities)"
echo '```yaml'
cat "$REPO/docs/registry/data/entities.yaml"
echo '```'
echo ""

echo "## 2. Parameter Structs (376 parameters across 25 structs)"
echo ""
echo "### Struct inventory from spec:"
echo '```'
grep -E '^\| ' "$REPO/docs/PARAMETER_METADATA_SYSTEM_SPEC.md" | head -30
echo '```'
echo ""

echo "### Current parameter registry ($(wc -l < "$REPO/docs/registry/data/parameters.yaml") lines):"
echo '```yaml'
# Just the parameter IDs and classes, not the full file
grep -E '^\s+id:|^\s+class:|^\s+units:' "$REPO/docs/registry/data/parameters.yaml" | head -200
echo '```'
echo "(truncated — full file has $(grep -c '^\s\+id:' "$REPO/docs/registry/data/parameters.yaml") parameter entries)"
echo ""

echo "## 3. Rules Registry ($(grep -c '^- ' "$REPO/docs/registry/data/rules.yaml" || echo '?') entries)"
echo '```yaml'
grep -E '^- |^\s+id:|^\s+intent:|^\s+phase:' "$REPO/docs/registry/data/rules.yaml"
echo '```'
echo ""

echo "## 4. Flows Registry ($(grep -c '^- id:' "$REPO/docs/registry/data/flows.yaml") flows)"
echo '```yaml'
grep -E '^- id:|^\s+source_entity_id:|^\s+sink_entity_id:|^\s+instrument:' "$REPO/docs/registry/data/flows.yaml"
echo '```'
echo ""

echo "## 5. Invariants Registry ($(grep -c '^- id:' "$REPO/docs/registry/data/invariants.yaml" || echo '?') invariants)"
echo '```yaml'
grep -E '^- id:|^\s+description:' "$REPO/docs/registry/data/invariants.yaml"
echo '```'
echo ""

echo "## 6. Evidence Registry ($(grep -c '^- id:' "$REPO/docs/registry/data/evidence.yaml" || echo '?') evidence records)"
echo '```yaml'
grep -E '^- id:|^\s+title:' "$REPO/docs/registry/data/evidence.yaml"
echo '```'
echo ""

echo "## 7. Julia Source Structure"
echo '```'
find "$REPO/src" -name "*.jl" -exec wc -l {} \; | sort -rn | head -30
echo '```'
echo ""

echo "## 8. Simulation Step Phases (execution order)"
echo '```'
grep -n 'function.*phase!' "$REPO/src/econsim/step_phases.jl" 2>/dev/null || echo "(not found)"
echo '```'
echo ""

echo "## 9. What the Model Currently Captures (Summary)"
echo ""
echo "### Entities modeled:"
echo "- Households (worker households with employment, income, spending, saving, housing)"
echo "- Firms (private, contractor, government, self-employed, nonprofit, religious establishments)"
echo "- Banks (individual commercial banks + aggregate banking sector)"
echo "- Government (fiscal authority — taxes, transfers, spending)"
echo "- Federal Reserve (monetary policy, QE)"
echo "- Housing sector (rent, mortgages, prices)"
echo "- Stock market"
echo ""
echo "### Key mechanisms:"
echo "- Labor market (job search, hiring/firing, wages, COLA, unemployment)"
echo "- Goods market (production, inventory, pricing, demand allocation)"
echo "- Credit market (firm loans, household mortgages, bank capital)"
echo "- Fiscal policy (taxes, transfers, stimulus, automatic stabilizers)"
echo "- Monetary policy (fed funds rate, QE/QT)"
echo "- Housing market (prices, mortgages, foreclosures, rent)"
echo "- Stock market (valuations, dividends, wealth effects)"
echo "- Firm dynamics (entry, exit, growth, bankruptcy)"
echo ""
echo "### What is NOT modeled (known gaps):"
echo "- No geographic variation (no states, no regions, no metros)"
echo "- No demographics (no age, no race, no education levels)"
echo "- No international trade (closed economy)"
echo "- No distinct industry sectors beyond firm types"
echo "- No healthcare system"
echo "- No education system"
echo "- No immigration"
echo "- No climate/energy"
echo "- No technology adoption curves (beyond simple productivity growth)"
echo "- No criminal justice / incarceration"
echo "- No childcare / family structure"
echo "- No transportation infrastructure"
echo "- No media / information dynamics"
