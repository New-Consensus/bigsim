# Fully Agent-Based EconSim: Research & Refactoring Plan

*Research on transitioning from hybrid macro-rules to fully agent-based modeling*

---

## Current Architecture Assessment

### What's Already Agent-Based
- ✅ **Agents exist**: 1000 households, 100 firms as distinct objects
- ✅ **Heterogeneity**: Different MPC, wealth, productivity, markup per agent
- ✅ **Individual decisions**: Firms choose production, pricing, hiring based on own state
- ✅ **Emergent outcomes**: GDP, unemployment emerge from agent interactions

### What's Still Macro-Rule Based
- ❌ **Wage setting**: Aggregate tightness formula, not individual bargaining
- ❌ **Job matching**: Central matching, not decentralized search
- ❌ **No job-to-job transitions**: Workers never quit employed jobs
- ❌ **No strategic behavior**: Agents don't anticipate or optimize

---

## Why Fully Agent-Based Would Help Our Model

### The Core Problem
Our model shows:
1. 2% unemployment (tight market)
2. Zero vacancies (sticky employment targets)
3. Wages stay flat (tightness = 0/20 = 0 → no pressure)

The wage formula `tightness = vacancies / unemployed` fails because **vacancies don't reflect labor market pressure** when firms are at their targets.

### What's Missing
In reality, low unemployment creates wage pressure through:
1. **Quit threats**: Employed workers can demand raises or leave
2. **Poaching**: Firms steal workers from competitors by offering more
3. **Search friction**: Hard to find replacements → value current workers more
4. **Wage competition**: Firms must outbid each other for scarce labor

**None of these mechanisms exist in our model.**

### How ABM Fixes This
With agent-based job search:
1. Workers observe wage offers from multiple firms
2. Workers quit if they find better offers
3. Firms experience turnover → learn to raise wages preemptively
4. Wages **emerge** from micro competition, not macro formulas

---

## Research: Key ABM Labor Market Models

### 1. Mortensen-Pissarides (Nobel 2010)
**The foundation of search/matching theory**
- Workers and jobs "meet" through random matching
- Wages determined by Nash bargaining
- Unemployment exists in equilibrium due to search frictions
- **Key insight**: Vacancies and unemployment are both positive

### 2. Burdett-Mortensen (1998) Wage Posting
- Firms post wages, workers search
- **On-the-job search**: Employed workers keep looking
- Creates equilibrium wage dispersion (not everyone earns the same)
- Higher wages → lower turnover → sometimes profitable
- **Key insight**: Wage distribution emerges from search behavior

### 3. Postel-Vinay & Robin (2002)
- Sequential employer bidding
- When worker gets outside offer, current employer can counter-offer
- Wages ratchet up through job-to-job moves
- **Key insight**: Most wage growth happens through job switching

### 4. Lengnick (2013) - Agent-based Macroeconomics Survey
- Reviews 50+ macro ABMs
- Common features:
  - Decentralized markets
  - Bounded rationality
  - Adaptive expectations
  - Credit constraints
- **Key insight**: Simple behavioral rules → complex realistic dynamics

### 5. Delli Gatti et al. - "Macroeconomics from the Bottom-up"
- Full macro ABM with banking, credit, production
- Emergent business cycles
- No representative agent needed
- **Key insight**: Heterogeneity matters for macro outcomes

---

## Design Decisions for Our Model

### Option A: Simple Job-Switching (Minimal Change)
```
Each period:
1. Employed workers "see" N random firms' wage offers
2. If best offer > current wage × (1 + threshold): QUIT and switch
3. Old firm now has vacancy → increases tightness
4. Wage formula works again because vacancies exist
```
**Pros**: Minimal code change, keeps current structure
**Cons**: Still somewhat ad-hoc, not fully emergent

### Option B: Wage Posting + Search (Medium Change)
```
Firm behavior:
1. Choose wage_offer to maximize profit given turnover
2. Higher wage → less turnover, more applicants
3. Learn from experience (if losing workers, raise wage)

Worker behavior:
1. Sample K firms each period (search intensity)
2. Compare offers to current wage
3. Switch if better offer found
4. Unemployed search more intensively
```
**Pros**: Wages emerge from competition, realistic dynamics
**Cons**: Need to tune search parameters, more computation

### Option C: Full Search & Matching (Major Change)
```
- Matching function: M(U,V) determines meeting rate
- Nash bargaining over wages
- Firing costs and hiring costs
- Human capital / skills matching
```
**Pros**: Closest to frontier research models
**Cons**: Much more complex, may be overkill

### Recommendation: Start with Option B
- Rich enough to capture key dynamics
- Not so complex that it's hard to debug
- Can add Option C features incrementally

---

## Refactoring Plan

### Phase 1: Add Worker State for Job Search (Week 1)
**Files**: `types/household.jl`

Add to Household struct:
```julia
# Job search state
search_intensity::Float64      # How hard they look (0-1)
offers_this_period::Vector{WageOffer}  # Firms they've seen
best_outside_offer::Float64    # Best alternative
months_at_current_job::Int     # Tenure
```

### Phase 2: Add Firm Wage-Posting Behavior (Week 1)
**Files**: `types/firm.jl`, new `wage_posting.jl`

Add to Firm struct:
```julia
# Wage posting state
posted_wage::Float64           # What they're offering new hires
turnover_rate::Float64         # Recent quit rate (EMA)
applicant_count::Int           # Applications received last period
```

New wage posting logic:
```julia
function update_posted_wage!(firm, params)
    # If high turnover: raise wage
    # If many applicants: can lower wage
    # Bounded learning/adjustment
end
```

### Phase 3: Implement Job Search Phase (Week 2)
**Files**: new `markets/job_search.jl`, modify `step.jl`

New simulation phase between Wage Dynamics and Labor Market:
```julia
function run_job_search!(households, firms, params; rng)
    for h in households
        if h.employed
            # Sample K random firms
            sampled_firms = sample(rng, firms, params.search_sample_size)
            offers = [f.posted_wage for f in sampled_firms]
            h.best_outside_offer = maximum(offers; init=0.0)
        end
    end
end
```

### Phase 4: Implement Quit Decisions (Week 2)
**Files**: `markets/job_search.jl`

```julia
function process_quits!(households, firms, params; rng)
    for h in households
        if h.employed && h.best_outside_offer > h.wage * (1 + params.quit_threshold)
            # Quit current job
            remove_employee!(firms[h.employer_id], h.id)
            h.employed = false
            h.employer_id = nothing
            
            # Immediately get hired by best offer firm
            # (simplified - could also go through matching)
        end
    end
end
```

### Phase 5: Update Hiring to Handle Vacancies (Week 2)
**Files**: `markets/labor_market.jl`

Modify hiring to:
1. Use `posted_wage` not `wage_offer` for matching
2. Track unfilled vacancies properly
3. Firms learn from hiring success/failure

### Phase 6: Remove Old Wage Dynamics (Week 3)
**Files**: `dynamics/wage_dynamics.jl`

Replace aggregate wage formula with:
```julia
function update_firm_wages!(firms, params)
    for f in firms
        # Adjust posted_wage based on:
        # - turnover_rate (too high → raise)
        # - applicant_count (too low → raise, too high → can lower)
        # - profit margin (constraint)
    end
end
```

### Phase 7: Tune and Test (Week 3)
- Run simulations with different search parameters
- Verify wages respond to labor market conditions
- Check for unrealistic dynamics (wage explosion, etc.)
- Compare to stylized facts

---

## New Parameters Needed

```julia
@kwdef struct JobSearchParams
    # Worker search
    employed_search_intensity::Float64 = 0.2    # 20% of employed search each period
    unemployed_search_intensity::Float64 = 1.0  # All unemployed search
    search_sample_size::Int = 3                 # Firms sampled per search
    quit_threshold::Float64 = 0.05              # Quit if offer > wage × 1.05
    
    # Firm wage adjustment
    wage_adjustment_speed::Float64 = 0.02       # Max 2% change per period
    target_turnover::Float64 = 0.02             # 2% monthly turnover is "normal"
    target_applicant_ratio::Float64 = 5.0       # Want 5 applicants per vacancy
end
```

---

## Expected Benefits

1. **Wages respond to tight labor markets** — Quits create vacancies, firms compete
2. **Wage dispersion** — Different firms pay different wages (realistic)
3. **Job ladder** — Workers climb to higher-paying jobs over time
4. **Endogenous NAIRU** — Natural unemployment emerges from search frictions
5. **Better crisis dynamics** — Firing → less search → wage cuts have limits

---

## Risks and Mitigations

| Risk | Mitigation |
|------|------------|
| Over-tuning | Start with literature-standard parameters |
| Wage explosion | Cap wage growth rate, tie to productivity |
| Computational cost | Only 1000 HH × 100 firms, should be fine |
| New instabilities | Add incrementally, test each phase |

---

## Conclusion

**Recommendation: YES, go fully agent-based for the labor market**

The current hybrid approach has a fundamental flaw: aggregate wage formulas don't capture micro-level competition. Making job search and wage-setting agent-based would:

1. Fix the wage-stickiness problem naturally
2. Make the model more realistic
3. Enable studying labor market policies (minimum wage, UI, etc.)
4. Align with modern macro-labor research

**Estimated effort**: 2-3 weeks of focused work

**Next step**: Implement Phase 1-2 (worker/firm state changes) and test with a simple quit rule before doing full search model.
