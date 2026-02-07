# Parameter Extraction Summary — Feb 7, 2026

## Commit
`5eaa1ec` — "Extract 30 hardcoded magic numbers into parameter structs"

## Overview
Extracted 30 hardcoded magic numbers from `step.jl` into 4 parameter structs.
**Zero behavior change** — all default values match previous hardcoded values exactly.

---

## Extractions by Struct

### Government (21 new fields)

| Field | Default | Location in step.jl | Description |
|---|---|---|---|
| `investment_tax_rate` | 0.15 | ~line 946 | Tax on dividends/capital gains |
| `spending_multiplier_cap` | 2.0 | ~line 1035 | Max counter-cyclical spending multiplier |
| `surplus_spending_response` | 5.0 | ~line 1045 | Spending reduction per pp below target unemp |
| `surplus_spending_floor` | 0.70 | ~line 1046 | Min spending fraction during booms |
| `max_spending_gdp_share` | 0.50 | ~line 1051 | Max spending as fraction of monthly potential GDP |
| `fiscal_strong_threshold` | 1.5 | ~line 1067 | Debt/GDP ratio for strong consolidation |
| `fiscal_strong_rate` | 0.20 | ~line 1068 | Rate of consolidation per unit above threshold |
| `fiscal_strong_cap` | 0.20 | ~line 1068 | Max spending cut from strong consolidation |
| `fiscal_moderate_threshold` | 1.0 | ~line 1070 | Debt/GDP ratio for moderate consolidation |
| `fiscal_moderate_rate` | 0.20 | ~line 1071 | Rate per unit above threshold |
| `fiscal_moderate_cap` | 0.10 | ~line 1071 | Max spending cut from moderate consolidation |
| `fiscal_mild_threshold` | 0.6 | ~line 1073 | Debt/GDP ratio for mild consolidation |
| `fiscal_mild_rate` | 0.125 | ~line 1074 | Rate per unit above threshold |
| `fiscal_mild_cap` | 0.05 | ~line 1074 | Max spending cut from mild consolidation |
| `sovereign_crisis_threshold` | 2.0 | ~line 1080 | Debt/GDP ratio triggering near-balanced budget |
| `sovereign_crisis_spending_cap` | 1.02 | ~line 1081 | Spending capped at 102% of revenue |
| `severe_stress_threshold` | 1.75 | ~line 1082 | Debt/GDP ratio triggering spending cut |
| `severe_stress_multiplier` | 0.90 | ~line 1083 | Spending multiplied by 0.90 (10% cut) |
| `debt_hard_cap` | 3.0 | ~line 2713 | 300% debt/GDP → forced restructuring |
| `debt_restructure_target` | 2.5 | ~line 2716 | Restructure down to 250% |
| `post_warmup_debt_ratio` | 0.20 | ~line 3098 | Reset debt to 20% of annual GDP after warmup |

### StockMarketParams (1 new field)

| Field | Default | Location in step.jl | Description |
|---|---|---|---|
| `earnings_margin_proxy` | 0.10 | ~line 2005 | Normalized profit margin for stock valuation |

### WageParams (7 new fields)

| Field | Default | Location in step.jl | Description |
|---|---|---|---|
| `target_cola_monthly` | 0.002 | ~line 733 | 2.4%/year institutional wage floor |
| `cola_severe_slack_threshold` | 0.10 | ~line 738 | Unemployment above → minimal COLA |
| `cola_severe_slack_rate` | 0.30 | ~line 739 | COLA at 30% of normal in severe slack |
| `cola_scaling_threshold` | 0.06 | ~line 740 | Unemployment above → COLA scales down |
| `cola_scaling_coefficient` | 0.70 | ~line 741 | Interpolation coefficient |
| `cola_scaling_range` | 0.04 | ~line 741 | Interpolation range divisor |
| `cola_margin_threshold` | 0.10 | ~line 758 | Firm margin for full COLA application |

### InvestmentParams (1 new field)

| Field | Default | Location in step.jl | Description |
|---|---|---|---|
| `depreciation_cost_fraction` | 0.12 | ~line 1731 | Depreciation cost per unit as fraction of wage |

---

## What Was NOT Extracted (Remaining ~15 from audit)

These were lower priority and left for a follow-up:

1. **Production/inventory mechanics** (step.jl ~line 600-615):
   - `0.30` inventory replenishment speed
   - `0.05` production buffer above expected demand
   - `0.50` minimum production floor
   → Should go to InventoryParams

2. **Price adjustment speeds** (step.jl ~line 646-648):
   - `0.50` upward price adjustment speed
   - `0.25` downward price adjustment speed (sticky)
   → Should go to PricingParams

3. **Non-private capacity utilization** (step.jl ~line 521):
   - `0.72` synthetic capacity utilization for non-private firms
   → Should go to SectorParams

4. **Nonprofit/religious sector values** (step.jl ~line 1100-1225):
   - Grant coverage target (0.60), overhead multiplier (1.3)
   - Donation rate (0.015), donation cap (0.05)
   - Tithing rate (0.035), fee income fraction (0.25)
   → Should go to SectorParams

5. **Contract stimulus values** (step.jl ~line 1489-1542):
   - Unemployment threshold (0.06), multiplier rate (2.0), cap (1.3)
   - Revenue stickiness (0.85/0.15), max contract revenue (1.5)
   → Should go to SectorParams

6. **Bank management values** (step.jl ~line 2624-2695):
   - Min capital ratio (0.10), target capital (3000.0)
   - Min lending capacity (2000.0), max injection (5000.0)
   - Reserve injection thresholds
   → Should go to CreditParams

## Preset Impact
No preset overrides needed — all new fields use defaults that match previous hardcoded values.
The real_us_economy preset was not modified since none of these values were preset-specific.
Future presets (e.g., "austerity" or "MMT") could now easily override fiscal consolidation
thresholds without touching step.jl.
