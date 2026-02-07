# Design: Occupation-Differentiated Wage Dynamics

**Status:** Design (not yet implemented)  
**Date:** 2026-02-07  
**Author:** CrashLab Team  

## Table of Contents

1. [Motivation](#1-motivation)
2. [Current State](#2-current-state)
3. [Proposed Mechanism — Skill-Biased Wage Growth](#3-proposed-mechanism--skill-biased-wage-growth)
4. [Interaction with AI Scenarios](#4-interaction-with-ai-scenarios)
5. [Implementation Plan](#5-implementation-plan)
6. [Calibration Targets](#6-calibration-targets)
7. [Migration Path](#7-migration-path)
8. [Open Questions](#8-open-questions)

---

## 1. Motivation

### The Core Problem

In the real US economy (1979–2013), wage growth diverged dramatically by position in the income distribution:

| Group | Real Wage Growth (1979–2013) | Annual Rate |
|-------|------------------------------|-------------|
| Top 1% | +138% | ~2.6%/yr |
| 90th percentile | ~50–60% | ~1.2–1.4%/yr |
| 50th percentile (median) | ~15% | ~0.4%/yr |
| 10th percentile | ~5% | ~0.15%/yr |
| Bottom 90% overall | +15% | ~0.4%/yr |

Key empirical facts:
- **90/50 wage ratio** widened from ~2.0 (1979) to ~3.0 (2010s)
- **50/10 wage ratio** grew from ~2.5 to ~3.0+
- **College wage premium**: 40% in 1980 → 80% by 2000, then plateau
- **Productivity-wage gap**: productivity +60% since 1980, median wages +15%
- The gap flowed to capital owners and top earners
- **Recent reversal** (2014–2024): bottom 10th grew fastest due to tight labor markets and minimum wage increases

### Why CrashLab Needs This

The current model applies **uniform** wage growth — all workers experience the same COLA, the same labor-market pressure, and the same posted-wage adjustments. This means:

1. **Wage inequality stays frozen at init**: The initial distribution from occupation wages never evolves
2. **No productivity-wage divergence**: Top earners can't capture disproportionate productivity gains
3. **AI impact is blunted**: Without differentiated wage dynamics, AI disruption just destroys jobs — it can't also compress wages for exposed occupations while boosting wages for complementary ones
4. **The key narrative is missing**: CrashLab's story should be that AI *accelerates* an already-ongoing divergence, not creates one from scratch

---

## 2. Current State

### 2.1 Wage Mechanics Overview

Wages in CrashLab are determined by a **multi-layered system** where several mechanisms stack:

#### Layer 1: Initialization (calibration.jl, initialize.jl)

Each household is assigned an **occupation** (SOC major group, 23 types) with calibrated wage distributions:
- `assign_occupation()` draws from employment-share-weighted distribution
- `get_occupation_wage()` generates a log-normal wage from the occupation's 10th/50th/90th percentile data
- Initial wages are scaled by `wage_scale` parameter and sector multipliers (govt 0.90×, nonprofit 0.85×, religious 0.70×)

This creates **initial** wage dispersion: a Management worker (SOC 11, median $103K) starts at a very different wage than a Food Prep worker (SOC 35, median $27K).

#### Layer 2: Job Search Wage Posting (markets/job_search.jl)

The **primary wage growth mechanism**. Each step:
1. Employed workers search with 10% probability, sample 3 firms
2. Workers quit if they find a wage ≥ 10% above their current wage
3. Firms adjust `posted_wage` based on turnover rate, applicant count, and labor market tightness
4. Existing employee wages (`wage_offer`) catch up to `posted_wage` at 30%/month

**Key constraint — margin-gated sustainable growth cap:**
```
base_sustainable_rate = 0.0015  # 0.15%/month ≈ 1.8%/yr
effective_rate = margin < 0 ? 0.0 :
                 margin < 0.10 ? base_rate * (margin/0.10) :
                 base_rate
```
This caps posted wage growth at ~1.8%/yr even in tight markets, preventing wage-price spirals.

#### Layer 3: Labor Market Tightness (dynamics/wage_dynamics.jl)

`update_wages!()` applies a **secondary** wage adjustment:
- Below natural rate (5%): upward pressure proportional to gap, margin-gated
- Above natural rate + 2pp: downward pressure, doubled for unprofitable firms
- 0–2pp buffer around natural rate: no adjustment

#### Layer 4: COLA (step.jl, Phase 6b)

Cost-of-living adjustment for institutional wage stickiness:
- Target: 3.6%/yr (0.003/month)
- Scales with unemployment: 30% of normal when unemployment > 10%
- **Margin-gated**: No COLA for firms with margin ≤ 0%, graduated up to `cola_margin_threshold` (10%)
- Applied only to private-sector firms (govt/nonprofit/religious use sector anchoring)

#### Layer 5: Sector Anchoring (dynamics/wage_dynamics.jl)

Non-private sector wages are anchored to market rates:
- Government: 90% of private average, 4%/month adjustment
- Nonprofit: 85%, 10%/month adjustment
- Religious: 70%, 5%/month adjustment

### 2.2 What's Missing

**All five layers are occupation-blind.** After initialization:

1. **COLA** is uniform — a janitor and a CEO get the same 3.6%/yr institutional floor
2. **Job search** is occupation-blind — workers sample random firms, not within-occupation firms
3. **Wage posting** responds to aggregate labor market tightness, not occupation-specific supply/demand
4. **Tightness adjustment** uses economy-wide unemployment, not occupation-specific rates
5. **Sector anchoring** differentiates by sector, not by skill level within sector

The occupation field on `Household` (`h.occupation`) and the AI exposure score (`h.ai_exposure`) are set at init but **never used again** in wage dynamics. The `Firm.occupation_mix` field is similarly inert after init.

### 2.3 Current Wage Flow Diagram

```
Init: occupation → log-normal wage draw
  ↓
Each Step:
  Job Search (±0.5%/month, margin-gated)     ← UNIFORM across occupations
  + Wage Tightness Adjustment (±0.3%/month)   ← UNIFORM
  + COLA (0.3%/month, margin-gated)           ← UNIFORM  
  + Sector Anchoring (govt/nonprofit only)     ← By sector, not occupation
  = Final wage
```

All workers in a given firm get the **same** wage_offer regardless of occupation. The model has no concept of within-firm wage differentiation by occupation/skill.

---

## 3. Proposed Mechanism — Skill-Biased Wage Growth

### 3.1 Core Idea

Rather than uniform wage growth, each occupation tier receives a different **share of productivity gains**. This directly models the empirical phenomenon of skill-biased technological change (SBTC): technology complements high-skill workers (making them more productive and valuable) while substituting for middle-skill routine workers.

### 3.2 Occupation Tiers

Group the 23 SOC codes into three tiers using the existing `soc_to_macro.csv` crosswalk as a starting point, then further classify by skill/wage level:

#### Tier 1: High-Skill / Knowledge Workers
**Productivity gain multiplier: 1.5–2.0×**

| Macro Category | SOC Codes | Median Wage | Rationale |
|---|---|---|---|
| Management & Professional | 11, 13, 15, 17, 19, 23 | $72K–$126K | Technology complements; capture rents from scarce skills |
| Healthcare Practitioners | 29 | $77K | Credentialed, supply-constrained |

These workers **capture more than their share** of productivity gains because:
- Technology amplifies their output (a programmer with AI writes 3× more code)
- Globalization creates winner-take-all markets for cognitive skills
- Credentialing restricts supply (law, medicine, engineering)

#### Tier 2: Mid-Skill / Routine Workers  
**Productivity gain multiplier: 0.5–0.8×**

| Macro Category | SOC Codes | Median Wage | Rationale |
|---|---|---|---|
| Office & Administrative | 43 | $40K | Directly automated by software |
| Production | 51 | $39K | Offshored + automated |
| Sales & Related | 41 | $34K | E-commerce reduces need |
| Education & Library | 25 | $57K | Relatively protected but budget-constrained |
| Arts/Media | 27 | $59K | Highly exposed to AI/digital disruption |

These are the **squeezed middle**: their tasks are routine enough to be automated or offshored, but not low-enough paid to be protected by minimum wage floors.

#### Tier 3: Low-Skill / Service Workers
**Productivity gain multiplier: 0.2–0.5×**

| Macro Category | SOC Codes | Median Wage | Rationale |
|---|---|---|---|
| Food Prep & Serving | 35 | $27K | Low pay, but hard to automate (physical) |
| Healthcare Support | 31 | $34K | Hands-on care, growing demand |
| Building & Grounds | 37 | $32K | Physical, local, hard to offshore |
| Personal Care | 39 | $32K | In-person service |
| Community & Social Service | 21 | $50K | Mission-driven, budget-constrained |
| Farming/Forestry | 45 | $31K | Physical labor |
| Transportation | 53 | $37K | Physical but AI-exposed (autonomous vehicles) |
| Protective Service | 33 | $47K | Public sector, stable |
| Construction & Trades | 47, 49 | $51K | Physical, local, supply-constrained |
| Military | 55 | $48K | Government-set wages |

These workers see **stagnant real wages** because:
- Near minimum wage floor limits downward movement but also upward pressure
- Tasks require physical presence (can't offshore) but have large labor supply
- Employer market power (monopsony) in service industries

### 3.3 The Mechanism: Differentiated Productivity Pass-Through

Currently, productivity grows uniformly at `productivity_params.base_growth_rate` (0.025%/month ≈ 0.3%/yr). The proposed change:

**Keep firm-level productivity growth uniform, but differentiate how much of that growth flows to worker wages by occupation tier.**

```
occupation_wage_growth[tier] = base_productivity_growth × tier_pass_through_rate[tier]
```

Where `tier_pass_through_rate` is:
- **Tier 1 (High)**: 1.5–2.0 — these workers capture more than 100% of productivity growth (the excess comes from redistribution away from mid/low tiers, plus capital share shift)
- **Tier 2 (Mid)**: 0.5–0.8 — squeezed, getting less than their share
- **Tier 3 (Low)**: 0.2–0.5 — stagnant, anchored by minimum wage and labor surplus

This produces the real-world pattern:
```
Productivity growth: 0.3%/yr (current model calibration)
  Tier 1 wage growth: 0.3% × 1.7 = 0.51%/yr real ≈ 1.5%/yr nominal (with 1% inflation)
  Tier 2 wage growth: 0.3% × 0.6 = 0.18%/yr real ≈ 0.3%/yr nominal  
  Tier 3 wage growth: 0.3% × 0.3 = 0.09%/yr real ≈ 0.0%/yr nominal
```

**With the higher productivity calibration needed for realistic growth (0.15%/month ≈ 1.8%/yr):**
```
Productivity growth: 1.8%/yr
  Tier 1 wage growth: 1.8% × 1.7 = 3.06%/yr real → ~5% nominal
  Tier 2 wage growth: 1.8% × 0.6 = 1.08%/yr real → ~3% nominal
  Tier 3 wage growth: 1.8% × 0.3 = 0.54%/yr real → ~2.5% nominal (COLA floor)
```

### 3.4 Where It Plugs In: Occupation-Differentiated COLA

The cleanest insertion point is **Phase 6b (COLA)**, which already represents institutional wage growth. Instead of applying a uniform COLA rate, apply an occupation-tier-weighted rate:

**Current (uniform):**
```julia
# In step.jl, Phase 6b:
for f in active_firms
    if f.sector in (:private, :contractor, :self_employed)
        f.wage_offer *= (1.0 + effective_cola)
        f.posted_wage *= (1.0 + effective_cola)
    end
end
```

**Proposed (occupation-differentiated):**
```julia
# In step.jl, Phase 6b:
for f in active_firms
    if f.sector in (:private, :contractor, :self_employed)
        # Firm's effective COLA is weighted average of its workers' tier rates
        tier_cola = compute_firm_tier_cola(f, households, occupation_tier_map, 
                                           base_cola_rate, tier_pass_through)
        f.wage_offer *= (1.0 + tier_cola * cola_scale)
        f.posted_wage *= (1.0 + tier_cola * cola_scale)
    end
end
```

But crucially, we also need **per-worker wage differentiation** (see §3.5).

### 3.5 Within-Firm Wage Differentiation

The current model has a **single wage** per firm (`wage_offer`). All employees at the same firm earn the same. This is the biggest structural limitation.

**Two options:**

#### Option A: Per-Worker Wages (Preferred)

Add a concept of **occupation-adjusted wages** where each worker's actual wage accounts for their occupation tier:

```
h.wage = firm.base_wage_offer × occupation_wage_multiplier[h.occupation_tier]
```

The firm still has a `base_wage_offer` that responds to market conditions, but individual workers get a multiplier based on their occupation. Over time, the high-tier multiplier grows while the low-tier multiplier shrinks.

**Pros:** Directly models within-firm inequality (accurate), enables tracking individual wage trajectories  
**Cons:** Breaks the simple `f.wage_offer` model, requires changes to hiring/wage payment

#### Option B: Tier-Specific COLA Only (Simpler)

Keep the single-wage-per-firm model but apply different COLA rates when updating **household wages** in Phase 8 (Wage Payment):

```
h.wage = f.wage_offer * (1.0 + tier_cola_adjustment[h.occupation_tier])
```

**Pros:** Minimal structural change, backwards compatible  
**Cons:** Wage divergence would be slow (only COLA-driven), can't capture full range of mechanisms

#### Recommendation: Option A (Per-Worker Wages)

The cleaner long-term architecture is per-worker wages. This requires:
1. A `base_wage` concept on firms (replaces uniform `wage_offer`)
2. An `occupation_wage_multiplier` that maps tier → multiplier
3. Updating the wage payment loop (Phase 8) to use `firm.base_wage * multiplier[h.tier]`
4. Updating job search to compare occupation-appropriate wages

### 3.6 Labor Market Tightness by Tier

The current model calculates a single economy-wide tightness ratio. The proposed system would also compute **tier-specific tightness**:

```
tier_tightness[t] = vacancies_needing_tier_t / unemployed_in_tier_t
```

This enables the key dynamic: when AI displaces mid-tier workers, they flood the labor market for mid/low-tier jobs, depressing wages there, while high-tier workers remain scarce and their wages rise.

---

## 4. Interaction with AI Scenarios

### 4.1 Current AI Data

Each household already has:
- `h.occupation`: SOC code (1–23)
- `h.ai_exposure`: Score 0–1 (from calibration data)

Each occupation in `occupations.csv` has an `ai_exposure` column. The highest-exposed occupations are:

| SOC | Occupation | AI Exposure | Tier |
|-----|-----------|-------------|------|
| 43 | Office & Administrative | 0.72 | Mid |
| 13 | Business & Financial | 0.68 | High |
| 15 | Computer & Mathematical | 0.58 | High |
| 17 | Architecture & Engineering | 0.52 | High |
| 51 | Production | 0.52 | Mid |
| 23 | Legal | 0.46 | High |
| 27 | Arts/Media | 0.45 | Mid |
| 19 | Life/Physical Science | 0.43 | High |
| 41 | Sales | 0.42 | Mid |

### 4.2 The AI-Wage Interaction

This is CrashLab's key narrative. The differentiated wage system creates the **baseline divergence** (wages already spreading apart), and then AI **accelerates it**:

#### Pre-AI Period (simulation years 0–20):
- Tier 1 wages grow at ~1.5%/yr real (capturing productivity gains)
- Tier 2 wages grow at ~0.3%/yr real (squeezed)
- Tier 3 wages grow at ~0%/yr real (stagnant)
- 90/50 ratio: 2.5 → 2.8

#### AI Disruption (years 20–40):
For each occupation, AI has two effects:

1. **Wage pressure**: High-AI-exposure occupations face downward wage pressure
   ```
   ai_wage_pressure[occ] = -ai_shock_magnitude × ai_exposure[occ]
   ```
   
2. **Job displacement**: High-AI-exposure occupations face increased layoffs
   ```
   ai_displacement_rate[occ] = base_displacement × ai_exposure[occ]
   ```

3. **Complementarity bonus**: Some high-skill workers become MORE productive with AI
   ```
   ai_complement_bonus[occ] = complement_rate × (1 - ai_exposure[occ]) × skill_tier[occ]
   ```
   Management (SOC 11) has low exposure (0.32) and high skill → big complementarity bonus.

**The cross-cutting dynamics:**
- Office/Admin (Tier 2, exposure 0.72): Massive job loss + wage pressure → unemployment
- Computer/Math (Tier 1, exposure 0.58): High exposure but also high complementarity → net wage gain for survivors, but many displaced
- Food Prep (Tier 3, exposure 0.26): Low exposure → jobs safe, but wages don't rise because displaced mid-tier workers compete for these jobs
- Management (Tier 1, exposure 0.32): Low exposure + high skill → pure wage gains from AI productivity boost

### 4.3 Cascading Effects

The wage tier system makes AI's effects cascade realistically:

1. **AI displaces mid-tier workers** (office, production, sales)
2. **Displaced workers search downward** — they compete for low-tier jobs
3. **Low-tier wages face extra downward pressure** from oversupply
4. **High-tier wages accelerate upward** — fewer competitors, AI makes them more productive
5. **Consumption inequality widens** — high earners save more (lower MPC), demand softens
6. **Firms see lower demand** → more layoffs → deflationary spiral (except for luxury goods)

This is exactly the story CrashLab needs to tell.

---

## 5. Implementation Plan

### 5.1 New Data Structures

#### New: `OccupationTierParams` (in `types/economy.jl`)

```julia
"""
Parameters for occupation-tier-based wage dynamics.
Controls how productivity gains are distributed across skill tiers.
"""
@kwdef struct OccupationTierParams
    # Enable/disable (backward compat)
    enable_tier_wages::Bool = false
    
    # Tier definitions: which SOC codes belong to which tier
    # Default mapping based on skill/education requirements
    tier_1_soc_codes::Vector{Int} = [11, 13, 15, 17, 19, 23, 29]  # High-skill
    tier_2_soc_codes::Vector{Int} = [25, 27, 41, 43, 51]           # Mid-skill
    # Tier 3 = everything else (21, 31, 33, 35, 37, 39, 45, 47, 49, 53, 55)
    
    # Productivity pass-through rates by tier
    # How much of base productivity growth flows to this tier's wages
    tier_1_pass_through::Float64 = 1.70   # 170% of productivity growth
    tier_2_pass_through::Float64 = 0.60   # 60% of productivity growth
    tier_3_pass_through::Float64 = 0.30   # 30% of productivity growth
    
    # Initial wage multipliers by tier (relative to firm base wage)
    # These establish within-firm wage inequality at init
    tier_1_wage_mult::Float64 = 2.20    # High-skill workers earn 2.2× base
    tier_2_wage_mult::Float64 = 1.00    # Mid-skill workers earn base
    tier_3_wage_mult::Float64 = 0.65    # Low-skill workers earn 0.65× base
    
    # Annual multiplier drift rates (how fast the multipliers change)
    # Positive = multiplier grows, negative = multiplier shrinks
    tier_1_drift::Float64 = 0.003    # +0.3%/month → multiplier grows over time
    tier_2_drift::Float64 = -0.001   # -0.1%/month → slowly squeezed
    tier_3_drift::Float64 = -0.001   # -0.1%/month → anchored near minimum
    
    # Minimum wage floor (fraction of economy-wide median wage)
    min_wage_floor_ratio::Float64 = 0.40  # No one earns less than 40% of median
    
    # AI interaction parameters
    ai_wage_pressure_rate::Float64 = 0.002   # Monthly wage pressure per unit AI exposure
    ai_complement_bonus_rate::Float64 = 0.001 # Monthly bonus for AI-complementary high-skill
    ai_displacement_base::Float64 = 0.005    # Base monthly displacement rate during AI shock
end
```

#### Modified: `Household` (in `types/household.jl`)

Add:
```julia
    # Occupation Tier (computed from occupation SOC code)
    occupation_tier::Int = 2               # 1=high-skill, 2=mid-skill, 3=low-skill
    occupation_wage_multiplier::Float64 = 1.0  # Current wage multiplier for this worker's tier
```

#### Modified: `Firm` (in `types/firm.jl`)

Add:
```julia
    # Per-tier wage tracking (for within-firm wage differentiation)
    base_wage::Float64 = 10.0             # Base wage (mid-skill reference)
    tier_wage_multipliers::Vector{Float64} = [2.2, 1.0, 0.65]  # [tier1, tier2, tier3]
```

### 5.2 New Functions

#### `src/econsim/dynamics/occupation_wages.jl` (new file)

```julia
"""
    assign_occupation_tier(soc_code::Int, params::OccupationTierParams) -> Int

Map SOC code to occupation tier (1=high, 2=mid, 3=low).
"""
function assign_occupation_tier(soc_code::Int, params::OccupationTierParams)
    soc_code in params.tier_1_soc_codes && return 1
    soc_code in params.tier_2_soc_codes && return 2
    return 3  # Default to low-skill
end

"""
    compute_worker_wage(firm::Firm, household::Household) -> Float64

Compute occupation-adjusted wage for a specific worker at a firm.
"""
function compute_worker_wage(firm::Firm, household::Household)
    tier = household.occupation_tier
    multiplier = tier <= length(firm.tier_wage_multipliers) ? 
                 firm.tier_wage_multipliers[tier] : 1.0
    return firm.base_wage * multiplier
end

"""
    apply_tier_wage_growth!(firms, households, params, productivity_growth, cola_base)

Apply differentiated wage growth by occupation tier.
Called in Phase 6b (COLA) to replace uniform COLA.
"""
function apply_tier_wage_growth!(
    firms::Vector{Firm}, 
    households::Vector{Household},
    tier_params::OccupationTierParams,
    productivity_growth::Float64,
    cola_base_rate::Float64,
    unemployment_rate::Float64
)
    pass_through = [
        tier_params.tier_1_pass_through,
        tier_params.tier_2_pass_through, 
        tier_params.tier_3_pass_through
    ]
    
    for f in firms
        if f.sector ∉ (:private, :contractor, :self_employed)
            continue
        end
        
        # Margin gate (same as current COLA)
        f_revenue = max(f.revenue, 1.0)
        f_margin = f.profit / f_revenue
        if f_margin <= 0.0
            continue  # Unprofitable firms skip wage growth
        end
        margin_scale = clamp(f_margin / 0.10, 0.0, 1.0)
        
        # Update each tier's multiplier
        for tier in 1:3
            # Tier-specific growth = COLA_base × pass_through[tier]
            tier_growth = cola_base_rate * pass_through[tier]
            
            # Apply margin gate
            tier_growth *= margin_scale
            
            # Scale by labor market conditions (same as current COLA scaling)
            if unemployment_rate > 0.10
                tier_growth *= 0.30
            elseif unemployment_rate > 0.06
                tier_growth *= 1.0 - 0.70 * (unemployment_rate - 0.06) / 0.04
            end
            
            # Update multiplier
            if tier <= length(f.tier_wage_multipliers)
                f.tier_wage_multipliers[tier] *= (1.0 + tier_growth)
            end
        end
        
        # Update base_wage (grows at mid-tier rate for accounting)
        mid_growth = cola_base_rate * pass_through[2] * margin_scale
        f.base_wage *= (1.0 + mid_growth)
        
        # Update aggregate wage_offer as weighted average (for backward compat metrics)
        f.wage_offer = compute_firm_average_wage(f, households)
        f.posted_wage = f.wage_offer * 1.02  # Slight premium for new hires
    end
end

"""
    compute_firm_average_wage(firm, households) -> Float64

Compute the headcount-weighted average wage across tiers for a firm.
Used for backward-compatible metrics that expect a single firm wage.
"""
function compute_firm_average_wage(firm::Firm, households::Vector{Household})
    total_wage = 0.0
    n = 0
    for emp_id in firm.employees
        if 1 <= emp_id <= length(households)
            h = households[emp_id]
            tier = h.occupation_tier
            mult = tier <= length(firm.tier_wage_multipliers) ? 
                   firm.tier_wage_multipliers[tier] : 1.0
            total_wage += firm.base_wage * mult
            n += 1
        end
    end
    return n > 0 ? total_wage / n : firm.base_wage
end
```

### 5.3 Integration Points in `step.jl`

#### Phase 6b: Replace Uniform COLA

```julia
# BEFORE (current):
for f in active_firms
    if f.sector in (:private, :contractor, :self_employed)
        # ... uniform cola_rate applied to all
        f.wage_offer *= (1.0 + effective_cola)
        f.posted_wage *= (1.0 + effective_cola)
    end
end

# AFTER (proposed):
if tier_params.enable_tier_wages
    apply_tier_wage_growth!(active_firms, households, tier_params,
                            productivity_params.base_growth_rate,
                            target_cola_monthly, current_unemp)
else
    # Legacy uniform COLA (backward compat)
    for f in active_firms
        # ... existing code unchanged
    end
end
```

#### Phase 8: Pay Per-Worker Wages

```julia
# BEFORE (current):
for emp_id in firm.employees
    h = households[emp_id]
    h.income += actual_wage    # Same wage for all employees
    h.wage = actual_wage
end

# AFTER (proposed):
for emp_id in firm.employees
    h = households[emp_id]
    if tier_params.enable_tier_wages
        worker_wage = compute_worker_wage(firm, h)
    else
        worker_wage = actual_wage  # Legacy: uniform
    end
    h.income += worker_wage
    h.wage = worker_wage
end
```

#### Phase 5f: Occupation-Aware Wage Posting

Update `update_posted_wages!()` in `markets/job_search.jl` to consider tier-specific tightness when adjusting posted wages. Firms competing for high-tier workers may need to raise the high-tier multiplier more aggressively.

#### Phase 7: Occupation-Aware Hiring

Update `process_hiring!()` to match workers to firms partly based on occupation compatibility with the firm's `occupation_mix`. A tech firm (high mgmt_prof mix) should preferentially hire high-tier workers and offer them the tier-1 multiplier.

### 5.4 New Parameters Needed

Add `OccupationTierParams` to the `step!()` function signature:

```julia
function step!(
    economy::Economy, 
    params::EconomyParams;
    # ... existing params ...
    occupation_tier_params::OccupationTierParams = OccupationTierParams(),
    # ...
)
```

### 5.5 Initialization Changes (initialize.jl)

During household creation:
```julia
# After assigning occupation:
h.occupation_tier = assign_occupation_tier(h.occupation, occupation_tier_params)
h.occupation_wage_multiplier = occupation_tier_params.tier_wage_multipliers[h.occupation_tier]
```

During firm creation:
```julia
f.base_wage = f.wage_offer  # Set base_wage from existing wage_offer
f.tier_wage_multipliers = [
    occupation_tier_params.tier_1_wage_mult,
    occupation_tier_params.tier_2_wage_mult,
    occupation_tier_params.tier_3_wage_mult
]
```

During initial wage assignment (Phase 8 of init — worker wage setting):
```julia
# Instead of uniform f.wage_offer:
h.wage = f.base_wage * occupation_tier_params.tier_wage_multipliers[h.occupation_tier]
```

---

## 6. Calibration Targets

### 6.1 Primary Targets

| Metric | Initial Value (Year 0) | Target (Year 30) | Target (Year 60) | Source |
|--------|----------------------|-------------------|-------------------|--------|
| 90/50 wage ratio | 2.5 | 2.8 | 3.0–3.2 | EPI/CPS data |
| 50/10 wage ratio | 2.5 | 2.6 | 2.8–3.0 | EPI/CPS data |
| Tier 1 real wage growth | — | +1.5%/yr | +1.5%/yr | Top decile wage data |
| Tier 2 real wage growth | — | +0.3%/yr | +0.3%/yr | Median wage data |
| Tier 3 real wage growth | — | +0.0%/yr | +0.0%/yr | Bottom decile data |
| College premium | 75% | 78% | 80% | CPS education data |
| Wage Gini | 0.35 | 0.37 | 0.40 | Census/CPS |

### 6.2 Secondary Targets

| Metric | Target | Source |
|--------|--------|--------|
| Share of income to top 10% | 45–50% | Piketty/Saez |
| Labor share of GDP | Declining 1–2pp/decade | BLS/BEA |
| Productivity-median wage gap | Growing ~1%/yr | EPI |
| Minimum wage binding fraction | 5–10% of workers | BLS |

### 6.3 Calibration Strategy

1. **Start with pass-through rates** from the empirical literature:
   - Top decile real wage growth: ~1.5%/yr → pass_through = 1.5/productivity_growth
   - Median real wage growth: ~0.3%/yr → pass_through = 0.3/productivity_growth
   - Bottom decile real wage growth: ~0.05%/yr → pass_through = 0.05/productivity_growth

2. **Adjust tier boundaries** to match the 90/50 ratio evolution:
   - If ratio grows too fast, widen Tier 2 (pull some occupations from Tier 1)
   - If ratio grows too slow, narrow Tier 2 (push more occupations to Tier 1/3)

3. **Verify COLA doesn't dominate**: The existing COLA target of 3.6%/yr is quite high. With tier differentiation, the base COLA rate might need to be interpreted as the **average** across tiers, with Tier 1 getting more and Tier 3 getting less.

4. **Run 60-year (720-step) simulations** and plot:
   - Wage percentile trajectories (10th, 25th, 50th, 75th, 90th)
   - 90/50 and 50/10 ratios over time
   - Wage Gini over time
   - By-tier employment levels

### 6.4 Sensitivity Parameters

The key dials for calibration:

| Parameter | Low | Default | High | Effect |
|-----------|-----|---------|------|--------|
| `tier_1_pass_through` | 1.3 | 1.7 | 2.2 | How much top wages outpace avg |
| `tier_2_pass_through` | 0.4 | 0.6 | 0.9 | How squeezed the middle is |
| `tier_3_pass_through` | 0.1 | 0.3 | 0.5 | How stagnant the bottom is |
| `tier_1_wage_mult` | 1.8 | 2.2 | 2.8 | Initial within-firm inequality |
| `tier_3_wage_mult` | 0.50 | 0.65 | 0.80 | Initial floor for low-skill |
| `min_wage_floor_ratio` | 0.30 | 0.40 | 0.50 | Minimum wage as % of median |

---

## 7. Migration Path

### 7.1 Backward Compatibility

The design uses a **feature flag** (`enable_tier_wages::Bool = false`) so the existing uniform behavior is preserved by default. All changes are gated:

```julia
if tier_params.enable_tier_wages
    # New occupation-differentiated logic
else
    # Legacy uniform logic (unchanged)
end
```

### 7.2 Phased Implementation

#### Phase A: Data Infrastructure (Low Risk)
1. Add `occupation_tier` field to `Household` struct
2. Add `base_wage` and `tier_wage_multipliers` fields to `Firm` struct
3. Create `assign_occupation_tier()` function
4. Populate new fields during init (no behavioral change yet)
5. Add `OccupationTierParams` struct with `enable_tier_wages = false`

**Test:** Run existing tests — all should pass unchanged since feature is off.

#### Phase B: Per-Worker Wages (Medium Risk)
1. Modify Phase 8 (wage payment) to use `compute_worker_wage()` when enabled
2. Update wage metrics collection to track per-tier wages
3. Add 90/50 and 50/10 ratio calculations to `StepMetrics`
4. Add `OccupationTierParams` to `step!()` signature with default value

**Test:** Run with `enable_tier_wages = true` but uniform multipliers (1.0 for all tiers) → should produce identical results to legacy mode.

#### Phase C: Differentiated Growth (Core Change)
1. Replace uniform COLA with `apply_tier_wage_growth!()` when enabled
2. Update job search to compare occupation-appropriate wages
3. Implement tier-specific tightness calculations

**Test:** Run 60-year simulations, verify wage ratios track calibration targets.

#### Phase D: AI Integration
1. Add AI interaction parameters to `OccupationTierParams`
2. Implement `ai_wage_pressure_rate` and `ai_complement_bonus_rate` modifiers
3. Create scenario API for AI shock timing and magnitude

**Test:** Run AI disruption scenarios, verify differential impact by tier.

### 7.3 Files Modified (by phase)

| Phase | File | Change |
|-------|------|--------|
| A | `types/household.jl` | Add `occupation_tier`, `occupation_wage_multiplier` fields |
| A | `types/firm.jl` | Add `base_wage`, `tier_wage_multipliers` fields |
| A | `types/economy.jl` | Add `OccupationTierParams` struct |
| A | `initialize.jl` | Populate new fields during init |
| A | **NEW** `dynamics/occupation_wages.jl` | Tier assignment, wage computation functions |
| B | `step.jl` | Gate Phase 8 wage payment |
| B | `metrics.jl` | Add tier wage tracking, 90/50 ratio |
| C | `step.jl` | Gate Phase 6b COLA replacement |
| C | `markets/job_search.jl` | Occupation-aware job search |
| C | `dynamics/wage_dynamics.jl` | Tier-specific tightness |
| D | `step.jl` | AI interaction in wage growth |
| D | `dynamics/occupation_wages.jl` | AI pressure/complementarity functions |

---

## 8. Open Questions

### 8.1 Should we track individual wage trajectories?

Currently we only track `h.wage` at the current step. For analysis, we may want a `wage_history` field on `Household` to plot individual wage paths by tier. Cost: memory (720 floats × 20K households = 115MB for 60 years).

**Recommendation:** Don't store history on agents. Instead, log percentile distributions in `StepMetrics` each step (compact, ~50 bytes/step).

### 8.2 How does this interact with within-firm worker homogeneity?

Currently a firm has one `wage_offer`. In reality, a tech firm pays engineers $200K and janitors $30K. The proposed `tier_wage_multipliers` on firms handles this, but creates a question: should a firm's occupation mix change over time? (E.g., AI replaces office workers, so the firm's mix shifts toward Tier 1.)

**Recommendation:** For v1, firm occupation mix is static (set at init from industry data). Allow it to evolve in v2.

### 8.3 What about self-employment and gig economy?

Self-employed workers (SOC unspecified) don't fit neatly into tiers. They span the full range from high-income consultants to low-income gig workers.

**Recommendation:** Self-employed households keep their assigned occupation and tier. Self-employed firms set `base_wage` from the owner's occupation-appropriate wage.

### 8.4 Should the tier boundaries evolve?

The empirical literature suggests that the "hollowing out" of the middle has accelerated — occupations that were mid-tier in 1980 have been polarized into high-tier (upgraded by technology) or low-tier (routinized). Could we model this?

**Recommendation:** For v1, tiers are fixed. For v2, add a `polarization_rate` parameter that gradually shifts borderline occupations from Tier 2 to Tier 1 or Tier 3.

### 8.5 Integration with Sector Wage Anchoring

Non-private sectors currently anchor to private market wages. With tier differentiation, they should anchor to tier-specific wages (government Tier 1 workers should track private Tier 1 wages at 90%, not the private average).

**Recommendation:** Extend `apply_sector_wage_anchoring!()` to use tier-specific market wages as anchors.

---

## Appendix A: SOC Code → Tier Mapping

| Tier | SOC | Occupation | Median Wage | AI Exposure |
|------|-----|-----------|-------------|-------------|
| 1 | 11 | Management | $103,840 | 0.32 |
| 1 | 13 | Business & Financial | $72,430 | 0.68 |
| 1 | 15 | Computer & Mathematical | $99,660 | 0.58 |
| 1 | 17 | Architecture & Engineering | $87,560 | 0.52 |
| 1 | 19 | Life/Physical/Social Science | $72,580 | 0.43 |
| 1 | 23 | Legal | $93,770 | 0.46 |
| 1 | 29 | Healthcare Practitioners | $77,470 | 0.31 |
| 2 | 25 | Education & Library | $57,280 | 0.35 |
| 2 | 27 | Arts/Media/Sports | $59,060 | 0.45 |
| 2 | 41 | Sales & Related | $34,240 | 0.42 |
| 2 | 43 | Office & Administrative | $40,230 | 0.72 |
| 2 | 51 | Production | $38,890 | 0.52 |
| 3 | 21 | Community & Social Service | $49,580 | 0.28 |
| 3 | 31 | Healthcare Support | $33,970 | 0.22 |
| 3 | 33 | Protective Service | $47,210 | 0.18 |
| 3 | 35 | Food Prep & Serving | $27,260 | 0.26 |
| 3 | 37 | Building & Grounds | $31,620 | 0.12 |
| 3 | 39 | Personal Care & Service | $31,650 | 0.24 |
| 3 | 45 | Farming/Fishing/Forestry | $31,320 | 0.18 |
| 3 | 47 | Construction & Extraction | $50,580 | 0.14 |
| 3 | 49 | Installation/Maintenance/Repair | $51,480 | 0.21 |
| 3 | 53 | Transportation & Material Moving | $37,030 | 0.38 |
| 3 | 55 | Military Specific | $48,000 | 0.15 |

## Appendix B: 90/50 Ratio Arithmetic

To verify our pass-through rates produce correct ratio dynamics:

**Initial state:**
- 90th percentile worker: Tier 1, wage = base × 2.2
- 50th percentile worker: Tier 2, wage = base × 1.0
- 90/50 ratio = 2.2

Wait — this doesn't match the target of 2.5. We need to account for **within-tier** wage variance (the occupation data has its own distribution). The 90th percentile earner isn't just a Tier 1 worker at mean — they're a Tier 1 worker at the *top of Tier 1's distribution*.

**Corrected calculation:**
- P90 ≈ Tier 1 mean × 1.3 (90th within tier) = base × 2.2 × 1.3 = base × 2.86
- P50 ≈ Tier 2 mean × 1.0 = base × 1.0
- 90/50 ≈ 2.86 — close to target of 2.5 (adjust tier_1_wage_mult down to ~1.9)

**After 60 years at proposed growth rates:**
- P90: 2.86 × (1.015)^60 = 2.86 × 2.44 = 6.98
- P50: 1.0 × (1.003)^60 = 1.0 × 1.20 = 1.20  
- 90/50 ratio: 6.98 / 1.20 ≈ 5.8 — too much divergence!

This tells us the **pass-through rates must account for the compounding** — even small differences compound dramatically over 60 years. The actual calibration will require running simulations and iterating, because the tier boundaries, within-tier variance, and equilibrium wage dynamics all interact.

**Key insight:** The pass-through rates in this design should be treated as **starting points for calibration**, not final values. The simulation itself will reveal the right balance.

---

## Appendix: Critical Clarification — Pre-AI vs AI Scenarios

**Added 2026-02-07 based on discussion with Zack**

The three-tier system described above (1.7×/0.6×/0.3× productivity pass-through) models the **pre-AI historical economy (1980-2020)**. This is the baseline — the economy CrashLab must reproduce accurately before layering AI scenarios on top.

### The AI scenario is fundamentally different.

The standard economist narrative says "AI complements high-skill workers, making them more productive." **This is wrong for SHEs (Scalable Human Equivalents).** AI doesn't make knowledge workers more productive — it makes them unnecessary.

When the AI disruption scenario activates:
- **Tier pass-through rates become irrelevant** — workers aren't getting productivity gains, they're getting fired
- **No class of workers benefits** from AI during the disruption — compare to Great Depression
- **Productivity gains go to capital** (firms/shareholders), not any tier of workers
- **Knowledge workers (Tier 1) are hit hardest** — their jobs are the most directly replaceable by AI
- **Physical/service workers (Tier 3) are temporarily protected** — AI can't do plumbing or nursing yet
- **Tier 2 gets squeezed from both sides** — routine tasks automated, displaced Tier 1 workers compete for remaining jobs

See `memory/crashlab-ai-scenario-thesis.md` for the full SHE thesis and simulation design requirements.

The implementation plan (Phases A-D) still applies, but Phase D (AI integration) needs to implement the SHE disruption model, not a simple "AI makes some workers more productive" model.
