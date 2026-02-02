# Repository Split Plan

Split `beforeit-sim` into:
1. **Public**: `econsim` — The Julia economic simulator
2. **Private**: `crashlab-site` (or keep `beforeit-sim`) — The website/dashboard

---

## File Categorization

### → PUBLIC (`econsim`)

**Core Julia Source:**
```
src/econsim/
├── EconSim.jl              # Main module
├── credit.jl               # Credit system
├── initialize.jl           # Economy initialization
├── metrics.jl              # Metrics calculation
├── step.jl                 # Monthly simulation step
├── dynamics/
│   ├── firm_dynamics.jl
│   ├── inventory_dynamics.jl
│   ├── investment.jl
│   └── wage_dynamics.jl
├── markets/
│   ├── goods_market.jl
│   ├── job_search.jl
│   └── labor_market.jl
└── types/
    ├── bank.jl
    ├── commercial_bank.jl
    ├── economy.jl
    ├── firm.jl
    ├── fund.jl
    ├── government.jl
    ├── household.jl
    └── housing.jl
```

**Tests:**
```
test/
├── test_simulation.jl
├── test_labor_market.jl
├── test_types.jl
├── test_goods_market.jl
├── test_step.jl
├── test_initialization.jl
├── test_credit.jl
├── test_wage_dynamics.jl
├── test_inventory_dynamics.jl
└── validation/
    ├── test_batch_stability.jl
    └── test_shocks.jl
```

**Config:**
```
Project.toml              # Julia dependencies
Manifest.toml             # Julia lockfile
```

**Documentation:**
```
docs/
├── SUCCESS_CRITERIA.md   # Evaluation criteria
├── MODEL_DIAGRAM.md      # Model architecture
├── PARAMETERS.md         # Parameter documentation
├── FLOWS.md              # Money/goods flows
├── EXPERIMENTS.md        # Experiment logs
├── ABM_RESEARCH.md       # Research notes
├── BANKING_PLAN.md       # Banking system design
├── MODEL_AUDIT.md        # Audit notes
└── model-diagram.html    # Interactive diagram
```

**Root files:**
```
MISSION.md                # Why this exists (adapted from current)
SIMULATION_SPEC.md        # Full technical spec
test_stability.jl         # Stability test script
```

**Create new:**
```
README.md                 # New public-facing README
LICENSE                   # MIT license
```

---

### → PRIVATE (`crashlab-site` / `beforeit-sim`)

**Dashboard (Next.js):**
```
dashboard/                # Entire directory
├── src/
│   ├── app/
│   │   ├── page.tsx
│   │   ├── about/
│   │   ├── explained/
│   │   ├── methodology/
│   │   ├── simulate/
│   │   └── econsim/
│   ├── components/
│   └── lib/
├── public/
├── package.json
└── ...
```

**Server files (website-specific):**
```
src/econsim_server.jl     # HTTP API for dashboard
src/optimize.jl           # Optimization scripts
start-server.sh           # Server launch script
start-dashboard.sh        # Dashboard launch script
ecosystem.config.js       # PM2 config
```

**Placeholder dirs (currently empty):**
```
data/                     # Output data
notebooks/                # Jupyter notebooks
scenarios/                # Scenario configs
```

**Archive (historical):**
```
.archive/                 # Old BeforeIT experiments (can stay private or delete)
```

**Planning docs:**
```
STABILIZATION_PLAN.md     # Current tuning work (internal)
```

---

## Dependencies Between Repos

### Website → Simulator

The dashboard needs the simulator. Options:

**Option A: Git Submodule** (recommended)
```bash
# In crashlab-site:
git submodule add https://github.com/exzackley/econsim.git simulator
```
Then `start-server.sh` runs Julia from `simulator/`.

**Option B: Julia Pkg**
```julia
# In crashlab-site/Project.toml:
[deps]
EconSim = "..."  # Once registered, or via URL
```
Users can `Pkg.add(url="https://github.com/exzackley/econsim")`.

**Option C: Copy on Deploy**
CI/CD clones both repos and assembles.

**Recommendation:** Start with Option A (submodule). It's explicit and works well with existing structure.

---

## Execution Steps

### Step 1: Create the Public Repo

```bash
# Create new empty repo on GitHub
# Name: econsim
# Visibility: Public
# No README/LICENSE (we'll add them)
```

### Step 2: Extract Files

```bash
# From beforeit-sim directory
cd /Users/zvxy/repos/exzackley

# Create clean directory for public repo
mkdir econsim
cd econsim
git init

# Copy public files
cp -r ../beforeit-sim/src/econsim ./src/
cp -r ../beforeit-sim/test ./test/
cp -r ../beforeit-sim/docs ./docs/
cp ../beforeit-sim/Project.toml .
cp ../beforeit-sim/Manifest.toml .
cp ../beforeit-sim/SIMULATION_SPEC.md .
cp ../beforeit-sim/test_stability.jl .

# Create new files (use drafts below)
# - README.md (see draft)
# - LICENSE (MIT)
# - MISSION.md (adapt from current, remove website references)

# Initial commit
git add .
git commit -m "Initial commit: EconSim agent-based economic simulator"

# Push to GitHub
git remote add origin https://github.com/exzackley/econsim.git
git push -u origin main
```

### Step 3: Clean Up Private Repo

```bash
cd /Users/zvxy/repos/exzackley/beforeit-sim

# Remove files that moved to public
rm -rf src/econsim
rm -rf test
rm -rf docs
rm Project.toml Manifest.toml
rm SIMULATION_SPEC.md test_stability.jl

# Optionally rename repo
# On GitHub: Settings → Rename to crashlab-site

# Add submodule for simulator
git submodule add https://github.com/exzackley/econsim.git simulator

# Update paths in server files
# - start-server.sh: change paths to use simulator/
# - econsim_server.jl: update include paths

git add .
git commit -m "Split: Moved simulator to public repo, added as submodule"
git push
```

### Step 4: Update Server Paths

In `src/econsim_server.jl`, change includes to reference submodule:
```julia
# Old:
include("econsim/EconSim.jl")

# New:
include("../simulator/src/econsim/EconSim.jl")
```

Or better: Use Julia's module system properly:
```julia
using Pkg
Pkg.activate("../simulator")
using EconSim
```

---

## Public Repo Structure (Final)

```
econsim/
├── src/
│   └── econsim/
│       ├── EconSim.jl
│       ├── credit.jl
│       ├── initialize.jl
│       ├── metrics.jl
│       ├── step.jl
│       ├── dynamics/
│       ├── markets/
│       └── types/
├── test/
│   ├── test_*.jl
│   └── validation/
├── docs/
│   ├── SUCCESS_CRITERIA.md
│   ├── MODEL_DIAGRAM.md
│   └── ...
├── Project.toml
├── Manifest.toml
├── README.md
├── LICENSE
├── MISSION.md
└── SIMULATION_SPEC.md
```

---

## Private Repo Structure (Final)

```
crashlab-site/  (or beforeit-sim/)
├── simulator/           # Git submodule → econsim
├── dashboard/           # Next.js website
├── src/
│   ├── econsim_server.jl
│   └── optimize.jl
├── data/
├── notebooks/
├── scenarios/
├── .archive/
├── start-server.sh
├── start-dashboard.sh
├── ecosystem.config.js
├── MISSION.md           # Keep full website mission
├── STABILIZATION_PLAN.md
└── README.md            # Internal README
```

---

## Checklist

- [ ] Create `econsim` repo on GitHub (public)
- [ ] Copy public files
- [ ] Add LICENSE (MIT)
- [ ] Add README.md (see draft below)
- [ ] Adapt MISSION.md (remove website-specific content)
- [ ] Test: `julia --project=. -e 'include("test_stability.jl")'`
- [ ] Push to GitHub
- [ ] Update `beforeit-sim`: remove moved files
- [ ] Add submodule
- [ ] Update include paths
- [ ] Test dashboard still works
- [ ] Optionally rename `beforeit-sim` → `crashlab-site`

---

## Notes

- **Git history**: This approach doesn't preserve git history for the split files. If history matters, use `git filter-branch` or `git subtree split` instead.
- **Secrets**: Check for any `.env` files or secrets before making public. Current check: none found in simulator code.
- **Dependencies**: `BeforeIT` is a public Julia package. All deps in Project.toml are open source.
