# DEP-01 Builder Task: Stock Market & Financial Wealth Effects

**Status:** Approved 2026-02-26
**Priority:** 8.7 (highest)
**Estimated effort:** 3-5 builder iterations

## Current State

The model ALREADY has a substantial stock market implementation in `src/econsim/types/stock_market.jl` and `src/econsim/step_phases.jl` (Phase 13c-13d). What exists:

### What's Working
- `StockMarketParams` struct (20 fields): bubble detection, crash mechanics, wealth effect, momentum
- `StockMarket` state struct: price_index, PE ratio, bubble state, returns, wealth_effect
- Price dynamics: earnings-driven valuation, P/E mean reversion, bubble/crash cycles, momentum
- Household investment: quintile-based participation (Q1:10% to Q5:90%), savings rates, share tracking
- Dividend distribution: firms pay dividends to households proportional to investment_wealth
- Wealth effect: MPC of 0.03 on paper gains, 1.5x asymmetry for losses
- Investment income tax: 10% flat rate on dividends/capital gains
- Bank dividends: distributed to wealthy households
- Unrealized gains tracking per household

### What's Missing / Needs Enrichment

1. **Real-world calibration to 1986-2025 trajectory**
   - Current: starts at index 100, grows via base_return + earnings
   - Need: validate that 40-year sim produces ~10x nominal growth (S&P 500: ~250 in 1986 → ~5000 in 2025 = 20x nominal, ~7x real)
   - Need: validate bubble timing is plausible (not matching exact dates, but producing 2-3 major bubbles in 40 years)

2. **Stock buyback tracking (separate from dividends)**
   - Current: buybacks modeled as shrinking initial_market_cap (line ~309 in stock_market.jl)
   - This is mechanically correct but not tracked as a flow
   - Need: buybacks were essentially illegal before 1982 (SEC Rule 10b-18). They exploded post-2005.
   - Need: time-varying buyback rate (0% pre-1982, low 1982-2000, high 2000+)
   - Historical data: S&P 500 buybacks grew from ~$50B/yr (early 2000s) to ~$800B/yr (2023)

3. **Capital gains / investment tax as time-varying**
   - Current: flat 10% investment_tax_rate
   - Real: capital gains tax changed multiple times:
     - 1986: 28% (Tax Reform Act raised it from 20%)
     - 1990: 28% (stayed)
     - 1997: 20% (Taxpayer Relief Act)
     - 2003: 15% (Jobs and Growth Tax Relief Act)
     - 2013: 20% + 3.8% NIIT = 23.8% (for high earners)
   - Effective rate much lower due to deferral, step-up at death, etc. (~10-15% effective)
   - This should be a `time_varying_exogenous` parameter

4. **Wealth distribution validation**
   - Current: quintile-based participation rates (Q1:10%, Q2:25%, Q3:50%, Q4:70%, Q5:90%)
   - Need: validate that after 40 years, top 10% holds ~90% of stock market wealth
   - Fed SCF data: top 1% holds ~54%, top 10% holds ~93% of stocks (2022)

5. **Dividend yield calibration**
   - Current: dividend_rate = 0.40 (40% of profits)
   - Real: S&P 500 dividend yield was ~3.5% in 1986, declined to ~1.5% by 2025
   - Payout ratio declined from ~50% to ~35% as buybacks replaced dividends

6. **YAML parameter metadata**
   - Create `config/param_metadata/stock_market_params.yaml` following the spec
   - Classify each of the 20 parameters (initial_condition, fixed_exogenous, simulation_knob, etc.)
   - Add real-world evidence, sources, ranges

## Builder Instructions

### Iteration 1: YAML Metadata + Calibration Research

1. Read the Parameter Metadata System Spec: `docs/PARAMETER_METADATA_SYSTEM_SPEC.md`
2. Read the existing stock market code: `src/econsim/types/stock_market.jl`
3. Read how it's wired in: `src/econsim/step_phases.jl` (search for "Phase 13c", "Phase 13d", "stock_market")
4. Create `config/param_metadata/stock_market_params.yaml` with full metadata for all 20 StockMarketParams fields
5. Classify each parameter and provide real-world evidence

### Iteration 2: Time-Varying Investment Tax Rate

1. Make `investment_tax_rate` in `GovernmentParams` (src/econsim/types/government.jl) support a schedule
2. Create the tax rate schedule: 1986=0.28, 1997=0.20, 2003=0.15, 2013=0.238
3. Since the sim doesn't have time-varying param infrastructure yet, implement it as a step function checked against simulation year
4. Update the YAML metadata

### Iteration 3: Buyback Flow Tracking + Time-Varying Rate

1. Add explicit buyback tracking (currently implicit in initial_market_cap shrinkage)
2. Make buyback rate time-varying: negligible pre-2000, ramping up 2000-2010, high 2010+
3. Track total_buybacks as a metric alongside total_dividends
4. Ensure the total shareholder return (dividends + buybacks) matches historical (~$1.5T/yr by 2025 era)

### Iteration 4: Validation Run

1. Run the simulation for 40 years with default parameters
2. Check:
   - Stock index grows ~7-20x nominal over 40 years (real US: ~20x nominal)
   - 2-3 major crashes occur (>30% drawdown)
   - Dividend yield trends downward over time
   - Top 10% wealth share in stocks is ~90%+
   - Wealth effect measurably affects consumption
3. If any check fails: diagnose and fix
4. Document results in `docs/meta_loop/audits/DEP-01-validation.md`

### Iteration 5: Registry Update + Cross-References

1. Update all cross-references in existing YAML files
2. Update `config/dimensions/registry.yaml` status to `implemented`
3. Update flows.yaml with any new explicit flow entries
4. Commit with comprehensive message

## Key Files to Read

- `src/econsim/types/stock_market.jl` — all stock market types + logic
- `src/econsim/step_phases.jl` — Phase 13c (stock market update), Phase 13d (household investment), Phase 13b (dividends)
- `src/econsim/types/economy.jl` — InvestmentParams.dividend_rate, EconomyParams
- `src/econsim/types/government.jl` — investment_tax_rate
- `src/econsim/types/household.jl` — investment_wealth, shares_held, etc.
- `src/econsim/markets/goods_market.jl` — MPC on investment income
- `docs/PARAMETER_METADATA_SYSTEM_SPEC.md` — YAML schema to follow
- `config/dimensions/DEP_SCHEMA.yaml` — DEP schema

## Validation Criteria (from DEP)

1. Stock price index grows 7-20x nominal 1986-2025
2. 2-3 major crashes (>30% drawdown) occur naturally
3. Dividend yield declines from ~3.5% to ~1.5% over 40 years
4. Top 10% wealth share includes 85-93% of equity value
5. Wealth effect: $1 increase in stock wealth → $0.03-0.05 increase in consumption
6. All existing anchor metrics still pass (NON-REGRESSION)

## Data Sources

- FRED: Wilshire 5000, Shiller CAPE ratio, S&P 500 earnings
- Fed Z.1 Flow of Funds: L.102/L.103 Household equity holdings
- BEA NIPA Table 7.1: Dividend income by sector
- Fed SCF: Stock ownership by wealth percentile
- IRS SOI: Capital gains realizations by income
- CBO: Corporate profit + capital gains tax projections
- S&P Global: Buyback data
