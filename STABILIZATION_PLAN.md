# EconSim Stabilization Plan

*Goal: Make the economy behave realistically — stable with natural fluctuations*

---

## Success Criteria (Quantitative)

A simulation is **successful** if, over 50 simulated years (600 months):

### Core Stability Metrics
| Metric | Target Range | Failure Threshold |
|--------|--------------|-------------------|
| **Unemployment Rate** | 3% - 8% (annual avg) | >15% or <1% for >12 months |
| **GDP Growth** | 1% - 6% annually | <-5% for >2 consecutive years |
| **Inflation** | 1% - 4% annually | >10% or <-2% for >12 months |
| **Real Wage Growth** | 0% - 3% annually | <-5% for >3 years |

### Business Cycle Allowances
- **Recessions allowed**: Up to 4 in 50 years
- **Recession definition**: 2+ consecutive quarters of negative GDP growth
- **Recession depth limit**: GDP decline ≤10% peak-to-trough
- **Recovery requirement**: Return to prior GDP level within 5 years

### Structural Stability
- **No permanent collapse**: Economy must not settle into a "bad equilibrium" (>20% unemployment)
- **No explosive growth**: GDP cannot grow >15% in a single year sustainably
- **Government solvency**: Debt/GDP ratio must stay <150%

---

## Current Diagnosis

### Why Phase 1 Fails
The current model collapses because:

1. **Demand leakage**: When workers lose jobs, they stop spending (only get 40% UI benefit)
2. **No counter-force**: Nothing increases demand when it falls
3. **Positive feedback loop**: Layoffs → less spending → more layoffs → spiral
4. **Missing stabilizers**: No government spending, weak UI, no fiscal response

### What a Real Economy Has
- Unemployment insurance (60-80% wage replacement)
- Government spending (30-40% of GDP)
- Progressive taxation (automatic stabilizer)
- Central bank interest rate policy
- Counter-cyclical fiscal policy

---

## Implementation Phases

### Phase A: Fix Automatic Stabilizers (Priority 1)
*Estimated impact: Reduce equilibrium unemployment from 56% to ~25-30%*

**Changes:**
1. **Increase UI replacement rate**: 40% → 70% of previous wage
2. **Extend UI duration**: Add max duration (12 months), then reduced benefit (50%)
3. **UI funding**: Firms pay 2% payroll tax, government covers shortfall
4. **Consumption smoothing**: Households can draw down savings when unemployed

**Why this helps:**
- Unemployed workers keep spending (at reduced rate)
- Demand doesn't collapse as fast
- Breaks the positive feedback loop

### Phase B: Add Government Sector (Priority 2)
*Estimated impact: Reduce equilibrium unemployment from ~25% to ~10-15%*

**New Entity: Government**
```julia
mutable struct Government
    tax_revenue::Float64      # Income from taxes
    spending::Float64         # Purchases from firms
    deficit::Float64          # spending - revenue
    debt::Float64             # Accumulated deficits
    income_tax_rate::Float64  # Tax on wages (progressive)
    corporate_tax_rate::Float64
    base_spending::Float64    # Baseline govt purchases
end
```

**Key Mechanisms:**
1. **Government as consumer**: Buys goods from firms (baseline ~15% of GDP)
2. **Progressive income tax**: 10%/20%/30% brackets
3. **Corporate tax**: 15% of profits
4. **Deficit spending allowed**: Can borrow to fund spending

**Counter-cyclical rule:**
```
spending = base_spending * (1 + 0.3 * (unemployment - 0.05))
```
When unemployment rises above 5%, government spending automatically increases.

### Phase C: Central Bank Policy (Priority 3)
*Estimated impact: Smooth business cycles, maintain price stability*

**Enhanced Central Bank:**
```julia
mutable struct CentralBank
    base_rate::Float64        # Policy rate
    inflation_target::Float64 # 2%
    output_gap::Float64       # Deviation from potential
    # Taylor Rule parameters
    inflation_weight::Float64 # 1.5
    output_weight::Float64    # 0.5
end
```

**Interest Rate Rule (Taylor-like):**
```
rate = 2% + 1.5*(inflation - 2%) + 0.5*(unemployment_gap)
```

**Transmission mechanism:**
- Lower rates → firms borrow more → invest more → hire more
- Higher rates → firms borrow less → invest less → hire less

### Phase D: Realistic Labor Market (Priority 4)
*Estimated impact: Prevent instant adjustments, add persistence*

**Changes:**
1. **Job search friction**: Workers don't find jobs instantly
2. **Matching function**: Hires = f(unemployed, vacancies)
3. **Hiring costs**: Firms pay to post vacancies
4. **Wage rigidity**: Wages adjust slowly to market conditions

**Why this helps:**
- Prevents unrealistic instant equilibration
- Adds natural unemployment floor (frictional unemployment)
- Creates more realistic business cycle dynamics

### Phase E: Firm Investment Dynamics (Priority 5)
*Estimated impact: Add realistic growth and cycles*

**Changes:**
1. **Capital accumulation**: Firms invest in productivity
2. **Expectations formation**: Firms forecast based on trends
3. **Animal spirits**: Random shocks to confidence
4. **Capacity constraints**: Can't produce infinitely

---

## Implementation Order & Testing

### Iteration 1: Phase A (Automatic Stabilizers)
1. Implement higher UI benefits (70%)
2. Run 100 simulations, 50 years each
3. Measure: Does equilibrium unemployment drop?
4. Target: <30% unemployment

### Iteration 2: Phase B (Government)
1. Add government entity
2. Implement taxes and spending
3. Add counter-cyclical spending rule
4. Run 100 simulations
5. Target: <15% unemployment

### Iteration 3: Phase C (Central Bank)
1. Add Taylor Rule interest rates
2. Connect rates to firm borrowing behavior
3. Run 100 simulations
4. Target: Stable inflation, <10% unemployment

### Iteration 4: Fine-tuning
1. Adjust parameters based on results
2. Add Phase D/E if needed
3. Target: Full success criteria met

---

## Metrics to Track Each Iteration

```julia
struct SimulationMetrics
    # Core
    mean_unemployment::Float64
    max_unemployment::Float64
    mean_gdp_growth::Float64
    min_gdp_growth::Float64
    mean_inflation::Float64
    
    # Stability
    n_recessions::Int
    longest_recession::Int
    time_in_crisis::Float64  # % of time with unemployment >10%
    
    # Government (Phase B+)
    final_debt_gdp::Float64
    mean_deficit_gdp::Float64
    
    # Success
    meets_criteria::Bool
end
```

---

## Risk Mitigation

### If Phase A isn't enough:
- Government spending is the proven solution
- Move to Phase B immediately

### If government creates runaway debt:
- Ensure tax rates are sufficient
- Add debt brake: reduce spending if debt/GDP >100%

### If inflation gets out of control:
- Central bank raises rates aggressively
- Add wage-price spiral breaker

### If still unstable after Phase C:
- Likely need labor market frictions (Phase D)
- Consider more aggressive fiscal rules

---

## Next Steps

1. ✅ Document this plan
2. 🔄 Implement Phase A changes
3. 🔄 Run iteration 1 tests
4. 🔄 Evaluate and proceed to Phase B if needed
5. 🔄 Repeat until success criteria met

---

*Plan created based on: Gemini consultation, economic literature review, SIMULATION_SPEC.md, IMPLEMENTATION_PLAN_V2.md*
