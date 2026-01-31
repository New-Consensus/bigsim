# BeforeIT Economy Simulator

An economy simulator built on [BeforeIT.jl](https://github.com/bancaditalia/BeforeIT.jl) (Bank of Italy) with LLM-powered policy agents for stabilization.

## Goal

1. Build a stable baseline economy simulation
2. Add LLM "policymaker" agents that intervene to maintain stability
3. Introduce AI-driven mass layoffs
4. Test whether UBI and other policies can stabilize the economy

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                     BeforeIT.jl Core                        │
│  (Firms, Households, Banks, Government, Labor Market)       │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                    Policy Agent Layer                        │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐                   │
│  │   Fed    │  │ Treasury │  │ Business │                   │
│  │   LLM    │  │   LLM    │  │   LLM    │                   │
│  └──────────┘  └──────────┘  └──────────┘                   │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│               Scenario Knowledge Base                        │
│  (Markdown + YAML docs of past interventions)               │
└─────────────────────────────────────────────────────────────┘
```

## Project Structure

```
beforeit-sim/
├── src/
│   ├── baseline.jl       # Basic simulation setup
│   ├── policy_agent.jl   # LLM policy agent interface
│   └── scenarios.jl      # Scenario loading/saving
├── scenarios/            # Knowledge base of interventions
├── data/                 # Calibration data
├── notebooks/            # Jupyter notebooks for exploration
└── test/                 # Tests
```

## Setup

```bash
# Requires Julia 1.9+
julia --project=. -e 'using Pkg; Pkg.instantiate()'
```

## Usage

```julia
using BeforeIT
include("src/baseline.jl")

# Run basic simulation
results = run_baseline(periods=100)
```

## References

- [BeforeIT.jl Documentation](https://bancaditalia.github.io/BeforeIT.jl/)
- [BeforeIT Paper](https://arxiv.org/abs/2406.06042)
- New Consensus Mission for America
