# Parameter Audit — Feb 7, 2026

## Summary

- **27 parameter structs** identified across the codebase
- **~350 individual parameter fields** across all structs
- **3 presets** (Neolib Utopia, Real US Economy, Homeowner Bailout)
- **~45 hardcoded magic numbers** in step.jl that should be parameters
- **1 unused parameter struct** (HousingParams — defined but never consumed by step.jl)

---

## Issues Found

### 1. Unused Parameter Struct: `HousingParams`

`HousingParams` (economy.jl:460) is defined and exported but **never passed to step!()** or any housing function. The housing sector uses hardcoded values inside `HousingSector` and `collect_rent!()` directly:

| HousingParams Field | Default | Actually Used? |
|---|---|---|
| `rent_to_income_target` | 0.30 | NO — hardcoded as `0.30` in `initialize_housing!` and `collect_rent!` |
| `vacancy_target` | 0.05 | NO — hardcoded as `0.05` in `collect_rent!` |
| `construction_rate` | 0.002 | Partially — `HousingSector.construction_rate` has the same default |
| `operating_cost_rate` | 0.30 | NO — `HousingSector.operating_costs_rate` defaults to 0.80 (different value!) |
| `landlord_share` | 0.30 | NO — hardcoded as `0.30` in `distribute_landlord_profits!` |
| `max_rent_increase` | 0.01 | NO — `collect_rent!` uses hardcoded `clamp(-0.02, 0.05)` |
| `max_rent_decrease` | 0.005 | NO — see above |

**Impact**: HousingParams is dead code. The actual housing behavior is controlled by `HousingSector` fields and hardcoded values in the housing functions.

**Recommendation**: Either (a) wire HousingParams into step.jl and the housing functions, or (b) delete it and document the actual parameterization via HousingSector fields.

### 2. Inconsistency: HousingParams.operating_cost_rate ≠ HousingSector.operating_costs_rate

- `HousingParams.operating_cost_rate` = **0.30** (30% of rent is costs)
- `HousingSector.operating_costs_rate` = **0.80** (80% of rent recirculates)
- These represent the same concept but have **completely different values** and **opposite naming conventions** (one is "cost rate", the other is "recirculation rate")

### 3. Missing Parameters — Hardcoded Values in step.jl

These are literal numeric values embedded in step.jl that control behavior but cannot be changed without editing source code:

#### Production & Pricing (Phase 5)
| Value | Location | Description | Suggested Param Struct |
|---|---|---|---|
| `0.72` | step.jl:521 | Non-private firm synthetic capacity utilization | SectorParams |
| `0.30` | step.jl:599 | Inventory replenishment speed (30% of gap per period) | InventoryParams |
| `0.05` | step.jl:603 | Production buffer above expected demand (5%) | InventoryParams |
| `0.50` | step.jl:606 | Minimum production floor (50% of expected demand) | InventoryParams |
| `0.50` | step.jl:646 | Price adjustment speed upward (50%) | PricingParams |
| `0.25` | step.jl:648 | Price adjustment speed downward (25%, sticky) | PricingParams |

#### Wage Dynamics (Phase 6)
| Value | Location | Description | Suggested Param Struct |
|---|---|---|---|
| `0.002` | step.jl:728 | COLA target monthly rate (2.4%/year) | WageParams |
| `0.10` | step.jl:733 | Unemployment threshold for COLA suppression | WageParams |
| `0.30` | step.jl:734 | COLA rate at severe slack (30% of normal) | WageParams |
| `0.06` | step.jl:735 | Unemployment threshold for COLA scaling | WageParams |
| `0.70` | step.jl:736 | COLA interpolation coefficient | WageParams |
| `0.04` | step.jl:736 | COLA interpolation range divisor | WageParams |
| `0.10` | step.jl:753 | Margin threshold for full COLA application | WageParams |

#### Government Fiscal (Phase 9)
| Value | Location | Description | Suggested Param Struct |
|---|---|---|---|
| `5.0` | step.jl:1012 | Surplus multiplier (spending reduction per pp below target) | Government |
| `0.70` | step.jl:1013 | Minimum spending floor (70% of base in boom) | Government |
| `0.50` | step.jl:1018 | Max spending cap as fraction of monthly potential GDP | Government |
| `1.5` | step.jl:1034 | Debt ratio threshold for strong consolidation | Government |
| `0.20` | step.jl:1035 | Strong consolidation rate | Government |
| `1.0` | step.jl:1037 | Debt ratio threshold for moderate consolidation | Government |
| `0.10` | step.jl:1038 | Moderate consolidation cap | Government |
| `0.6` | step.jl:1040 | Debt ratio threshold for mild consolidation | Government |
| `0.05` | step.jl:1041 | Mild consolidation cap | Government |
| `0.125` | step.jl:1041 | Mild consolidation rate | Government |
| `2.5` | step.jl:1047 | Sovereign crisis debt ratio threshold | Government |
| `1.05` | step.jl:1048 | Spending cap during sovereign crisis (105% of revenue) | Government |
| `2.0` | step.jl:1049 | Severe stress debt ratio threshold | Government |
| `0.92` | step.jl:1050 | Spending reduction during severe stress | Government |
| `0.20` | step.jl:3055 | Post-warmup debt reset ratio (20% of GDP) | Government |

#### Nonprofit/Sector (Phase 9a)
| Value | Location | Description | Suggested Param Struct |
|---|---|---|---|
| `0.60` | step.jl:1101,1106 | Grant coverage target (60% of nonprofit costs) | SectorParams |
| `1.3` | step.jl:1101 | Nonprofit overhead multiplier on wage bill | SectorParams |
| `0.015` | step.jl:1159 | Household donation rate to nonprofits (1.5%) | SectorParams |
| `0.05` | step.jl:1160 | Donation safety cap (5% of wealth) | SectorParams |
| `0.035` | step.jl:1186 | Religious tithing rate (3.5%) | SectorParams |
| `0.25` | step.jl:1222 | Nonprofit fee income as fraction of costs | SectorParams |

#### Housing Rent (housing.jl hardcoded in functions)
| Value | Location | Description | Suggested Param Struct |
|---|---|---|---|
| `0.30` | housing.jl:initialize | Rent-to-income ratio | HousingParams (use it!) |
| `0.05` | housing.jl:collect_rent | Target vacancy rate | HousingParams |
| `0.5` | housing.jl:collect_rent | Vacancy adjustment speed | HousingParams |
| `0.3` | housing.jl:collect_rent | Wage tracking speed | HousingParams |
| `-0.02, 0.05` | housing.jl:collect_rent | Rent adjustment clamp bounds | HousingParams |
| `0.50` | housing.jl:collect_rent | Max rent-to-wealth ratio per month | HousingParams |
| `0.30` | housing.jl:distribute | Landlord share (top 30%) | HousingParams |
| `0.05` | housing.jl:construction | Vacancy threshold for building | HousingParams |
| `0.20` | housing.jl:construction | Max credit fraction for construction | HousingParams |

#### Contract Spending
| Value | Location | Description | Suggested Param Struct |
|---|---|---|---|
| `0.06` | step.jl:1489 | Unemployment threshold for contract stimulus | SectorParams |
| `2.0` | step.jl:1490 | Contract stimulus multiplier rate | SectorParams |
| `1.3` | step.jl:1491 | Max contract stimulus cap (130%) | SectorParams |
| `0.85/0.15` | step.jl:1527 | Contract revenue stickiness (85% old, 15% new) | SectorParams |
| `1.5` | step.jl:1542 | Max contract revenue relative to avg private firm | SectorParams |

#### Profit & Investment
| Value | Location | Description | Suggested Param Struct |
|---|---|---|---|
| `0.12` | step.jl:1688 | Depreciation cost per unit as fraction of wage | InvestmentParams |
| `0.10` | step.jl:1965 | Assumed profit margin for stock market earnings proxy | StockMarketParams |

#### Bank Management (Phase 16b)
| Value | Location | Description | Suggested Param Struct |
|---|---|---|---|
| `0.10` | step.jl:2624 | Minimum capital ratio target for commercial bank | CreditParams |
| `3000.0` | step.jl:2624 | Minimum absolute capital for commercial bank | CreditParams |
| `2000.0` | step.jl:2625 | Minimum lending capacity floor | CreditParams |
| `5000.0` | step.jl:2632 | Max proactive injection per period | CreditParams |
| `0.30` | step.jl:2635 | Fraction of injection that goes to reserves | CreditParams |
| `0.15` | step.jl:2651 | Reserve ratio floor for reserve injection | CreditParams |
| `3.0` | step.jl:2677 | Debt ratio hard cap (300% of GDP) | Government |
| `2.5` | step.jl:2679 | Debt restructuring target (250% of GDP) | Government |
| `0.50` | step.jl:2607 | Fraction of cbank dividend paid out | CreditParams |

---

### 4. Naming Inconsistencies

| Issue | Struct 1 | Struct 2 | Description |
|---|---|---|---|
| `operating_cost_rate` vs `operating_costs_rate` | HousingParams | HousingSector | Same concept, different suffix |
| `depreciation_rate` used in 2 structs | InventoryParams (0.02) | InvestmentParams (0.010) | Different things (inventory spoilage vs capital depreciation) — naming OK but easily confused |
| `base_interest_rate` duplication | CentralBank (0.05) | FirmDebtParams (0.05) | Same value, but FirmDebtParams.base_interest_rate is used, CentralBank's is legacy |
| `reserve_ratio` duplication | CommercialBank (0.10) | CreditParams (0.10) | CommercialBank has it inline; CreditParams also defines it |
| `capital_requirement` duplication | CommercialBank (0.08) | CreditParams (0.08) | Same duplication as above |
| `initial_bank_capital` duplication | CommercialBank.capital (10000) | CreditParams (10000) | Both define starting capital |
| `max_loan_to_value` vs `max_ltv_base` | CommercialBank (0.80) | BankingParams (0.80) | Similar concept across different banking representations |
| `deposit_rate` inconsistency | CommercialBank (0.03) | CentralBank (0.04) | Two "banks" with different deposit rates |
| `lending_rate` inconsistency | CommercialBank (0.07) | CentralBank (0.07) | Same value but defined in two places |

### 5. Legacy/Deprecated Code

- `Firm.is_contractor::Bool` — marked DEPRECATED but still defined in the struct
- `CentralBank` — appears to be a Phase 1 legacy; Phase 10+ uses `BankingSector` with individual `Bank` structs. Both coexist.
- `CommercialBank` — intermediate banking implementation; functionality overlaps with Phase 10 `BankingSector`. Both are used in step.jl.
- `UnemploymentFund.benefit_rate` (0.70) — used as fallback when `stimulus_params.ui_enabled` is false, but defaults to enabled. Legacy from pre-Phase 12.

---

## Preset Coverage

### Stock Market Params

| Parameter | Default | Neolib Utopia | Real US Economy | Homeowner Bailout |
|---|---|---|---|---|
| `base_pe` | 17.0 | 17.0 | 17.0 | (same as Real US) |
| `pe_bubble_threshold` | 25.0 | 25.0 | **22.0** | ↑ |
| `pe_severe_bubble` | 35.0 | 35.0 | **32.0** | ↑ |
| `growth_bubble_threshold` | 0.15 | — | 0.15 | ↑ |
| `bubble_years_trigger` | 3 | — | **2** | ↑ |
| `crash_prob_base` | 0.02 | **0.015** | 0.02 | ↑ |
| `crash_prob_severe` | 0.08 | **0.05** | **0.10** | ↑ |
| `crash_mean` | -0.35 | **-0.30** | **-0.40** | ↑ |
| `crash_std` | 0.10 | — | **0.15** | ↑ |
| `crash_floor` | -0.55 | — | **-0.60** | ↑ |
| `volatility` | 0.04 | — | **0.05** | ↑ |
| `pe_adjustment_speed` | 0.10 | — | **0.15** | ↑ |
| `speculation_momentum` | 0.0 | 0.0 | **0.30** | ↑ |
| `momentum_persistence` | 0.8 | 0.0 | **0.95** | ↑ |

### Housing Market Params

| Parameter | Default | Neolib Utopia | Real US Economy | Homeowner Bailout |
|---|---|---|---|---|
| `base_appreciation` | 0.045 | **0.04** | **0.05** | (same as Real US) |
| `appreciation_volatility` | 0.004 | — | **0.008** | ↑ |
| `bubble_growth_threshold` | 0.12 | 0.12 | **0.08** | ↑ |
| `bubble_years_trigger` | 4 | — | **2** | ↑ |
| `price_to_income_bubble` | 5.5 | — | **4.0** | ↑ |
| `crash_prob_base` | 0.002 | **0.001** | **0.004** | ↑ |
| `crash_magnitude_mean` | -0.20 | **-0.15** | **-0.25** | ↑ |
| `crash_magnitude_std` | 0.05 | — | **0.10** | ↑ |
| `crash_floor` | -0.30 | — | **-0.40** | ↑ |
| `crash_duration_years_min` | 3.0 | — | 3.0 | ↑ |
| `crash_duration_years_max` | 5.0 | — | **6.0** | ↑ |
| `speculation_momentum` | 0.0 | 0.0 | **0.05** | ↑ |
| `momentum_persistence` | 0.9 | — | **0.93** | ↑ |

### Banking Params

| Parameter | Default | Neolib Utopia | Real US Economy | Homeowner Bailout |
|---|---|---|---|---|
| `min_capital_ratio` | 0.04 | — | 0.04 | (same as Real US) |
| `target_capital_ratio` | 0.10 | — | 0.10 | ↑ |
| `credit_procyclicality` | 0.0 | 0.0 | **0.30** | ↑ |
| `max_ltv_base` | 0.80 | 0.80 | 0.80 | ↑ |
| `max_ltv_boom_adjustment` | 0.15 | **0.0** | 0.15 | ↑ |
| `max_debt_to_revenue_adjustment` | 1.0 | **0.0** | **1.5** | ↑ |

### Fed Params

| Parameter | Default | Neolib Utopia | Real US Economy | Homeowner Bailout |
|---|---|---|---|---|
| `normal_rate` | 0.05 | 0.05 | **0.04** | (same as Real US) |
| `rate_cut_unemployment_trigger` | 0.06 | 0.06 | **0.08** | ↑ |
| `rate_cut_stock_trigger` | -0.20 | -0.20 | -0.20 | ↑ |
| `rate_cut_housing_trigger` | -0.10 | — | -0.10 | ↑ |
| `rate_cut_increment` | 0.0025 | — | **0.005** | ↑ |
| `rate_hike_increment` | 0.0025 | — | 0.0025 | ↑ |
| `emergency_cut_increment` | 0.0075 | — | **0.01** | ↑ |
| `mortgage_spread` | 0.015 | — | 0.015 | ↑ |

### QE Params

| Parameter | Default | Neolib Utopia | Real US Economy | Homeowner Bailout |
|---|---|---|---|---|
| `trigger_rate` | 0.0025 | 0.0025 | **0.005** | (same as Real US) |
| `monthly_purchases` | 85.0 | **50.0** | **100.0** | ↑ |
| `max_balance_sheet` | 9000.0 | **6000.0** | **10000.0** | ↑ |
| `mbs_share` | 0.60 | — | 0.60 | ↑ |

### Bailout Params

| Parameter | Default | Neolib Utopia | Real US Economy | Homeowner Bailout |
|---|---|---|---|---|
| `homeowner_bailout_enabled` | false | false | false | **true** |
| `tier1_coverage` | 1.0 | 1.0 | 1.0 | 1.0 |
| `tier2_coverage` | 0.80 | 0.80 | **0.85** | **0.85** |
| `forced_merger_enabled` | true | — | true | true |
| `hamp_target_dti` | 0.31 | — | — | 0.31 |
| `principal_reduction_ltv` | 1.0 | — | — | 1.0 |
| `homeowner_bailout_income_cap` | 75000.0 | — | — | **150000.0** |

### Stimulus Params

| Parameter | Default | Neolib Utopia | Real US Economy | Homeowner Bailout |
|---|---|---|---|---|
| `ui_enabled` | true | true | true | (same as Real US) |
| `enhanced_ui_enabled` | false | false | false | ↑ |
| `stimulus_check_amount` | 0.0 | 0.0 | 0.0 | ↑ |
| `ppp_enabled` | false | false | false | ↑ |
| `ui_weeks` | 26 | — | 26 | ↑ |
| `ui_replacement_rate` | 0.50 | — | 0.50 | ↑ |

### Firm Debt Params

| Parameter | Default | Neolib Utopia | Real US Economy | Homeowner Bailout |
|---|---|---|---|---|
| `max_debt_to_revenue` | 3.0 | 3.0 | **4.0** | (same as Real US) |
| `principal_repayment_rate` | 0.01 | — | **0.008** | ↑ |
| `insolvency_months` | 6 | **3** | **4** | ↑ |

### Params NOT overridden by ANY preset:
- `EconomyParams` (all defaults used)
- `WageParams` (all defaults used)
- `InventoryParams` (all defaults used)
- `MarketParams` (all defaults used)
- `CreditParams` (all defaults used)
- `InvestmentParams` (all defaults used)
- `ProductivityParams` (all defaults used)
- `PricingParams` (all defaults used)
- `JobSearchParams` (all defaults used)
- `ForeclosureParams` (all defaults used)
- `TransferParams` (all defaults used)
- `LaborForceParams` (all defaults used — Real US uses `LaborForceParams()` default)
- `HousingParams` (UNUSED — dead code)

---

## Structural Observations

### Three Banking Systems Coexist
1. **CentralBank** (bank.jl) — Phase 1 legacy, still used as lender of last resort
2. **CommercialBank** (commercial_bank.jl) — Fractional reserve banking, handles working capital
3. **BankingSector** with 14 individual **Bank** objects (banking_sector.jl) — Phase 10, handles mortgages and firm loan tracking, insolvency, bailouts

All three are used simultaneously in step.jl. This creates parameter duplication (reserve_ratio, capital_requirement, deposit_rate, etc.) and makes it unclear which "bank" controls what.

### Parameter Flow: Some structs are passed to step!, others are embedded
- **Passed as kwargs to step!()**: All 18 param structs listed in the function signature
- **Embedded in Economy**: `BankingSector.params::BankingParams`, `HousingSector` fields
- **Embedded in entities**: `CommercialBank` has its own reserve_ratio, rates, etc.
- **Never passed anywhere**: `HousingParams`

---

## Recommendations

### High Priority
1. **Delete or wire `HousingParams`** — it's dead code that confuses documentation
2. **Extract hardcoded COLA parameters** → add to `WageParams` (target_cola_monthly, scaling thresholds)
3. **Extract hardcoded price adjustment speeds** → add to `PricingParams` (upward/downward asymmetric speeds)
4. **Extract hardcoded fiscal consolidation thresholds** → add to `Government` struct or new `FiscalParams`
5. **Extract inventory replenishment speed and production floor** → add to `InventoryParams`

### Medium Priority
6. **Consolidate banking parameters** — the three-bank system creates confusion. CreditParams, CommercialBank defaults, and BankingParams all define overlapping concepts.
7. **Add range validation** — no param struct has bounds checking. Add `@assert` or validation functions for:
   - Rates ∈ [0, 1] (tax rates, shares, probabilities)
   - SectorParams shares sum to ~1.0
   - Struct invariants (max > min thresholds)
8. **Extract stock market earnings margin** — `assumed_margin = 0.10` on step.jl:1965 should be a StockMarketParams field
9. **Extract depreciation cost scaling** — `capital_cost_per_unit = firm.wage_offer * 0.12` on step.jl:1688 should be in InvestmentParams

### Low Priority
10. **Remove deprecated `Firm.is_contractor`** field
11. **Standardize naming**: `_rate` vs `_speed` vs `_adjustment` for similar concepts
12. **Document which presets override which params** in a compatibility matrix
13. **Add preset for "All Stabilizers On"** that enables enhanced UI, PPP, stimulus checks simultaneously
