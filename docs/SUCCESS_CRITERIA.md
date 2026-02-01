# EconSim Success Criteria

*What "working" looks like for the simulation*

---

## Indicators That Should GROW (Drift Upward)

| Indicator | Expected Growth | Notes |
|-----------|-----------------|-------|
| **GDP** | ~2-3%/year real | Driven by productivity + population (we have fixed pop, so mainly productivity) |
| **Productivity** | ~0.6-1.2%/year | TFP growth + learning by doing |
| **Wages** | ~1-2%/year real | Should track productivity growth roughly |
| **Capital Stock** | ~2-3%/year | Investment exceeds depreciation in healthy economy |
| **Household Wealth** | ~2-4%/year | Savings accumulation |

## Indicators That Should STAY STABLE (Within Range)

| Indicator | Target Range | Crisis Threshold |
|-----------|--------------|------------------|
| **Unemployment** | 3-8% | >15% = crisis |
| **Inflation** | -1% to +3%/year | >10% or <-5% = crisis |
| **Profit Margin** | 5-25% | <0% sustained = trouble |
| **Capacity Utilization** | 70-95% | <50% = recession |
| **Inventory Months** | 0.5-3 months | >6 or 0 = problem |
| **Firm Count** | 80-120 firms | <50 = collapse |

## Indicators That Should FLUCTUATE (Business Cycle)

| Indicator | Normal Fluctuation | Notes |
|-----------|-------------------|-------|
| **GDP growth rate** | -2% to +5%/year | Recessions happen |
| **Investment** | Volatile | Pro-cyclical |
| **Firm entry/exit** | Some churn | 1-5 firms/year |

## Stability Test: 300-Month Run

A successful run should:
1. ✅ Complete 300 months without crash
2. ✅ End with >50 active firms
3. ✅ Unemployment never exceeds 25% for sustained period
4. ✅ No hyperinflation (>50%/year) or death spiral deflation
5. ✅ GDP at month 300 > GDP at month 12 (grew overall)
6. ✅ Wages at month 300 > wages at month 12

## Quick Health Check Formula

```julia
function is_healthy(m::StepMetrics)
    return (
        m.unemployment_rate < 0.25 &&
        m.active_firm_count > 20 &&
        abs(m.inflation) < 0.10 &&  # Monthly inflation < 10%
        m.gdp > 0
    )
end
```
