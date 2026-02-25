# Economy container and parameter structs for economic simulation

include("household.jl")
include("firm.jl")
include("bank.jl")
include("commercial_bank.jl")
include("banking_sector.jl")
include("fund.jl")
include("government.jl")
include("housing.jl")
include("housing_market.jl")
include("stock_market.jl")
include("federal_reserve.jl")
include("fiscal_stimulus.jl")

#==============================================================================#
# Parameter Structs
#==============================================================================#

"""
    LaborForceParams

Parameters controlling who counts as employed, unemployed, or out of the labor force —
and how people move between these statuses.

**Why this matters:** The official unemployment rate (U-3) only counts people actively
looking for work. But the broader picture (U-6) includes discouraged workers who gave up
searching and "marginally attached" workers. These parameters let the model capture both
the headline unemployment number and the full labor market health.

**Initial conditions:**

**init_caregiver_rate** sets what fraction of workers start as caregivers (stay-at-home
parents or eldercare providers). At 7%, this matches the roughly 7% of working-age Americans
who aren't working due to caregiving duties.

**init_discouraged_rate** is the starting fraction who gave up job hunting. At 0.25%, this
represents a healthy labor market — discouraged workers spike to 3-5% during recessions.

**Transitions from employment:**

**employed_to_caregiver** is how employed workers leave the labor force for caregiving.
At 0.5% monthly (~6% annually), this matches survey data on caregivers who quit work.

**Transitions from caregiving:**

**caregiver_to_unemployed** is how quickly caregivers re-enter the workforce. At 2.5%
monthly, most caregivers return within a few years — matching the average 4-5 year
caregiving spell before returning to work.

**Discouraged worker dynamics:**

The model has multiple paths into and out of discouraged status:
- **unemployed_to_discouraged_base** (2.5% monthly): baseline rate for anyone unemployed
- **unpowered_to_discouraged_6mo** (4%): higher rate after 6 months unemployed
- **unemployed_to_discouraged_12mo** (8%): much higher after a year — long-term unemployment
  creates "scarring" where workers stop believing they'll find work

**Getting people back into the labor force:**
- **discouraged_to_unemployed_base** (1.5%): normal re-entry rate — discouraged workers
  are more job-ready than average NILF since they recently searched
- **discouraged_to_unemployed_boom** (5%): when jobs are plentiful (unemployment < 4%),
  strong economic signals pull people back quickly
- **discouraged_to_unemployed_random** (0.5%): rare spontaneous re-entry when life
  circumstances change (child starts school, caregiver situation resolves)

**Feasibility guardrails:**

These parameters prevent the model from drifting into impossible labor force ranges over
long simulation horizons:
- **feasible_lfpr_floor/ceiling**: Labor force participation rate stays between 45-80%
- **feasible_u3_ceiling**: Unemployment capped at 30% (during severe crises)
- **feasibility_feedback_gain**: How strongly the model dampens transitions when approaching
  these bounds
"""
@kwdef struct LaborForceParams
    init_caregiver_rate::Float64 = 0.07        # 7% start as caregivers
    init_discouraged_rate::Float64 = 0.0025   # 0.25% start as discouraged (realistic ~2000s normal)
    employed_to_caregiver::Float64 = 0.005     # 0.5% monthly (adjusted up from 0.001 to match ~6% annual caregiver quit rate per survey data)
    caregiver_to_unemployed::Float64 = 0.025   # 2.5% monthly (caregiver->employed participation re-entry); was 0.012 (too low vs 4-5yr avg spell)
    unemployed_to_discouraged_base::Float64 = 0.025   # 2.5% monthly base rate (any unemployed person can become discouraged)
    unemployed_to_discouraged_6mo::Float64 = 0.04   # 4% monthly after 6mo unemployed
    unemployed_to_discouraged_12mo::Float64 = 0.08  # 8% monthly after 12mo
    discouraged_to_unemployed_base::Float64 = 0.015   # 1.5% monthly in normal times (slightly higher than 1% - discouraged workers are more job-ready than avg NILF)
    discouraged_to_unemployed_boom::Float64 = 0.05   # 5% monthly when unemp < 4% (jobs plentiful - strong pull back to labor force)
    discouraged_to_unemployed_random::Float64 = 0.005 # 0.5% monthly (rare spontaneous re-entry - life circumstances)

    # Phase 3: Feasibility guardrails for labor-state transitions.
    # These are soft control bands (not hard metric contracts) to prevent
    # transition drift into impossible LFPR/U3 ranges over long horizons.
    # Keep comfortably inside hard-fail bounds [40, 85] LFPR and [0, 35] U3.
    feasible_lfpr_floor::Float64 = 0.45
    feasible_lfpr_floor_emergency::Float64 = 0.40  # Emergency floor under severe U3 stress; aligns to hard contract lower bound
    feasible_lfpr_ceiling::Float64 = 0.80
    feasible_u3_ceiling::Float64 = 0.30
    feasibility_feedback_gain::Float64 = 8.0     # Higher = faster transition dampening near band edges

    # Layoff mechanics (extracted from labor_market.jl)
    max_layoff_rate::Float64 = 0.015          # Max fraction of workforce laid off per period (1.5% - more realistic vs 2% historical max)
    contractor_layoff_dampening::Float64 = 0.70 # Govt contractors fire at this fraction of max rate
end



"""
    SectorParams

Parameters for multi-sector economy (private, contractor, nonprofit, government, religious, self_employed).
"""
@kwdef struct SectorParams
    # Employment shares (must sum to ~1.0)
    # Based on BLS 2022 data: https://www.bls.gov/spotlight/2023/for-profit-nonprofit-and-government-sector-jobs-in-2022/home.htm
    # Private for-profit: 69.6%, Government: 13.4%, Nonprofit: 6.5%, Self-employed: 10.4%, Religious: ~1%
    # Note: "contractor" category (government contractors) estimated at ~3.3%
    private_employment_share::Float64 = 0.666    # ~69.6% private for-profit (adjusted for contractor split)
    contractor_employment_share::Float64 = 0.033  # ~3.3% government contractors (estimated)
    nonprofit_employment_share::Float64 = 0.062   # ~6.5% private nonprofit
    government_employment_share::Float64 = 0.128   # ~13.4% government (federal+state+local)
    religious_employment_share::Float64 = 0.010   # ~1.0% religious organizations
    self_employed_share::Float64 = 0.099          # ~10.4% self-employed (incorporated + unincorporated)

    # Government spending flow allocation (must sum to 1.0)
    # Aligned with real US federal spending patterns (see audit docs)
    # - Payroll: ~15-20% of discretionary spending
    # - Contracts: ~50%+ of discretionary (heavily defense)
    # - Grants: ~60-70% of discretionary (federal to state/local)
    # - Transfers: direct transfers outside mandatory programs
    govt_direct_payroll_share::Float64 = 0.25   # 25% → government establishments (was 50%)
    govt_grants_share::Float64 = 0.30          # 30% → nonprofit grants (was 20%)
    govt_contracts_share::Float64 = 0.35       # 35% → contractor firms (was 20%)
    govt_transfers_share::Float64 = 0.10       # 10% → household transfers (unchanged)

    # Wage multipliers relative to market
    private_wage_mult::Float64 = 1.0
    contractor_wage_mult::Float64 = 1.10     # Was 1.0 — reflects 10-25% premium for specialized/cleared work
    nonprofit_wage_mult::Float64 = 0.96      # Was 0.85 — closer to 97% reality (was too low)
    government_wage_mult::Float64 = 0.90     # ~10% wage penalty matches CBO data
    religious_wage_mult::Float64 = 0.82      # Was 0.70 — 18% gap realistic for clergy vs secular
    self_employed_wage_mult::Float64 = 0.85 # Was 0.80 — slight upward adjustment

    # Hiring speed multipliers (1.0 = normal)
    # Based on: OPM federal hiring ~101 days (0.45), contractor clearance delays (0.75),
    # nonprofit high turnover (0.60), religious informal processes (0.65)
    private_hiring_speed::Float64 = 1.0
    contractor_hiring_speed::Float64 = 0.75   # Federal contractors: 6-12mo cleared roles, 30-60d uncleared
    nonprofit_hiring_speed::Float64 = 0.60    # High turnover (19%) but mission screening
    government_hiring_speed::Float64 = 0.45   # OPM: 101 days avg (~45% of private 44-68d)
    religious_hiring_speed::Float64 = 0.65    # Less formal HR, faster than government

    # Firing speed multipliers (1.0 = normal)
    # Government firing is extremely difficult (civil service protections)
    private_firing_speed::Float64 = 1.0
    contractor_firing_speed::Float64 = 1.0    # Similar to private (at-will)
    nonprofit_firing_speed::Float64 = 0.60    # Board processes add friction
    government_firing_speed::Float64 = 0.20   # Very difficult: months of due process
    religious_firing_speed::Float64 = 0.55    # Informal but mission-sensitive

    # Entry/exit rates by sector (annual rates, applied monthly)
    private_entry_rate::Float64 = 0.10        # 10%/year
    private_exit_rate::Float64 = 0.08         # 8%/year
    contractor_entry_rate::Float64 = 0.05
    contractor_exit_rate::Float64 = 0.03
    nonprofit_entry_rate::Float64 = 0.03
    nonprofit_exit_rate::Float64 = 0.02
    # government, religious, self_employed: no entry/exit (handled specially)

    # Enable/disable multi-sector (backward compat)
    enable_sectors::Bool = true

    # Non-private sector reserve targeting (monthly operating-cost multiples)
    # Real-world benchmarks: nonprofits 3-6 months (NORI recommends 3mo minimum)
    govt_reserve_target_months::Float64 = 1.0       # Government establishments hold ~1 month reserve
    nonprofit_reserve_target_months::Float64 = 3.0  # Nonprofits hold 3 months (was 1.5, aligned with NORI)
    religious_reserve_target_months::Float64 = 2.0 # Religious orgs hold 2 months (was 1.5)

    # Hybrid fiscal rebalance for unused direct-payroll/grants budgets.
    # 0.0 = fully reallocate; 1.0 = fully hold back (austerity).
    govt_excess_stabilization_hold_share::Float64 = 0.20

    # Legacy cap knob (deprecated): retained for compatibility with old configs.
    govt_cash_cap_months::Float64 = 3.0

    # Government contract params
    contract_smoothing_weight::Float64 = 0.85  # Weight on previous revenue in smoothing (1-this for new target)
    contract_revenue_cap::Float64 = 1.5        # Max contract rev as multiple of avg private firm revenue
    contract_stimulus_cap::Float64 = 1.3       # Max contract multiplier during high unemployment
    contract_stimulus_threshold::Float64 = 0.06 # Unemployment above this triggers stimulus contracting
end

"""
    GovtSpendingFlow

Tracks how government spending flows through channels each step.
"""
@kwdef mutable struct GovtSpendingFlow
    total::Float64 = 0.0
    direct_payroll::Float64 = 0.0    # → government establishments
    grants::Float64 = 0.0            # → nonprofit establishments
    contracts::Float64 = 0.0         # → contractor firms (revenue)
    transfers::Float64 = 0.0         # → households directly
    # Supplemental government spending added after Phase 9a channel allocation.
    # These fields are reset each step and used for stock-flow reconciliation.
    supplemental_contracts::Float64 = 0.0
    supplemental_ui_backstop::Float64 = 0.0
    supplemental_stimulus_spending::Float64 = 0.0
    supplemental_stimulus_tax_cuts::Float64 = 0.0
    supplemental_stimulus_transfers::Float64 = 0.0
    supplemental_stimulus_checks::Float64 = 0.0
    supplemental_ppp::Float64 = 0.0
    supplemental_firm_entry::Float64 = 0.0
end

"""
    NonprofitParams

Parameters for nonprofit and religious organization funding mechanics.
US charitable giving is ~2% of GDP. Religious orgs receive ~31% of that.
Church-attending households (~40%) give 2-5% of income.
"""
@kwdef struct NonprofitParams
    overhead_multiplier::Float64 = 1.3   # Operating costs = wage_bill × this (overhead factor)
    grant_coverage_rate::Float64 = 0.60  # Grants target this fraction of nonprofit operating costs
    donation_rate::Float64 = 0.015       # Employed HH donate this fraction of income to nonprofits
    donation_safety_cap::Float64 = 0.05  # Max donation as fraction of wealth (safety cap)
    tithe_rate::Float64 = 0.035          # Religious tithing rate (3.5% of income)
    fee_coverage_rate::Float64 = 0.25    # Nonprofit fees cover this fraction of operating costs
    transfer_bottom_pct::Float64 = 0.50  # Government transfers target bottom X% of households
end

"""
    TransferParams

Parameters for government transfer programs (EITC, SNAP, Medicaid).
These represent ~\$870B/year in real-world transfers that act as automatic stabilizers.

# Programs
- **EITC + Child Tax Credit**: Work-conditioned transfers (~\$180B/year = ~0.66% of GDP)
- **SNAP (food assistance)**: Strong automatic stabilizer (~\$113B/year = ~0.41% of GDP)
- **Medicaid**: Modeled as consumption boost for eligible households (~\$580B federal/year = ~2.1% of GDP)
"""
@kwdef struct TransferParams
    # EITC + Child Tax Credit (combined work-conditioned transfers)
    eitc_enabled::Bool = true
    eitc_income_threshold::Float64 = 0.80    # Eligible if income < 80% of median wage
    eitc_max_benefit_rate::Float64 = 0.15    # Max benefit = 15% of median wage per month
    eitc_phase_out_start::Float64 = 0.40     # Phase out starts at 40% of median
    eitc_phase_out_rate::Float64 = 0.20      # Reduces by 20 cents per dollar above phase_out_start
    eitc_phase_in_rate::Float64 = 0.30       # 30 cents per dollar earned in phase-in range

    # SNAP (food assistance) — STRONG automatic stabilizer
    snap_enabled::Bool = true
    snap_income_threshold::Float64 = 0.50    # Eligible if income < 50% of median wage (~130% FPL)
    snap_max_benefit::Float64 = 0.08         # Max monthly benefit = 8% of median wage (~\$400/mo)
    snap_benefit_reduction_rate::Float64 = 0.30  # Benefit reduces by 30 cents per dollar of income
    snap_recession_multiplier::Float64 = 0.15    # +15% spending per 1pp unemployment above baseline
    snap_baseline_unemployment::Float64 = 0.05   # Baseline unemployment for recession calc

    # Medicaid (modeled as reduced cost of living for eligible households)
    medicaid_enabled::Bool = true
    medicaid_income_threshold::Float64 = 0.55  # Eligible if income < 55% of median (~138% FPL)
    medicaid_consumption_boost::Float64 = 0.05 # Effectively increases disposable income by 5%
end

"""
    FiscalLaborStabilizerParams

Parameters controlling automatic fiscal stimulus that kicks in during recessions —
the government's built-in economic shock absorbers.

**Why this matters:** When unemployment rises, the government automatically spends more
on unemployment benefits, food stamps, and other safety-net programs. This "automatic
stabilizer" effect cushions downturns without requiring explicit Congressional action.
These parameters model that behavior.

**The basic stabilizer (transfer uplift):**

**u3_target** is the unemployment rate the model considers "normal." At 4.5%, this matches
the modern NAIRU (Non-Accelerating Inflation Rate of Unemployment). When unemployment
rises above this, the stabilizer kicks in.

**u3_response_gain** controls how strongly the government reacts to each percentage point
of unemployment. At 0.8, a 1% increase in unemployment above target triggers roughly 0.8%
more transfer spending — a moderate response that stabilizes without being excessive.

**debt_brake_start/debt_brake_full** prevent unlimited spending. At 80% debt/GDP, stimulus
starts tapering; at 150%, it's fully suppressed. This prevents the model from simulating
endless deficit spending with no consequences.

**max_transfer_uplift** caps the total stimulus at 10% above baseline — reasonable
for a model where additional spending stays modest relative to the economy.

**smoothing_months** uses a 6-month rolling average to prevent the stabilizer from
bouncing wildly with monthly unemployment fluctuations.

**Revenue-side debt control (surtax):**

When debt gets too high, the model phases in a surcharge on taxpayers:

**debt_revenue_start** (55%) and **debt_revenue_full** (125%) trigger a progressive
surtax as debt rises. At maximum, this adds 60% to tax liability — a strong incentive
to bring debt under control.

**debt_revenue_relief_u3_start/full/floor** relax this surtax during severe recessions —
above 7% unemployment, the surtax starts declining; above 11%, it hits a floor at 40%
of maximum. This prevents a debt spiral from forcing harmful austerity during crises.

**Primary balance guardrail:**

**debt_primary_balance_start** (100%) and **debt_primary_balance_full** (180%) gradually
cut government spending as debt rises. At maximum, this can cut spending by 35% —
strong enough to matter but not catastrophic.

Similar to the revenue stabilizer, this spending cut is relaxed during high unemployment
(above 7%) to avoid deepening recessions.

**The big picture:** These parameters create a government that helps during downturns but
has guardrails against infinite deficits — roughly modeling how real fiscal policy works.
"""
@kwdef struct FiscalLaborStabilizerParams
    enabled::Bool = true
    # Realism audit: NAIRU is 4-5% in 2020s, 3% is below full employment (was 0.03)
    u3_target::Float64 = 0.045                 # Slack target for activating stabilizer uplift (was 0.03)
    u3_response_gain::Float64 = 0.8           # Transfer uplift sensitivity per 1.0 U3 gap
    # Realism audit: US debt is ~122% of GDP, 15% threshold is meaningless (was 0.15)
    debt_brake_start::Float64 = 0.80          # Start tapering uplift above 80% debt/GDP (was 0.15)
    # Realism audit: at 60%, stabilizer is always suppressed at US debt levels (was 0.60)
    debt_brake_full::Float64 = 1.50           # Fully suppress uplift at 150% debt/GDP (was 0.60)
    max_transfer_uplift::Float64 = 0.10       # Cap uplift at +10% above baseline transfers
    smoothing_months::Int = 6                 # EMA horizon for multiplier smoothing

    # Phase 4: revenue-side debt stabilizer (orthogonal to transfer eligibility rules).
    debt_revenue_stabilizer_enabled::Bool = true
    debt_revenue_start::Float64 = 0.55        # Start surcharge ramp modestly earlier (55% debt/GDP) to reduce prolonged high-debt drift
    debt_revenue_full::Float64 = 1.25         # Reach max surcharge earlier in sustained stress while staying below hard-fail frontier
    debt_revenue_max_surtax::Float64 = 0.60   # Slightly stronger emergency cap (+60%) to improve debt control in high-ratio seeds
    debt_revenue_relief_u3_start::Float64 = 0.07  # Start tapering surcharge above 7% U3
    debt_revenue_relief_u3_full::Float64 = 0.11   # Reach minimum relief floor at/above 11% U3
    debt_revenue_relief_floor::Float64 = 0.40     # Preserve at least 40% of surcharge under high slack to avoid debt runaway

    # Phase 4: debt-state spending guardrail to enforce bounded primary-balance consolidation.
    debt_primary_balance_enabled::Bool = true
    debt_primary_balance_start::Float64 = 1.00    # Activate guardrail at 100% debt/GDP
    debt_primary_balance_full::Float64 = 1.80     # Reach full guardrail pressure by 180% debt/GDP
    debt_primary_balance_max_cut::Float64 = 0.35  # Cap at 35% cut to planned spending under extreme debt stress
    debt_primary_balance_u3_relief_start::Float64 = 0.07  # Start relaxing spending cuts above 7% U3
    debt_primary_balance_u3_relief_full::Float64 = 0.12   # Reach maximum labor relief at/above 12% U3
    debt_primary_balance_u3_relief_floor::Float64 = 0.40  # Preserve at least 40% of cut pressure in deep slack

    # Phase 4: debt-stock levy to stabilize prolonged high debt when flow channels are insufficient.
    debt_stock_levy_enabled::Bool = false
    debt_stock_levy_start::Float64 = 1.10     # Start levy ramp above 110% debt/GDP (late-stage stress zone)
    debt_stock_levy_full::Float64 = 2.20      # Reach max levy around contract hard-fail frontier (220% debt/GDP)
    debt_stock_levy_max_rate::Float64 = 0.015 # Monthly emergency levy cap: 1.5% of taxable stock base
    debt_stock_levy_u3_relief_start::Float64 = 0.07  # Start tapering levy above 7% U3
    debt_stock_levy_u3_relief_full::Float64 = 0.12   # Reach relief floor at/above 12% U3
    debt_stock_levy_u3_relief_floor::Float64 = 0.30  # Preserve 30% levy pressure under deep slack to avoid debt runaway

    # Phase 4: debt-state surplus target to cap spending when debt stress is persistent.
    # This targets sustained deficit closure directly (orthogonal to transfer eligibility),
    # while retaining unemployment relief taper to avoid forcing austerity in deep slack.
    debt_surplus_target_enabled::Bool = false
    debt_surplus_target_start::Float64 = 1.00          # Activate surplus targeting above 100% debt/GDP
    debt_surplus_target_full::Float64 = 1.90           # Reach max target before hard-fail frontier
    debt_surplus_target_max_annual_gdp_share::Float64 = 0.04  # Max annualized primary surplus target: 4% of GDP
    debt_surplus_target_u3_relief_start::Float64 = 0.07  # Start tapering target above 7% U3
    debt_surplus_target_u3_relief_full::Float64 = 0.12   # Reach relief floor at/above 12% U3
    debt_surplus_target_u3_relief_floor::Float64 = 0.20  # Preserve 20% target pressure in deep slack
end

"""
    EconomyParams

Core parameters for economy initialization and simulation.

# Fields
- `n_households::Int`: Number of households (default: 1000)
- `n_firms::Int`: Number of firms (default: 100)
- `base_wage::Float64`: Starting wage level (default: 10.0)
- `base_productivity::Float64`: Output per worker (default: 1.0)
- `base_markup::Float64`: Initial firm markup (default: 0.20)
- `initial_wealth::Float64`: Mean household wealth (default: 100.0)
- `wealth_inequality::Float64`: Std dev of log-normal wealth (default: 0.5)
- `initial_firm_cash::Float64`: Starting cash per firm (default: 1000.0)
- `output_buffer::Float64`: Extra production beyond expected demand (default: 0.1)
"""
@kwdef struct EconomyParams
    n_households::Int = 1000
    n_firms::Int = 80
    base_wage::Float64 = 1961.0    # 1986 US median monthly household income ($23,530/yr, Census P60-159)
    base_productivity::Float64 = 1.0
    base_markup::Float64 = 0.28   # 28% base markup: balances between real US ~20-25% and need for ~8-10% net margin after costs
    initial_wealth::Float64 = 38000.0  # 1986 US median household net worth (1989 SCF ~$44k deflated)
    wealth_inequality::Float64 = 0.5
    initial_firm_cash::Float64 = 40000.0   # 1986 small business working capital (~$40k, 2-3 months wages)
    output_buffer::Float64 = 0.2  # Increased from 0.1 for more production buffer
    # Warm-start initialization knobs (tunable via API)
    init_employment_rate::Float64 = 0.930    # Initial 7% unemployment — slightly above natural rate to prevent init overshoot
    init_inventory_months::Float64 = 2.9     # Initial inventory in months of demand
    init_debt_multiplier::Float64 = 4.6      # Initial govt debt as multiple of monthly GDP → ~38.5% debt/GDP (1986 US)
    init_loan_fraction::Float64 = 0.40       # Fraction of firms with initial loans (reduced to lower initial interest burden)
    init_loan_months::Float64 = 3.0          # Loan size in months of wage bill (reduced for healthier starts)
    init_retained_earnings::Float64 = 1.5    # Retained earnings as multiple of firm cash
    init_borrower_cash::Float64 = 1.0        # Cash multiplier for borrowing firms (1.0 = no reduction)
    sector_params::SectorParams = SectorParams()
end

"""
    WageParams

Parameters controlling wage dynamics and labor market adjustment.

**base_wage** sets the baseline "normal" wage level in the economy, used as a reference
point for average wages and as a fallback when no one is employed. Set to the actual 1986
Census median household income (\$23,530/yr = \$1,961/mo).

**min_wage** is the legal floor on wages — the 1986 federal minimum of \$3.35/hr. No firm
can pay less than this, even if unprofitable.

**wage_adjustment_speed** controls how fast firms adjust wages in response to labor market
conditions. At 0.02, firms move wages up to 2% per month toward where market pressure
points. This is moderated by how tight or slack the market is.

**max_wage_increase / max_wage_decrease** cap how much wages can move in a single month.
The increase cap (0.7%/mo ≈ 8.4%/yr) matches peak wage growth observed in 2021-2023.
The decrease cap (0.1%/mo ≈ 1.2%/yr) reflects the rarity of nominal wage cuts — only
about 2.5% of workers get pay cuts in a typical year (Schmitt-Grohé & Uribe).

**downward_stickiness** controls how slowly wages fall vs rise. Set to 0.7, meaning
downward adjustments happen at 30% the speed of upward ones. Employers strongly prefer
layoffs over pay cuts — research shows only 2.5% of workers experience nominal wage
reductions annually (Bewley 1999, Schmitt-Grohé & Uribe 2012).

**reservation_premium** is the "what's it worth to make me move?" factor — how much more
an employed worker needs to be offered before switching jobs. Set to 5%, matching the
typical 2-5% wage premium observed for job switchers in controlled studies (Krueger &
Mueller 2016, Central Bank of Ireland 2024).

**reservation_decay_rate** controls how quickly unemployed workers lower their expectations.
At 0.5%/month (~6%/yr), this matches Krueger & Mueller's finding that reservation wages
decline 2.5-7% annually during unemployment.

**COLA parameters** model institutional wage floors — union contracts, minimum wage
indexing, and inflation expectations that create baseline wage growth even in equilibrium.
The target rate of 1.8%/yr matches historical Social Security COLA (~2%) and typical
union contract escalators (1-3%). COLA scales down as unemployment rises: full effect
below 4.5% (NAIRU), gradually reduced up to 10%, and minimal (30%) above 10%.
"""
@kwdef struct WageParams
    base_wage::Float64 = 1961.0    # 1986 median monthly household income ($23,530/yr, Census P60-159)
    min_wage::Float64 = 559.45    # 1986 federal minimum wage ($3.35/hr × 167 hrs/mo)
    wage_adjustment_speed::Float64 = 0.02   # Moderate adjustment (reduced from 0.03 to prevent wage-price spiral at scale)
    max_wage_increase::Float64 = 0.007      # Max 0.7% monthly = ~8.4% annual cap (captures 2021-2023 peak wage growth: BLS AHE 5.1%, ECI 6.1%, Atlanta Fed 6.7%, low-wage 7.5%)
    max_wage_decrease::Float64 = 0.001      # Max 0.1% monthly decline (~1.2% annual); reflects rare actual wage cuts (2.5% of workers annually per Schmitt-Grohé & Uribe)
    downward_stickiness::Float64 = 0.7      # Wages fall at 30% the speed they rise (Bewley 1999: employers prefer layoffs over pay cuts)
    reservation_premium::Float64 = 1.05    # 5% above current wage to switch jobs (Krueger & Mueller 2016; typical switcher premium 2-5%)
    reservation_decay_rate::Float64 = 0.005  # 0.5% per month (~6%/year) — aligns with empirical 2.5-7% annual decline

    # COLA (cost-of-living adjustment) parameters
    # Institutional wage floor: union contracts (1-3%), Social Security COLA (~2%), federal employee raises (~2-3%)
    # 1.8%/year is high end of union contracts but reasonable as institutional floor adding ~1% to inflation
    target_cola_monthly::Float64 = 0.0015        # 1.8%/year institutional wage floor (was 0.002 = 2.4%)
    cola_severe_slack_threshold::Float64 = 0.10  # Unemployment above this → minimal COLA
    cola_severe_slack_rate::Float64 = 0.30       # COLA multiplier during severe slack (30% of normal)
    cola_scaling_threshold::Float64 = 0.045       # Unemployment above this → COLA scales down (4.5% ≈ NAIRU)
    cola_scaling_coefficient::Float64 = 0.70     # Coefficient for COLA interpolation
    cola_scaling_range::Float64 = 0.04           # Divisor for COLA interpolation range
    # Average corporate margins are 5-8%, not 10% — 5% threshold allows marginally profitable firms COLA
    cola_margin_threshold::Float64 = 0.05        # Firm margin above this → full COLA application (was 0.10)
end

"""
    InventoryParams

Parameters for inventory management and production adjustment.

# Fields
- `target_months::Float64`: Desired inventory coverage (default: 2.0)
- `min_months::Float64`: Urgent restocking threshold (default: 0.5)
- `max_months::Float64`: Urgent cutback threshold (default: 4.0)
- `depreciation_rate::Float64`: Monthly spoilage/obsolescence (default: 0.02)
- `production_adjustment_speed::Float64`: Max change per period (default: 0.2)
"""
@kwdef struct InventoryParams
    target_months::Float64 = 1.5      # BUG 25 compensation: lower demand → less inventory needed
    min_months::Float64 = 0.5
    max_months::Float64 = 4.0
    depreciation_rate::Float64 = 0.02
    production_adjustment_speed::Float64 = 0.2
    replenishment_speed::Float64 = 0.30    # Rebuild inventory at 30% of gap per period
    production_buffer::Float64 = 0.05      # 5% buffer above expected demand
    min_demand_fraction::Float64 = 0.50    # Don't produce below 50% of expected demand (keep factory running)
    demand_pressure_blend_weight::Float64 = 0.20  # Phase 5: moderate carry-over of realized pressure into production target (reduce lag without overshoot)
    demand_pressure_cap::Float64 = 0.15           # Cap pressure deviation around neutral (1.0) to damp cross-seed whiplash
    demand_pressure_inventory_weight::Float64 = 0.20  # Phase 5: moderate pressure contribution in inventory controller expected-demand updates
    expected_demand_adjustment_cap::Float64 = 0.06    # Max ±6% monthly expected_demand update after blending inventory + pressure signals
end

"""
    MarketParams

Parameters for goods market clearing mechanism.

# Fields
- `price_sensitivity::Float64`: β in logit demand model (default: 2.0)
- `rationing_threshold::Float64`: Demand/supply ratio to trigger rationing (default: 1.01)
- `demand_price_elasticity::Float64`: Price elasticity of demand (default: -0.5).
  Scales desired consumption by (avg_price / baseline_price)^elasticity.
  At -0.5, a 10% price increase reduces demand by ~5% (standard macro estimate).
"""
@kwdef struct MarketParams
    price_sensitivity::Float64 = 2.0
    rationing_threshold::Float64 = 1.01
    demand_price_elasticity::Float64 = -0.5

    # Consumption behavior (extracted from goods_market.jl)
    consumption_floor_pct::Float64 = 0.30      # Min consumption = this × avg wage (subsistence floor)
    wealth_draw_rate::Float64 = 0.08           # Monthly fraction of wealth drawn for consumption
    mpc_investment_floor::Float64 = 0.30       # Floor for MPC on investment income (dividends)
    mpc_investment_offset::Float64 = 0.25      # MPC on investment = max(floor, h.mpc - this)
end

"""
    CreditParams

Parameters for central bank lending and commercial bank operations.

# Fields
## Central Bank (Lender of Last Resort)
- `max_single_loan::Float64`: Maximum loan to one firm (default: 2,075,000.0)
- `max_loan_to_value::Float64`: Max loan as fraction of assets (default: 0.8)
- `spread::Float64`: Lending rate = base + spread (default: 0.02)
- `deposit_spread::Float64`: Deposit rate = base - spread (default: 0.01)

## Commercial Bank
- `reserve_ratio::Float64`: Required reserve ratio (default: 0.10)
- `capital_requirement::Float64`: Basel-like capital ratio (default: 0.08)
- `initial_bank_capital::Float64`: Starting bank capital (default: 2,075,000.0)
"""
@kwdef struct CreditParams
    # Central bank params
    max_single_loan::Float64 = 2_075_000.0      # 1000x base_wage (scaled from legacy 10_000 at base_wage=10)
    max_loan_to_value::Float64 = 0.8
    spread::Float64 = 0.02
    deposit_spread::Float64 = 0.01
    
    # Commercial bank params
    reserve_ratio::Float64 = 0.10
    capital_requirement::Float64 = 0.08
    initial_bank_capital::Float64 = 2_075_000.0 # 1000x base_wage (scaled from legacy 10_000 at base_wage=10)
end

"""
    InvestmentParams

Parameters for firm investment decisions.

# Fields
- `profit_threshold::Float64`: Min profit rate to trigger investment
- `capacity_gap_threshold::Float64`: Min capacity utilization to trigger
- `investment_rate::Float64`: Fraction of gap to invest per period
- `depreciation_rate::Float64`: Capital depreciation per period
- `capital_productivity::Float64`: Output per unit of capital
- `max_leverage::Float64`: Max debt/equity for investment loans
- `internal_finance_rate::Float64`: Fraction of investment from retained earnings
- `investment_loan_rate::Float64`: Annual rate on investment borrowing
- `investment_principal_repayment_rate::Float64`: Monthly principal amortization on investment debt
- `dividend_rate::Float64`: Fraction of profits paid as dividends
"""
@kwdef struct InvestmentParams
    profit_threshold::Float64 = 0.02        # 2% profit rate to consider investing (easy trigger)
    capacity_gap_threshold::Float64 = 0.75  # Invest when capacity util > 75% (lower bar)
    investment_rate::Float64 = 0.12         # Fill 12% of capacity gap per period (faster recirculation of retained earnings)
    depreciation_rate::Float64 = 0.010      # 1% monthly = ~11% annual depreciation (realistic)
    depreciation_cost_fraction::Float64 = 0.12  # Depreciation cost per unit as fraction of wage (~$235 at base_wage=1961)
    capital_productivity::Float64 = 0.5     # Output per unit capital
    max_leverage::Float64 = 1.5             # Max debt/equity ratio (US avg ~1.0-2.0 for leveraged firms)
    internal_finance_rate::Float64 = 0.08   # 8% from retained earnings (firms prefer external, matching pecking order in practice)
    investment_loan_rate::Float64 = 0.05    # 5% annual on investment loans
    investment_principal_repayment_rate::Float64 = 0.007  # 0.7%/month principal amortization (~8.4%/year, long-lived capex financing)
    dividend_rate::Float64 = 0.40           # 40% of profits as dividends (S&P 500 typical; recirculates profit to demand)
    capital_cost_base::Float64 = 1961.0     # Base cost of 1 unit of capital at productivity=1.0 (= base_wage, set during init)
end

"""
    ProductivityParams

Parameters for productivity growth dynamics.

# Fields
- `base_growth_rate::Float64`: Monthly TFP growth (default: 0.0005 = 0.05%/month ≈ 0.6%/year)
- `investment_boost::Float64`: Extra productivity per unit investment/capital (default: 0.001)
- `max_productivity::Float64`: Cap to prevent runaway growth (default: 10.0)
"""
@kwdef struct ProductivityParams
    base_growth_rate::Float64 = 0.00025     # 0.025%/month ≈ 0.3%/year baseline TFP growth (post-2010 US slowdown, but not zero)
    investment_boost::Float64 = 0.001       # Productivity gain from investment (learning by doing)
    max_productivity::Float64 = 10.0        # Cap to prevent runaway
end

"""
    PricingParams

Parameters for dynamic markup/pricing behavior.

# Fields
- `min_markup::Float64`: Floor for markup (default: 0.05 = 5%)
- `max_markup::Float64`: Ceiling for markup (default: 0.40 = 40%)
- `markup_adjustment_speed::Float64`: How fast markup adjusts (default: 0.01 = 1%/period)
- `high_inventory_threshold::Float64`: Months of inventory to trigger price cuts (default: 3.0)
- `low_inventory_threshold::Float64`: Months of inventory to trigger price hikes (default: 1.0)
"""
@kwdef struct PricingParams
    min_markup::Float64 = 0.10              # Minimum 10% markup (prevents race to bottom)
    max_markup::Float64 = 0.35              # Maximum 35% markup (room above target for pricing power)
    target_markup::Float64 = 0.28            # 28% target markup: anchors margins at ~8-10% net after costs
    markup_adjustment_speed::Float64 = 0.004 # 0.4% per period from inventory signal (tuned to push inflation solidly above 1%)
    markup_reversion_speed::Float64 = 0.06  # 6% of gap per period toward target (slower reversion → firms hold higher markups → more price pressure)
    high_inventory_threshold::Float64 = 3.0 # Cut prices above 3.0 months inventory
    # BUG 24 FIX: With inventory-aware production, firms maintain target inventory.
    # BUG 25 adjustment: target reduced from 2.0 to 1.5 months due to lower
    # goods demand after fixing the consumption budget bug. Neutral zone 0.5-3.0.
    low_inventory_threshold::Float64 = 0.5  # Raise prices below 0.5 months inventory
    # Asymmetric price adjustment speeds (prices are "sticky downward" in real economies)
    price_adjustment_speed_up::Float64 = 0.50   # 50% per period — fast repricing upward
    price_adjustment_speed_down::Float64 = 0.25 # 25% per period — sticky downward (menu costs, loss aversion)
    # Phase 5: demand-aware damping around weak nominal demand. Pressure < 1.0
    # means realized demand is below available private supply in recent clearing.
    weak_demand_pressure_threshold::Float64 = 1.00  # Start damping as soon as realized pressure drops below neutral to avoid weak-demand drift
    weak_demand_markup_upshift_floor::Float64 = 0.40  # Keep at least 40% of markup-up impulse under severe weakness
    weak_demand_markup_downshift_floor::Float64 = 0.55 # Keep at least 55% of markdown impulse under severe weakness
    weak_demand_price_cut_floor::Float64 = 0.50       # Keep at least 50% of downward repricing speed under severe weakness
end

"""
    FirmDynamicsParams

Parameters for firm entry and exit dynamics.

# Fields
- `entry_profit_threshold::Float64`: Industry profit rate to attract entry (default: 0.08)
- `exit_loss_months::Float64`: Months of losses before exit (default: 6)
- `min_entry_credit::Float64`: Minimum available credit for new firm (default: 5000.0)
- `startup_capital::Float64`: Initial capital for new firm (default: 500.0)
- `startup_cash::Float64`: Initial cash for new firm (default: 1000.0)
- `min_unemployment_for_entry::Float64`: Unemployment needed for labor (default: 0.03)
- `max_firms::Int`: Maximum number of firms allowed (default: 200)
- `entry_rate::Float64`: Max firms to create per period as % of current (default: 0.02)
"""
@kwdef struct FirmDynamicsParams
    entry_profit_threshold::Float64 = 0.05  # 5% avg profit rate attracts entry (must be genuinely profitable)
    exit_loss_months::Int = 24              # Exit after 24 months of losses (prevents bankruptcy cascades)
    min_entry_credit::Float64 = 100000.0     # 1986 SBA loan threshold (~$100k credit needed to start)
    startup_capital::Float64 = 30000.0      # 1986 small business startup cost (~$30k)
    startup_cash::Float64 = 30000.0         # 1986 small business startup cash (~$30k)
    min_unemployment_for_entry::Float64 = 0.035  # Need 3.5% unemployed (frictional+structural = labor available; was 0.02 too low)
    max_firms::Int = 0                      # Population cap (0 = auto: 1.5× n_firms parameter)
    entry_rate::Float64 = 0.015              # Max 1.5% of firms can enter per period (slower to prevent overshoot)
    min_firm_employees::Int = 5             # Minimum employees for viability
    # Phase 7: composition-aware entry allocation weights.
    # Replacement uses recent exits to preserve establishment composition;
    # expansion uses target-share deficits to refill underweight sectors.
    entry_replacement_weight::Float64 = 1.0
    entry_expansion_weight::Float64 = 0.5
    entry_floor_weight::Float64 = 0.05
    # Phase 7 Step 3: composition-aware exit-pressure modulation.
    # Relief factors are bounded and only soften non-terminal exit channels for
    # underweight private/contractor cohorts (debt insolvency remains immediate).
    exit_relief_private_max::Float64 = 1.30
    exit_relief_contractor_max::Float64 = 1.45
    exit_relief_deficit_half_saturation::Float64 = 0.20
    exit_relief_insolvency_weight::Float64 = 0.35
    exit_relief_zero_employee_weight::Float64 = 1.0
    exit_relief_micro_weight::Float64 = 0.70
    # Insolvency recovery (gradual reset when firm becomes solvent again)
    insolvency_recovery_threshold::Int = 6  # Above this many months insolvent, recovery is gradual
    insolvency_recovery_rate::Int = 2       # Months to reduce per period during gradual recovery
end

"""
    FirmDebtParams

Parameters for firm debt and insolvency dynamics (Phase 8).

# Fields
## Leverage Limits
- `max_debt_to_revenue::Float64`: Maximum debt as multiple of annual revenue (default: 3.0)
  US corporate debt-to-revenue averages 2-3x for investment-grade firms.

## Debt Service
- `principal_repayment_rate::Float64`: Monthly principal repayment as fraction of debt (default: 0.01)
  At 1%/month, debt is fully repaid in ~8 years (with interest, longer).
- `working_capital_principal_repayment_multiplier::Float64`: Segment multiplier for
  working-capital principal amortization (default: 0.8). This allows shorter-horizon
  revolving credit paydown to be tuned separately from investment debt amortization.
- `base_interest_rate::Float64`: Base annual interest rate for new borrowing (default: 0.05)
  Individual firms may pay spreads above this based on risk.

## Insolvency Triggers
- `insolvency_months::Int`: Consecutive months of debt distress before insolvency (default: 3)
  Debt distress = unable to cover debt service from operating cash flow.
- `distress_cash_threshold::Float64`: Firm is in distress if cash < this × monthly debt service (default: 1.0)

# Notes
Firm insolvency cascades:
1. Revenue declines → can't cover debt service
2. After `insolvency_months` of distress → firm becomes insolvent
3. Insolvent firms: lay off all workers, default on loans
4. Defaults become bank bad debt (tracked for Phase 10 banking sector)

Debt service = interest + principal repayment, paid before dividends.
This creates financial fragility: leveraged firms are first to fail in downturns.
"""
@kwdef struct FirmDebtParams
    # Leverage limits
    max_debt_to_revenue::Float64 = 3.0        # Max debt = 3x annual revenue

    # Debt service
    principal_repayment_rate::Float64 = 0.01  # Baseline 1%/month principal paydown before segment multiplier
    working_capital_principal_repayment_multiplier::Float64 = 1.0  # Effective WC paydown = base × multiplier (default keeps existing behavior)
    base_interest_rate::Float64 = 0.05        # 5% annual base rate
    distress_cash_retention::Float64 = 0.80   # Keep this fraction of cash during partial debt payment

    # Insolvency triggers
    insolvency_months::Int = 6                # Months of distress before failure (longer to survive cyclical downturns)
    distress_cash_threshold::Float64 = 0.5    # Distressed if cash < 0.5x monthly debt service (more forgiving)
end

"""
    JobSearchParams

Parameters controlling how workers search for jobs and how firms set wages.

**Worker Search Behavior:**

**employed_search_prob** controls how often employed workers quietly look for better opportunities.
At 5% (0.05), about 1 in 20 workers are actively job hunting at any given time. This is
realistic — Federal Reserve analysis of Census data shows roughly 4.3% of employed workers
search monthly, though younger workers search more (7% of 16-24 year-olds) while older
workers search much less (2.3% of 45+). This parameter directly affects wage growth through
job switching, which is how most workers negotiate meaningful raises.

**unemployed_search_prob** is how aggressively unemployed workers look for work. At 92%, most
unemployed people are actively searching — matching the fact that not everyone does formal
job search (some rely on informal networks, take time off, or give up temporarily).

**search_sample_size** is how many job offers a worker considers before deciding. Set to 3,
this is a modeling choice to generate realistic matching outcomes. In reality, workers receive
far fewer offers (about one every 3-4 months), but 3 represents the "effective" comparison
opportunities that drive wage dispersion in the model.

**quit_threshold** is the minimum pay bump needed to make someone leave their current job.
At 8%, a worker earning \$50,000 would need a \$54,000 offer to quit. Research shows typical
switchers see 5-10% gains in tight markets, 0-3% in normal times. The 8% level captures
worker risk aversion — switching has costs (interviews, uncertainty, learning new roles).

**min_tenure_to_quit** is the waiting period before workers can quit. At 1 month, it allows
most early quits to occur — research shows 20-40% of new hires quit within 90 days. This
near-zero threshold reflects at-will employment (49 US states allow quitting anytime).

**Firm Wage Adjustment:**

**wage_posting_adjustment** caps how fast firms can change their job offer wages. At 0.5%
per month (6% annually), this is mostly non-binding — academic research shows firms typically
change posted wages only every 15-18 months due to inherent wage rigidity.

**target_turnover** is the "normal" quit rate the model aims for, about 2% monthly matching
BLS JOLTS data. This anchors the labor market around realistic churn levels.

**turnover_ema_alpha** smooths the measured turnover rate to prevent overreaction to noise.
At 0.15, it's a gentle rolling average that keeps the labor market from swinging wildly.

**raise_existing_wages** determines whether firms boost pay for current employees when they
raise starting wages. Set to false (disabled) — in reality, "wage compression" means new hires
often get paid more than existing workers, and firms rarely give raises to match.

**existing_wage_catch_up** controls how fast existing wages drift toward new posting levels.
At 3% per month, it takes about 2 years for legacy wages to fully converge — realistic for
annual review cycles and inertia in pay structures.
"""
@kwdef struct JobSearchParams
    # Worker search behavior
    # Realism audit: FRBSF/CPS data shows ~4-5% of employed search monthly (was 10%)
    employed_search_prob::Float64 = 0.05     # 5% of employed workers search each month
    # Realism audit: not all unemployed search actively every month (CPS search methods vary)
    unemployed_search_prob::Float64 = 0.92   # 92% of unemployed search
    search_sample_size::Int = 3              # Sample 3 firms when searching
    # Realism audit: Atlanta Fed data shows median quit threshold ~8%
    quit_threshold::Float64 = 0.08           # Quit if offer is 8% better
    # Realism audit: BLS data shows 20-40% quit in first 90 days
    min_tenure_to_quit::Int = 1              # Must work 1 month before quitting
    
    # Firm wage adjustment
    # Realism audit: salary compression is norm per PayScale/WorldatWork (was raising existing wages)
    wage_posting_adjustment::Float64 = 0.005  # Max 0.5% change per period (~6%/year max)
    target_turnover::Float64 = 0.02           # 2% monthly turnover matches BLS JOLTS
    # Realism audit: smoother EMA signal (was 0.3, too reactive)
    turnover_ema_alpha::Float64 = 0.15         # Smoothing factor for turnover rate
    raise_existing_wages::Bool = false         # Don't raise wages for current employees (compression)
    # Realism audit: was ~10x too fast (0.3 → catches up in ~10 months)
    existing_wage_catch_up::Float64 = 0.03   # Existing wages move 3% toward posted per month
end

"""
    HousingParams

Parameters for housing sector dynamics.

# Fields
- `rent_to_income_target::Float64`: Target rent as fraction of income (default: 0.30)
- `vacancy_target::Float64`: Target vacancy rate (default: 0.05)
- `construction_rate::Float64`: New units per month as fraction (default: 0.002)
- `operating_cost_rate::Float64`: Landlord operating costs as fraction of rent (default: 0.30)
- `landlord_share::Float64`: Fraction of households who are landlords (default: 0.30)
"""
@kwdef struct HousingParams
    rent_to_income_target::Float64 = 0.30   # 30% of income to rent
    vacancy_target::Float64 = 0.05          # 5% natural vacancy
    construction_rate::Float64 = 0.002      # 0.2% new units per month
    operating_cost_rate::Float64 = 0.30     # 30% of rent is costs
    landlord_share::Float64 = 0.30          # Top 30% are landlords
    max_rent_increase::Float64 = 0.01       # Max 5% rent increase per month
    max_rent_decrease::Float64 = 0.005       # Max 2% rent decrease per month
end

"""
    FirmCompositionDiagnostics

Step-level diagnostics for Phase 7 firm-population composition churn.

This is intentionally observational-only in Step 1. It records where entries
and exits are occurring (sector and age cohorts) so Phase 7 can target
composition gaps with explicit evidence instead of scalar tuning guesses.
"""
@kwdef mutable struct FirmCompositionDiagnostics
    # Aggregate churn
    active_firms_before::Int = 0
    active_firms_after::Int = 0
    firms_entered_total::Int = 0
    firms_exited_total::Int = 0
    net_firm_change::Int = 0
    entry_attempts_total::Int = 0

    # Sector entry attempts (creation attempts, not gate checks)
    entry_attempts_private::Int = 0
    entry_attempts_contractor::Int = 0
    entry_attempts_nonprofit::Int = 0
    entry_attempts_government::Int = 0
    entry_attempts_religious::Int = 0
    entry_attempts_self_employed::Int = 0

    # Sector successful entries
    entries_private::Int = 0
    entries_contractor::Int = 0
    entries_nonprofit::Int = 0
    entries_government::Int = 0
    entries_religious::Int = 0
    entries_self_employed::Int = 0

    # Sector exits
    exits_private::Int = 0
    exits_contractor::Int = 0
    exits_nonprofit::Int = 0
    exits_government::Int = 0
    exits_religious::Int = 0
    exits_self_employed::Int = 0

    # Active composition by sector (before/after dynamics this month)
    active_before_private::Int = 0
    active_before_contractor::Int = 0
    active_before_nonprofit::Int = 0
    active_before_government::Int = 0
    active_before_religious::Int = 0
    active_before_self_employed::Int = 0
    active_after_private::Int = 0
    active_after_contractor::Int = 0
    active_after_nonprofit::Int = 0
    active_after_government::Int = 0
    active_after_religious::Int = 0
    active_after_self_employed::Int = 0

    # Age-bucket composition and survival (months since firm creation)
    age_bucket_before_0_12::Int = 0
    age_bucket_before_13_60::Int = 0
    age_bucket_before_61_plus::Int = 0
    age_bucket_after_0_12::Int = 0
    age_bucket_after_13_60::Int = 0
    age_bucket_after_61_plus::Int = 0
    age_bucket_exits_0_12::Int = 0
    age_bucket_exits_13_60::Int = 0
    age_bucket_exits_61_plus::Int = 0
    age_bucket_survival_0_12::Float64 = 1.0
    age_bucket_survival_13_60::Float64 = 1.0
    age_bucket_survival_61_plus::Float64 = 1.0
    age_bucket_share_after_0_12::Float64 = 0.0
    age_bucket_share_after_13_60::Float64 = 0.0
    age_bucket_share_after_61_plus::Float64 = 0.0

    # Phase 7 Step 4: explicit monthly composition reconciliation diagnostics.
    # Residuals are exact-count checks and should remain zero each step.
    reconcile_total_stock_flow_residual::Int = 0
    reconcile_entry_attempts_total_residual::Int = 0
    reconcile_entries_total_residual::Int = 0
    reconcile_exits_total_residual::Int = 0
    reconcile_sector_before_total_residual::Int = 0
    reconcile_sector_after_total_residual::Int = 0
    reconcile_sector_exits_total_residual::Int = 0
    reconcile_sector_flow_private_residual::Int = 0
    reconcile_sector_flow_contractor_residual::Int = 0
    reconcile_sector_flow_nonprofit_residual::Int = 0
    reconcile_sector_flow_government_residual::Int = 0
    reconcile_sector_flow_religious_residual::Int = 0
    reconcile_sector_flow_self_employed_residual::Int = 0
    reconcile_age_before_total_residual::Int = 0
    reconcile_age_after_total_residual::Int = 0
    reconcile_age_exits_total_residual::Int = 0
    reconcile_pass::Bool = true
end

#==============================================================================#
# Economy Container
#==============================================================================#

"""
    Economy

Container struct holding all economic entities.

# Fields
- `households::Vector{Household}`: All households in the economy
- `firms::Vector{Firm}`: All firms in the economy
- `bank::CentralBank`: The central bank (lender of last resort)
- `commercial_bank::CommercialBank`: Commercial bank (credit intermediation)
- `banking_sector::BankingSector`: Individual banks with balance sheets (Phase 10)
- `unemployment_fund::UnemploymentFund`: Automatic stabilizer fund
- `government::Government`: Fiscal policy and counter-cyclical spending
- `housing::HousingSector`: Housing/real estate sector (non-tradable, rising prices)
- `step::Int`: Current simulation step (month)

# Notes
The Economy container is the main data structure passed to simulation functions.
It holds mutable references to all entities and tracks the simulation step.

The commercial bank intermediates between household savers and firm borrowers,
implementing fractional reserve banking and enabling the credit multiplier.

The banking_sector (Phase 10) tracks 13 individual banks with real US market shares.
Banks hold mortgage and firm loans, and can become insolvent from bad debt.
Insolvent banks stop lending, creating credit crunch dynamics.

The housing sector provides a crucial inflation anchor - unlike manufactured goods
where productivity gains reduce prices, housing prices rise with wages, preventing
the deflation death spiral that would otherwise occur.
"""
@kwdef mutable struct Economy
    households::Vector{Household} = Household[]
    firms::Vector{Firm} = Firm[]
    bank::CentralBank = CentralBank()
    commercial_bank::CommercialBank = CommercialBank()
    banking_sector::BankingSector = BankingSector()
    unemployment_fund::UnemploymentFund = UnemploymentFund()
    government::Government = Government()
    housing::HousingSector = HousingSector()
    housing_market::HousingMarket = HousingMarket()
    stock_market::StockMarket = StockMarket()
    federal_reserve::FederalReserve = FederalReserve()  # Phase 11: Fed & Crisis Mechanics
    stimulus_state::StimulusState = StimulusState()     # Phase 12: Fiscal Stimulus
    govt_spending_flow::GovtSpendingFlow = GovtSpendingFlow()
    firm_composition_diagnostics::FirmCompositionDiagnostics = FirmCompositionDiagnostics()
    baseline_avg_price::Float64 = 1.0   # Set during initialization; reference for demand price elasticity
    step::Int = 0
    
    # AI Disruption Parameters (Phase 15: AI Disruption Scenario)
    # Use Any for late binding - initialize_economy will set this to AIDisruptionParams
    ai_disruption::Any = nothing
    
    # AI Disruption Diagnostics (tracked per-step)
    ai_layoffs_this_step::Int = 0           # Workers laid off due to AI this step
    cumulative_ai_layoffs::Int = 0          # Total AI layoffs since disruption started
    pride_holdout_count::Int = 0             # Workers currently in pride holdout
    white_collar_unemployed::Int = 0         # White-collar unemployed
    blue_collar_unemployed::Int = 0          # Blue-collar unemployed
    
    # Business Sentiment (Phase 15 Fix B: expectations/animal spirits)
    # 1.0 = normal confidence, 0.0 = panic. Affects hiring and investment decisions.
    business_sentiment::Float64 = 1.0
    prev_unemployment_rate::Float64 = 0.0    # For computing delta signals
    prev_total_spending::Float64 = 0.0       # For computing delta signals
    prev_bankruptcies::Int = 0               # For computing delta signals
    sentiment_ai_shock_applied::Bool = false  # Whether initial AI shock has been applied

    # Phase 5: Price-output transmission diagnostics (goods-market closure).
    # These are step-level trace values used to verify payment/revenue closure
    # and effective demand pressure propagation through the market-clearing phase.
    goods_intended_demand_money::Float64 = 0.0
    goods_realized_household_payments::Float64 = 0.0
    goods_unfunded_consumption_gap::Float64 = 0.0
    goods_private_revenue_before_closure::Float64 = 0.0
    goods_private_revenue_after_closure::Float64 = 0.0
    goods_payment_revenue_gap_before::Float64 = 0.0
    goods_payment_revenue_gap_after::Float64 = 0.0
    goods_intended_demand_pressure::Float64 = 0.0
    goods_realized_demand_pressure::Float64 = 0.0
    goods_realized_household_units::Float64 = 0.0
    goods_private_supply_units::Float64 = 0.0
    goods_postclearing_investment_units::Float64 = 0.0
    goods_postclearing_investment_money::Float64 = 0.0
    goods_postclearing_contract_units::Float64 = 0.0
    goods_postclearing_contract_money::Float64 = 0.0
    goods_postclearing_housing_maintenance_units::Float64 = 0.0
    goods_postclearing_housing_maintenance_money::Float64 = 0.0
    goods_postclearing_overhead_units::Float64 = 0.0
    goods_postclearing_overhead_money::Float64 = 0.0
    goods_postclearing_demand_units::Float64 = 0.0
    goods_postclearing_demand_money::Float64 = 0.0
    goods_effective_demand_units::Float64 = 0.0
    goods_effective_demand_pressure::Float64 = 0.0
end
