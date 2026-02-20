# BeforeIT Dashboard

Visual dashboard for the BeforeIT economic simulation.

## Quick Start

1. **Start the Julia server** (in one terminal):
   ```bash
   cd ~/repos/beforeit-sim
   julia --project=. -e 'using Pkg; Pkg.instantiate()'
   julia --project=. src/econsim_server.jl
   ```

2. **Start the dashboard** (in another terminal):
   ```bash
   cd ~/repos/beforeit-sim/dashboard
   npm run dev
   ```

3. Open http://localhost:3876

## Features

- **Single run visualization**: full macro, housing, banking, policy, and distribution charts
- **Simulation Health panel**: per-seed `TARGET / ACCEPTABLE / OUTLIER / HARD_FAIL` status + batch gates
- **Run tiers**:
  - `quick-smoke`: `1000` households, auto-scaled firms, `1` seed
  - `scale-smoke`: `20000 / 920`, `1` seed
  - `real-batch`: `20000 / 920`, `20` seeds
- **Batch gates**:
  - target pass fraction `>= 80%`
  - acceptable outliers `<= 1`
  - hard-limit violations `<= 0`
- **Outlier-first diagnostics**: severity-ordered seed table + outlier spotlight + recent-run comparison cards
- **New health indicators surfaced at-a-glance**: U-3/U-6 spread, firms in distress, bank stress/insolvency, foreclosures, Fed crisis-mode seed count

## Architecture

```
dashboard/          # Next.js frontend
├── src/
│   ├── app/simulate/page.tsx                # Simulator + Simulation Health UI
│   ├── components/SimulationHealthPanel.tsx # Health section
│   ├── lib/econsim-api.ts                   # API client (EconSim)
│   ├── lib/simulation-health.ts             # Tier/gate evaluation logic
│   └── components/
│       └── ... chart components

src/econsim_server.jl       # Julia HTTP API
```

## API Endpoints

- `GET /api/health` - Server health check
- `POST /api/simulate` - Run a simulation (single seed; health batches are composed client-side)
- `GET /api/presets` - List available presets

## Tech Stack

- Next.js 16 + TypeScript
- Recharts for visualization
- Tailwind CSS for styling
- Julia HTTP.jl + JSON3.jl for backend
