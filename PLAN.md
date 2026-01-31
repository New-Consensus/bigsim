# BeforeIT Simulation - Continuation Plan

*Written 2025-01-30 for pickup in fresh context*

---

## What Exists

A working Julia-based economic simulation using Bank of Italy's BeforeIT.jl:

```
beforeit-sim/
├── src/
│   ├── baseline.jl      # Basic simulation setup (working)
│   ├── policy_agent.jl  # LLM interface stub (partial)
│   └── stabilizer.jl    # Full stabilization loop (working)
├── Project.toml         # Julia deps (BeforeIT.jl)
└── Manifest.toml
```

### What Works Now

1. **Basic simulation** (`baseline.jl`)
   - `run_baseline(periods=40)` runs 10-year sim
   - Uses Austria 2010 Q1 calibration
   - Tracks GDP, unemployment

2. **Stabilizer loop** (`stabilizer.jl`)
   - `run_with_stabilization(periods=200, policy_fn=simple_policy)`
   - Periodic stability checks (unemployment, GDP growth)
   - `simple_policy()` - rule-based intervention (lower rates, stimulus)
   - Returns history array + interventions list

3. **Policy levers defined:**
   - interest_rate, income_tax, corporate_tax, vat
   - unemployment_benefit, stimulus

### Key Discovery

BeforeIT has a **structural unemployment floor ~13%** due to how worker agents are allocated. Targets adjusted accordingly:
- "Healthy" unemployment: 12-18% (not the usual 4-6%)
- This is a limitation of the model, not a bug

---

## Next Steps (Prioritized)

### PHASE 1: Visual Dashboard ✅ COMPLETE

**Goal:** See what's happening before wiring up LLMs

**Status:** Implemented 2025-01-30

Build a Next.js dashboard that visualizes:
1. Time-series of a single run (10-50 years)
   - GDP over time
   - Unemployment rate
   - Government spending & debt
   - Current policy settings (interest rate, taxes)

2. Aggregate view of batch runs
   - Run N simulations
   - Show mean ± std deviation
   - Identify failure modes

**Architecture:**

```
dashboard/                # Next.js app
├── app/
│   ├── page.tsx         # Main dashboard
│   └── api/
│       └── simulate/
│           └── route.ts # Calls Julia, returns JSON
├── components/
│   ├── TimeSeriesChart.tsx
│   ├── BatchSummary.tsx
│   └── PolicyPanel.tsx
└── lib/
    └── simulation.ts    # HTTP calls to Julia server
```

**Julia additions:**

```julia
# src/server.jl - HTTP API for dashboard
using HTTP, JSON3

function handle_simulate(req)
    params = JSON3.read(req.body)
    result = run_with_stabilization(
        periods = get(params, "periods", 100),
        policy_fn = get(params, "use_policy", false) ? simple_policy : nothing
    )
    
    # Return time-series data
    return JSON3.write(Dict(
        "history" => result.history,
        "interventions" => result.interventions,
        "final" => result.final
    ))
end
```

**Key charts:**
- Line chart: GDP over time (with/without interventions overlay)
- Line chart: Unemployment rate over time
- Area chart: Government debt accumulation
- Heatmap: Policy settings over time
- For batches: Fan chart showing percentile bands

**Tech choices:**
- Recharts or Tremor for charts (simple, React-friendly)
- TanStack Query for data fetching
- Tailwind for styling

---

### PHASE 2: LLM Policy Agent

**After** dashboard works, wire up actual LLM calls.

Modify `stabilizer.jl`:
```julia
function llm_policy(snapshot, issues)
    prompt = format_snapshot_for_llm(snapshot, issues)
    response = call_anthropic(prompt)  # Uses ANTHROPIC_API_KEY
    changes = parse_policy_response(response)
    return changes
end
```

System prompt already drafted in `policy_agent.jl`.

**LLM response format:**
```json
{
  "reasoning": "Unemployment rising, lowering rates to stimulate hiring",
  "changes": {
    "interest_rate": 0.02,
    "stimulus": 1.05
  }
}
```

---

### PHASE 3: AI Layoff Shocks

Add scenario where employment suddenly drops (simulating AI displacement):

```julia
function apply_layoff_shock!(model; fraction=0.2)
    # Reduce employment at firms by fraction
    for i in 1:length(model.firms.N_i)
        model.firms.N_i[i] *= (1 - fraction)
    end
end
```

Then test: Can LLM policy agent + UBI stabilize the economy after 20% layoffs?

---

## Running the Current Code

```bash
cd ~/repos/exzackley/beforeit-sim

# Interactive Julia
julia --project=.

# In Julia REPL:
include("src/stabilizer.jl")
result = run_with_stabilization(periods=200, policy_fn=simple_policy, verbose=true)
```

---

## Questions to Answer with Dashboard

1. Is the economy stable without intervention? (baseline)
2. Does simple_policy actually help or hurt?
3. What does a typical 50-year trajectory look like?
4. How much variance is there between runs?
5. What triggers instability?

---

## Notes

- BeforeIT is quarterly (4 periods = 1 year)
- Austria calibration has 62 firms, 8,412 labor force
- GDP starts ~7.3M, grows slowly
- Model is stochastic - each run differs slightly

---

## How to Run

```bash
# Terminal 1: Start Julia server
cd ~/repos/exzackley/beforeit-sim
./start-server.sh
# Or: julia --project=. src/server.jl

# Terminal 2: Start dashboard
cd ~/repos/exzackley/beforeit-sim/dashboard
npm run dev

# Open http://localhost:3000
```

*Pick up here: Phase 2 (LLM Policy Agent) - wire up actual LLM calls to replace simple_policy.*
