# BeforeIT Dashboard

Visual dashboard for the BeforeIT economic simulation.

## Quick Start

1. **Start the Julia server** (in one terminal):
   ```bash
   cd ~/repos/exzackley/beforeit-sim
   ./start-server.sh
   # Or manually:
   julia --project=. -e 'using Pkg; Pkg.instantiate()'
   julia --project=. src/server.jl
   ```

2. **Start the dashboard** (in another terminal):
   ```bash
   cd ~/repos/exzackley/beforeit-sim/dashboard
   npm run dev
   ```

3. Open http://localhost:3000

## Features

- **Single run visualization**: GDP, unemployment, government debt, policy settings over time
- **Batch runs**: Statistical analysis across multiple runs with percentile bands
- **Policy interventions**: Toggle simple rule-based policy to see its effects
- **Intervention markers**: Red dashed lines show when policies were applied

## Architecture

```
dashboard/          # Next.js frontend
├── src/
│   ├── app/page.tsx           # Main dashboard
│   ├── lib/api.ts             # API client
│   └── components/
│       ├── TimeSeriesChart.tsx
│       ├── PolicyPanel.tsx
│       ├── SimulationControls.tsx
│       └── BatchSummary.tsx

src/server.jl       # Julia HTTP API
```

## API Endpoints

- `GET /health` - Server health check
- `POST /simulate` - Run single simulation
- `POST /batch` - Run multiple simulations

## Tech Stack

- Next.js 15 + TypeScript
- Recharts for visualization
- Tailwind CSS for styling
- Julia HTTP.jl + JSON3.jl for backend
