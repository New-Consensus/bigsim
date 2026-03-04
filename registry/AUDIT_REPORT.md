# Registry Audit Report: Parameters vs. Implementation

**Date:** 2026-03-04
**Method:** 5 parallel agents audited parameters against entity definitions and Julia simulation code

---

## Executive Summary

The registry contains **420+ parameters across 34 files**. Many are well-implemented and match the simulation code. However, the audit found **4 entire subsystems that are parameterized but not implemented**, plus numerous parameter-to-rule reference mismatches.

**By the numbers:**
- **~50 orphaned parameters** referencing rules that don't exist
- **~25 missing rules** claimed by parameters
- **~15 missing flows** referenced by parameters
- **4 entire subsystems** designed in registry but absent from simulation code
- **3 active value mismatches** between registry and code

---

## Critical: Unimplemented Subsystems

These parameter groups have YAML definitions but **zero simulation logic**.

### 1. Retirement System (6 params, 0% implemented)

Parameters define DB pensions, 401(k) contributions, employer match, funded ratios, and $44T in retirement assets. **None of this exists in the simulation.** No `RetirementFund` type in code. Households have generic `investment_wealth` but no retirement-account mechanics.

**Params:** `param.retirement.db_enrollment_rate`, `dc_enrollment_rate`, `contribution_rate_401k`, `employer_match_rate`, `funded_ratio_public`, `retirement_assets_total`

**Missing rules:** `rule.individual.retirement_enrollment`, `rule.individual.retirement_contribution`, `rule.firm.retirement_match`, `rule.retirement.market_impact`

### 2. Passive Investing (3 params, 0% implemented)

Parameters describe passive vs. active fund share, inflow rates, and price discovery sensitivity. **Code has zero distinction between passive and active investors.** All household investment is identical.

**Params:** `param.passive_investing.passive_share`, `passive_inflow_rate`, `active_valuation_sensitivity`

**Missing rules:** `rule.stock_market.passive_flows`, `rule.stock_market.price_discovery`, `rule.retirement_fund.allocation`

### 3. Union Dynamics (5 params, 0% implemented)

Parameters define union density (private/public), wage premium, layoff friction, and decline rate. **No union mechanics exist in the simulation.** Wages are union-agnostic.

**Params:** `param.union.union_density_private`, `union_density_public`, `union_wage_premium`, `layoff_friction_union`, `union_decline_rate`

**Missing rules:** `rule.firm.union_wage`, `rule.firm.layoff_friction`, `rule.government.union_wage`, `rule.labor_market.union_decline`

### 4. Market Concentration (5 params, 0% implemented)

Parameters define HHI index, barriers to entry, pricing power, winner-take-all dynamics. **Code has no concentration-based mechanics.** Markup is uniform across all firms (target 0.28).

**Params:** `param.concentration.concentration_index`, `barriers_to_entry`, `pricing_power`, `winner_take_all`, `top_quartile_threshold`

**Missing rules:** `rule.firm.competition`, `rule.firm.pricing` (concentration version), `rule.firm.entry`

---

## Critical: Dormant Subsystems

Parameters exist and are well-calibrated, but no rules consume them.

### 5. Healthcare (4 params, 0 rules)

Healthcare cost share (18% of income), employer health cost ($15K/yr), uninsured rate (8%), individual market premium (1.5x) are all defined but **never deducted from household budgets or added to firm labor costs.**

**Missing rules:** `rule.household.budget`, `rule.firm.labor_cost`, `rule.individual.coverage`

### 6. Education (6 params, 0 rules)

Tuition growth (3%/yr), graduation rate (60%), recession enrollment spike (1.3x), student debt ($30K), degree wage premium (50%), for-profit share (10%) are defined. University entity exists with types (CommunityCollege, Public4Year, ForProfit). **But no simulation rules implement any of it.**

**Missing rules:** `rule.university.tuition`, `rule.university.graduation`, `rule.university.enrollment`, `rule.individual.student_debt`, `rule.individual.education_wage`

### 7. Landlord Behavior (5 params, 0 rules)

Small landlord share, institutional share, rent stickiness, vacancy tolerance, eviction rate are parameterized. Landlord entity has 4 types (SmallIndividual, MidSize, Institutional, REIT). **But no landlord rules exist to consume any of these.**

**Missing rules:** `rule.landlord.distress`, `rule.landlord.behavior`, `rule.landlord.rent_setting`, `rule.landlord.eviction`

### 8. MBS Mechanics (2 params, 0 rules)

Agency MBS share and default transmission are parameterized. MBSPool entity is defined. **No rules implement securitization or default loss pass-through.**

**Missing rules:** `rule.mbs.securitization`, `rule.mbs.default_loss`

### 9. Gig Economy (4 params, 0 rules)

Platform availability, wage ratio, saturation factor, benefits coverage defined. Individual entity has gig fields (`employment_type`, `gig_monthly_income`, `gig_platform_type`). **But no rules implement gig entry, earnings, or transitions.**

**Missing rules:** `rule.individual.gig_entry`, `rule.individual.gig_income`, `rule.individual.gig_earnings`

---

## High: Active Value Mismatches

These parameters have different values in the registry vs. the Julia code.

| Parameter | Registry | Code | Fix |
|-----------|----------|------|-----|
| `param.investment.internal_finance_rate` | 0.60 (60%) | 0.08 (8%) | Registry was corrected based on evidence; code is stale |
| `param.market.mpc_investment_floor` | 0.10 | 0.30 | Registry was corrected; code is stale |
| `param.buyback.dividend_payout_ratio` | 0.30 | 0.40 (`InvestmentParams.dividend_rate`) | Contradicts `param.investment.dividend_rate` (0.40) |

---

## High: Parameter ID Mismatches in Rules

Housing rules reference parameter IDs that don't match the actual parameter names.

| Rule references | Actual parameter ID | Fix |
|----------------|---------------------|-----|
| `param.housing.rent_to_income_ratio` | `param.housing.rent_to_income_target` | Rename one |
| `param.housing.rent_growth_cap` | Split: `max_rent_increase` + `max_rent_decrease` | Add unified param or fix rule |
| `param.housing.vacancy_rent_sensitivity` | `param.housing.vacancy_target` | Rename or add param |

---

## High: Missing Parameters Referenced by Rules

Rules try to read parameters that don't exist in the registry.

| Rule | Reads param | Status |
|------|-------------|--------|
| `rule.taxation.fica_withholding` | `param.transfer.fica_employee_rate` | Parameter missing |
| `rule.taxation.fica_employer_match` | `param.transfer.fica_employer_rate` | Parameter missing |

---

## Medium: Calibration Flags

| Parameter | Value | Issue |
|-----------|-------|-------|
| `param.nonprofit.grant_coverage_rate` | 0.60 (60%) | 2x empirical average of ~29% (Urban Institute 2024) |
| `param.nonprofit.overhead_multiplier` | 1.30 (30%) | Above empirical 16-19%; should be ~1.20 |
| `param.credit.spread` | 0.02 (200bp) | 4-8x historical Fed discount window spread (25-50bp) |
| `param.investment.capital_productivity` | 0.50 | Flagged as high vs. empirical MPK of 0.08-0.15 |
| `param.market.wealth_draw_rate` | 0.08/mo | Flagged as aggressive; may deplete wealth too fast |

---

## Medium: Entity Design vs. Parameters

### Bank count: Entity spec says 6, code has 14

Entity spec (commercialbank.yaml) says "5 big + 1 community sector = 6 total." Code initializes 14 individual banks from `US_BANK_DATA`. Bailout tier parameters (tier1/2/3) work numerically with either count but documentation is misleading.

### Landlord types: 4 defined, 2 parameterized

Entity defines SmallIndividual, MidSize, Institutional, REIT. Only 2 behavior tiers exist in parameters (small vs. institutional). MidSize and REIT have no distinct behavioral parameters.

### Household rent_tier: defined but unused

Household entity has `rent_tier` field (premium/standard/budget) but zero parameters control it, no rules reference it, and no initialization sets it.

### Foreign sector: entity designed, not implemented

ForeignSector entity YAML defines trade flows, capital flows, exchange rates, treasury purchases. **None of this exists in simulation code.** The economy is closed.

---

## Medium: Buyback Implementation Mismatch

Registry models buybacks as a **firm-level capital allocation decision** (buyback_propensity=60%, competing with dividends and reinvestment). Code models them as an **aggregate time-varying schedule** (`BUYBACK_RATE_SCHEDULE`: 0.5%/yr in 1986 to 5.0%/yr by 2018) applied at the stock market level. The `buyback_propensity` and `buyback_price_multiplier` parameters are unused.

---

## Low: Flow Naming Consolidation

Transfer parameters reference individual program flows (`flow.government_to_household.eitc`, `.snap`, `.medicaid`) that have been consolidated into a single `flow.government_to_household.transfer_program`. Functional but naming is stale.

---

## Summary: What's Well-Implemented

These parameter groups match the code well:

- **Labor force** (14 params) - hiring/firing, layoff rates, contractor dampening
- **Firm dynamics** (16 params) - entry/exit, insolvency, recovery
- **Job search** (13 params) - search probabilities, reservation wages, matching
- **Wages** (9 params) - COLA, stickiness, adjustment speeds
- **Productivity** (3 params) - TFP, AI displacement
- **Inventory** (12 params) - replenishment, production buffer
- **Pricing** (11 params) - markup targets, adjustment speeds
- **Stock market** (20 params) - P/E, bubbles, crashes, wealth effects (90% match)
- **Economy-wide** (14 params) - scaling, sector shares, initialization
- **Fed policy** (15 params) - rates, QE, crisis tools
- **Banking** (13 params) - capital ratios, lending (mostly)
- **Bailout** (12 params) - tier thresholds, coverage, forced mergers
- **Transfer programs** (15 params) - EITC, UI, SNAP, SS
- **Stimulus** (30 params) - checks, enhanced UI, PPP
- **Fiscal stabilizers** (35 params) - debt brakes, automatic stabilizers
- **Housing market** (28 params) - prices, mortgages, LTV, foreclosure
- **Foreclosure** (4 params) - delinquency, REO

---

## Recommended Actions

### Tier 1: Fix now (data integrity)
1. Add missing FICA parameters (`fica_employee_rate`, `fica_employer_rate`)
2. Fix housing rule parameter ID mismatches (3 IDs)
3. Reconcile `internal_finance_rate` (code 0.08 vs registry 0.60)
4. Reconcile `mpc_investment_floor` (code 0.30 vs registry 0.10)
5. Fix `nonprofit.grant_coverage_rate` (0.60 -> 0.30)

### Tier 2: Mark unimplemented (honesty)
6. Add status field or note to unimplemented parameter groups: retirement, passive investing, unions, concentration, healthcare, education, landlord behavior, MBS mechanics, gig economy, foreign sector
7. Update bank count in entity spec (6 -> 14) or reconcile

### Tier 3: Implement or remove (design decisions)
8. Decide which dormant subsystems to implement vs. remove
9. Wire buyback parameters to firm-level logic or document as macro-only
10. Add landlord-type-specific parameters or simplify entity enum
