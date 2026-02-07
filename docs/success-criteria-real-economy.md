# Success Criteria: "Real US Economy" Scenario

*The bubble economy — America's actual economic pattern since ~1985*

## What We're Modeling

The US economy since the mid-1980s follows a distinctive pattern:
1. **Gradual bubble** — easy money, rising asset prices, growing confidence - which eventually turn into feverish bubbles.
2. **Feverish bubble** — speculation, leverage, "this time is different" - which eventually crash.
3. **Crash** — sudden collapse, panic, cascading failures - which then spurs a bailout.
4. **Bailout** — Fed rate cuts, QE, bank recapitalization, fiscal stimulus
5. **Recovery** — stabilization, new expansion begins
6. **Repeat** — low rates from the bailout fuel the next bubble

This is the Greenspan/Bernanke/Yellen/Powell playbook: the "Fed Put." Markets know bailouts will come, which encourages risk-taking, which fuels bigger bubbles. Each cycle concentrates wealth upward (bailouts protect asset holders, crashes destroy debtors).

This IS a form of stability — not Weimar-style chaos. The crashes are severe but solvable through intervention. The economy keeps growing between crashes. It's just that the growth is periodically punctuated by crises that transfer wealth upward.

**Why this matters for Mission for America:** We want to simulate AI disruption hitting THIS economy — the one we actually have, not an idealized stable one. The AI layoff wave will hit during or between these bubble cycles, and the policy response will interact with the existing bubble dynamics.

---

## Historical Reference Points (1985-2025)

| Crisis | Year | Stock Decline | Housing | Peak Unemp | GDP Decline | Recovery |
|--------|------|---------------|---------|------------|-------------|----------|
| Black Monday | 1987 | -34% | — | 5.3% | None | 2 years |
| S&L Crisis | 1990-91 | -20% | -5% regional | 7.8% | -1.4% | 3 years |
| Dot-Com | 2000-02 | -49% | — | 6.3% | -0.3% | 5 years |
| GFC | 2007-09 | -57% | -27% national | 10.0% | -4.3% | 6+ years |
| COVID | 2020 | -34% | ~0% | 14.7% | -3.4% | <1 year |

**Average cycle length:** ~8-12 years peak-to-peak (1987→2000→2008→2020)

---

## EXHAUSTIVE SUCCESS CRITERIA

> **Design principle:** Any variable without a success criterion WILL drift to extremes.
> Every field in `StepMetrics`, every state variable in every entity type, must have
> a target, acceptable range, crisis range, and hard limit. No exceptions.

---

### A. Output & Activity

| Metric (`StepMetrics` field) | Target | Acceptable Range | Crisis Range | Hard Limit | Notes |
|-----|--------|------------------|--------------|------------|-------|
| `gdp` (annual growth) | 2-3% | 1-5% | -6% to +8% | Never < -10% annual | US real GDP CAGR ~2.3% (1985-2025). Booms can reach 4-5% |
| `total_consumption` (annual growth) | 2-3% | 1-4% | -5% to +6% | Never < -8% annual | ~68% of GDP. Tracks GDP with slight lag |
| `total_production` (annual growth) | 2-3% | 1-5% | -8% to +8% | Never < -12% annual | Production more volatile than consumption (inventory effects) |
| `consumption_rate` (C/Income) | 0.90-0.94 | 0.85-0.97 | 0.80-1.05 | Never > 1.15 or < 0.60 | US personal consumption/DPI ≈ 92-94%. Above 1.0 = wealth drawdown |

---

### B. Labor Market

| Metric | Target | Acceptable Range | Crisis Range | Hard Limit | Notes |
|--------|--------|------------------|--------------|------------|-------|
| `unemployment_rate` | 4-5% | 3-8% | 6-15% | Never > 25% | Model uses broad rate (incl. discouraged ≈ U-4/U-5). Real U-4 avg ~6-7%. Upper end wider to accommodate crash-heavy seeds |
| `avg_wage` (annual growth) | 2-3% | 1-5% | -2% to +6% | Never < 0 (nominal) | Nominal wage growth ~3% avg. Downward nominal rigidity is real |

---

### C. Prices & Inflation

| Metric | Target | Acceptable Range | Crisis Range | Hard Limit | Notes |
|--------|--------|------------------|--------------|------------|-------|
| `avg_price` (level) | Growing at 2-3%/yr | Growth 1-5%/yr | -2% to +8%/yr | Never > 15%/yr growth | CPI basket average. Gradual uptrend |
| `inflation` (annualized) | 2-3% | 1-5% | -2% to +8% | Never > 10%, never < -3% | Fed targets 2%. Brief deflation OK in crashes. No hyperinflation |

---

### D. Firm Health (Aggregate)

| Metric | Target | Acceptable Range | Crisis Range | Hard Limit | Notes |
|--------|--------|------------------|--------------|------------|-------|
| `avg_profit_margin` | 8-10% | 5-15% | 0-20% | Never < -10% sustained or > 30% | US corporate profit margins ~8-10% (BEA NIPA). Can spike briefly |
| `total_inventory` (absolute) | Stable relative to sales | — | — | Never > 10x monthly sales | Absolute level scales with economy size |
| `inventory_months` | 1.2-1.5 | 0.8-2.5 | 0.5-4.0 | Never > 6.0 or < 0.1 | US inventory-to-sales ratio 1.25-1.50 (Census). Spikes in recession |
| `active_firm_count` | Stable ±10% of initial | ±20% of initial | ±30% of initial | Never < 40% of initial | ~80 initial firms. Should oscillate around init level with entry/exit |
| `avg_productivity` | Growing 0.5-0.6%/yr | 0-1.5%/yr | -1% to +2%/yr | Never < 0.5 or > 10.0 | US labor productivity growth ~1.5%/yr. Model base_growth_rate 0.6%/yr |
| `avg_capacity_utilization` | 75-80% | 65-85% | 55-90% | Never < 40% or > 99% | Fed capacity utilization avg ~78%. Drops to 66% in GFC |
| `avg_markup` | 15-20% | 10-30% | 8-35% | Never < 5% or > 40% | US average markup ~30-40% (De Loecker/Eeckhout). Model calibrated lower for tractability |
| `total_firm_cash` (as ratio to monthly revenue) | 1-3 months | 0.5-6 months | 0.2-10 months | Never < 0 aggregate | US nonfinancial corps hold ~$3-4T cash (1-2 months revenue) |
| `total_dividends` (as % of profits) | ~20% | 10-40% | 0-50% | Never > 80% of profits | S&P 500 payout ratio ~35-40%. Model uses 20% dividend_rate |

---

### E. Firm Debt & Insolvency

| Metric | Target | Acceptable Range | Crisis Range | Hard Limit | Notes |
|--------|--------|------------------|--------------|------------|-------|
| `total_firm_debt` (as ratio to annual GDP) | 40-60% | 25-80% | 20-100% | Never > 150% GDP | US nonfinancial corporate debt ~50% GDP |
| `avg_debt_to_revenue` | 1.5-2.5x | 0.5-3.5x | 0.3-5.0x | Never > 8.0x | Investment-grade firms ~2-3x. Model max 3.0x from FirmDebtParams |
| `firms_in_distress` (as % of active private firms) | 2-5% | 0-10% | 5-25% | Never > 50% | Normal churn. Distress ≠ insolvency |
| `insolvencies_this_month` (annualized as % of firms) | 5-8%/yr | 3-12%/yr | 8-25%/yr | Never > 40%/yr | US business failure rate ~8-10%/yr (BLS BEDS). Spikes 2-3x in recession |
| `total_insolvencies` (cumulative) | Growing proportional to time | — | — | Never > 80% of all firms created | Cumulative tracking — should grow but not explode |
| `debt_defaults_this_month` (as % of total firm debt) | < 0.5%/mo | 0-1%/mo | 0-3%/mo | Never > 5%/mo | US corporate default rate ~1-2%/yr (Moody's). Spikes to 10%+ in GFC |

---

### F. Financial Sector (Legacy Bank)

| Metric | Target | Acceptable Range | Crisis Range | Hard Limit | Notes |
|--------|--------|------------------|--------------|------------|-------|
| `bank_loans` (as ratio to GDP) | 50-70% | 30-100% | 20-120% | Never > 200% GDP | US bank credit ~60% GDP. Commercial bank tracking |
| `bad_debt` (cumulative, as % of total loans) | < 2%/yr flow | 0-4%/yr | 0-10%/yr | Never > 20% of total loans | US bank charge-off rate ~0.5-1%/yr normal, 3%+ in GFC |

---

### G. Government Sector

| Metric | Target | Acceptable Range | Crisis Range | Hard Limit | Notes |
|--------|--------|------------------|--------------|------------|-------|
| `government_spending` (as % of GDP) | 20-22% | 18-30% | 15-40% | Never > 50% GDP or < 10% | US federal+state spending ~35-38% GDP total, model tracks federal-ish |
| `government_revenue` (as % of GDP) | 17-19% | 15-22% | 12-25% | Never > 40% GDP or < 5% | US federal revenue ~17-18% GDP. Drops in recession (auto stabilizer) |
| `government_debt` (as % of annual GDP) | Growing from ~40% → 120%+ | Crash-adjusted (see below) | 20-200% | Never > 300% GDP | US debt/GDP: 40% (1985) → 120% (2025). Ratchets up each crisis |

> **Crash-adjusted Debt/GDP limit:** Base 100% + 25% per stock crash + 15% per housing crash. A sim with 3 stock crashes and 1 housing crash allows up to 190%. Rationale: each crash triggers bailouts, stimulus, lost tax revenue — debt is a *consequence* of crashes, not independent of them. Penalizing high debt when crashes caused it would be testing the wrong thing.
| **Deficit** (spending − revenue, as % of GDP) | 2-4% | 0-6% | 0-15% | Never > 25% GDP | US deficit typically 3-5% GDP, ballooned to 15% in COVID |

#### Government Spending Flows

| Metric | Target (as % of total govt spending) | Acceptable Range | Notes |
|--------|--------------------------------------|------------------|-------|
| `govt_flow_direct_payroll` | ~50% | 40-60% | Government employee wages. Configured at 50% |
| `govt_flow_grants` | ~20% | 15-30% | Nonprofit funding. Configured at 20% |
| `govt_flow_contracts` | ~20% | 15-30% | Contractor payments. Configured at 20% |
| `govt_flow_transfers` | ~10% | 5-15% | Direct household transfers. Configured at 10% |

---

### H. Housing Sector (Rental Market)

| Metric | Target | Acceptable Range | Crisis Range | Hard Limit | Notes |
|--------|--------|------------------|--------------|------------|-------|
| `housing_rent` (growth rate) | 2-3%/yr | 1-5%/yr | -2% to +8%/yr | Never > 15%/yr growth | Rent CPI ~3-4%/yr avg. Provides inflation anchor |
| `housing_vacancy` | 5-7% | 3-10% | 2-15% | Never > 25% or < 1% | US rental vacancy rate ~6-7% (Census) |
| `housing_rent_growth` (annualized) | 3-4% | 1-6% | -3% to +8% | Never > 15% or < -5% | Rent growth tracks wage growth roughly |
| `landlord_profit` (as % of rent revenue) | ~70% (after 30% opex) | 50-85% | 30-90% | Never < 0 sustained | Operating_cost_rate = 30%, so net ~70% |

---

### I. Sector Breakdown (Employment)

| Metric | Target (as % of total employment) | Acceptable Range | Hard Limit | Notes |
|--------|-----------------------------------|------------------|------------|-------|
| `private_employment` | ~69.5% | 65-75% | Never < 50% or > 85% | Configured: 69.5% share. Dominant sector |
| `government_employment` | ~14.0% | 12-18% | Never < 8% or > 25% | Configured: 14.0%. Federal+state+local |
| `nonprofit_employment` | ~8.0% | 6-12% | Never < 3% or > 15% | Configured: 8.0%. Health, education, social services |
| `contractor_employment` | ~5.8% | 4-8% | Never < 2% or > 12% | Configured: 5.8%. Government contractors |
| `religious_employment` | ~1.4% | 1-2% | Never < 0.5% or > 3% | Configured: 1.4%. Churches, religious orgs |
| `self_employed_employment` | ~1.4% | 1-3% | Never < 0.5% or > 5% | Configured: 1.4%. Independent workers |

#### Sector Firm Counts

| Metric | Target (as % of total firms) | Acceptable Range | Notes |
|--------|------------------------------|------------------|-------|
| `private_firm_count` | Proportional to employment share | ±30% of expected | Private firms are smaller on avg |
| `nonprofit_firm_count` | Proportional to employment share | ±30% of expected | Nonprofits tend to be mid-size |
| `government_firm_count` | Proportional to employment share | ±20% of expected | Government "firms" are larger |
| `religious_firm_count` | Proportional to employment share | ±30% of expected | Small organizations |
| `contractor_firm_count` | Proportional to employment share | ±30% of expected | Mix of sizes |
| `self_employed_count` | Proportional to employment share | ±30% of expected | 1-person "firms" |

---

### J. Stock Market

| Metric | Target | Acceptable Range | Crisis Range | Hard Limit | Notes |
|--------|--------|------------------|--------------|------------|-------|
| `stock_index` (CAGR) | 8-10%/yr nominal | 5-12%/yr long-run | -55% peak to trough | Never < 20 (index), must recover to prior peak | S&P 500 CAGR ~10% nominal (1926-2025). Index starts at 100 |
| `stock_pe_ratio` | 15-18 | 12-25 | 10-40 | Never < 8 or > 50 | Shiller CAPE avg ~16-17. Bubble peaks: 25-45 |
| `stock_annual_return` | 8-10% | -5% to +25% | -55% to +40% | Never < -60% or > +60% annual | Extreme years: +37% (1995), -38% (2008) |
| `stock_monthly_return` | ~0.7%/mo | -5% to +5% | -20% to +15% | Never < -30% or > +25% monthly | Black Monday was -22% in one day |
| `stock_is_bubble` | Usually false | — | — | Never in bubble > 10 continuous years | Bubble = P/E > 25 or annual return > 15% for 6+ months |
| `stock_is_crashing` | Usually false | — | — | Never crashing > 3 years straight | Crashes are 2-6 months of acute decline |
| `stock_wealth_effect` (as % of GDP) | 0-1% | -2% to +2% | -5% to +5% | Never > ±10% of GDP | Wealth effect MPC = 3%. Asymmetric (losses hurt 1.5x more) |
| `total_investment_wealth` (as ratio to GDP) | 1.5-2.5x annual GDP | 1-4x | 0.5-5x | Never > 8x GDP or < 0.2x | US equity market cap ~170% GDP (Buffett indicator). Model includes all HH investment |

---

### K. Housing Market (Ownership & Prices)

| Metric | Target | Acceptable Range | Crisis Range | Hard Limit | Notes |
|--------|--------|------------------|--------------|------------|-------|
| `home_price_index` (CAGR) | 3-4.5%/yr | 2-8%/yr | -8%/yr to +12%/yr | Never < 30 (index) | Case-Shiller ~3.5%/yr nominal long-run. Model base_appreciation 4.5% |
| `home_price_to_income` | 3.0-3.8 | 2.5-5.0 | 2.0-7.5 | Never < 1.5 or > 10.0 | US median home/income ratio ~3.5 historically. Peaked ~5.5 in 2006 |
| `home_annual_return` | 3-5% | 0-10% | -10% to +15% | Never < -30% or > +25% annual | Housing less volatile than stocks. GFC was -27% peak-to-trough over 6 yrs |
| `home_monthly_return` | ~0.3%/mo | -1% to +1.5% | -2% to +2% | Never < -5% or > +5% monthly | Housing moves slowly (sticky prices, transaction costs) |
| `home_is_bubble` | Usually false | — | — | Never in bubble > 8 years | Bubble = growth > 12%/yr or P/I > 5.5 for 12+ months |
| `home_is_crashing` | Usually false | — | — | Never crashing > 7 years | Housing crashes are slow: 3-6 years Case-Shiller style |
| `home_wealth_effect` (as % of GDP) | 0-1% | -2% to +2% | -5% to +5% | Never > ±8% of GDP | Housing wealth effect MPC = 7% (stronger than stocks — "real" wealth) |
| `homeownership_rate` | 63-68% | 60-72% | 58-75% | Never < 50% or > 80% | US homeownership 63-68% (Census). Peaked 69% in 2004 |
| `avg_ltv` | 55-65% | 45-75% | 40-90% | Never > 100% aggregate | Average LTV across all homeowners. New buyers ~80%, seasoned ~40% |
| `total_home_equity` (as ratio to GDP) | 1.5-2.5x annual GDP | 1-4x | 0.5-5x | Never < 0 aggregate | US household real estate equity ~$30T on ~$25T GDP |
| `total_mortgage_debt` (as ratio to GDP) | 50-70% | 30-90% | 25-100% | Never > 120% GDP | US mortgage debt ~$12T on ~$25T GDP (~50%). Peaked ~75% in 2008 |
| `foreclosures_this_month` (annualized as % of mortgages) | < 1%/yr | 0-2%/yr | 0-8%/yr | Never > 15%/yr | US foreclosure rate ~0.5%/yr normal, ~5% at GFC peak |
| `total_foreclosures` (cumulative) | Growing slowly | — | — | Never > 30% of homeowners cumulative | Cumulative tracking |

---

### L. Banking Sector (Phase 10: Individual Banks)

| Metric | Target | Acceptable Range | Crisis Range | Hard Limit | Notes |
|--------|--------|------------------|--------------|------------|-------|
| `banking_total_assets` (as ratio to GDP) | 80-100% | 60-150% | 50-200% | Never > 300% GDP or < 20% | US bank assets ~$23T on ~$25T GDP (~90%) |
| `banking_total_equity` (as % of assets) | 10-12% | 8-15% | 4-18% | Never < 2% system-wide | US bank equity/assets ~10-12%. Basel III minimum ~4% |
| `banking_avg_capital_ratio` | 10-12% | 8-14% | 4-18% | Never < 3% system-wide | Same as equity/assets. Target 10% in params |
| `banking_credit_multiplier` | 1.0 | 0.85-1.0 | 0.50-1.0 | Never < 0.3 for > 12 months | 1.0 = normal lending. <1.0 = credit crunch |
| `banking_insolvent_count` | 0 | 0-1 | 0-4 | Never > 10 (of 14 total) | 14 banks total. Tier 1 TBTF should never fail |
| `banking_stressed_count` | 0-1 | 0-3 | 0-6 | Never > 10 | Stressed = capital ratio < 6% |
| `banking_bad_debt_month` (as % of total assets) | < 0.1%/mo | 0-0.3%/mo | 0-1%/mo | Never > 3% of assets/mo | US charge-off rate ~0.5%/yr → ~0.04%/mo |
| `banking_cumulative_bad_debt` (as % of peak assets) | < 5% | 0-10% | 0-20% | Never > 30% of peak assets | GFC total losses ~$500B on ~$12T assets (~4%) |

#### Per-Bank Balance Sheet Targets

| Bank Field | Target | Acceptable Range | Crisis Range | Notes |
|------------|--------|------------------|--------------|-------|
| `capital_ratio` (per bank) | 10-12% | 6-15% | 4-20% | Below 4% = insolvent, below 6% = stressed |
| `mortgage_loans` (per bank) | Proportional to market share | ±20% | ±40% | Synced each step via `sync_loans_to_banks!` |
| `firm_loans` (per bank) | Proportional to market share | ±20% | ±40% | Same sync mechanism |
| `loan_loss_reserves` (as % of assets) | ~1% | 0.5-2% | 0-5% | Replenished from interest income |
| Net Interest Margin (implicit) | 2.5%/yr | 2-3.5%/yr | 1-4%/yr | Param `net_interest_margin = 0.025` |

---

### M. Federal Reserve

| Metric | Target | Acceptable Range | Crisis Range | Hard Limit | Notes |
|--------|--------|------------------|--------------|------------|-------|
| `fed_funds_rate` | 3-5% (expansion) | 0-6% | 0-0.25% (ZLB) | Never < 0% or > 20% | US FFR avg ~3% (1985-2025). Range 0-6%. Volcker hit 20% |
| `fed_target_rate` (Taylor rule) | Same as fed_funds_rate | 0-8% | 0-0.25% | Never < -2% (implied) | Taylor rule can suggest negative rates; floor at 0% |
| `fed_balance_sheet` | $4-5T (normal) | $3.5-9T | $3.5-9T | Never > $15T or < $2T | Pre-COVID ~$4T. Peaked ~$9T in 2022 |
| `fed_is_crisis_mode` | Usually false | — | True during crises | Never true for > 8 years straight | GFC crisis mode lasted ~5 years |
| `fed_is_qe_active` | Usually false | — | True when rate ≈ 0% + high unemp | Never active for > 6 years straight | QE1+QE2+QE3 lasted ~5 years (2009-2014) |
| `fed_qe_purchases` (monthly) | $0 (normal) | $0 | $50-150B/mo | Never > $200B/mo | QE3 was $85B/mo. COVID peak ~$120B/mo |
| `fed_cumulative_qe` | $0 → grows in crises | $0-6T | $0-6T | Never > $10T cumulative | Fed bought ~$5T total across QE rounds |
| `fed_bank_bailout_cost` (per crisis, as % of GDP) | 3-5% | 0-10% | 0-10% | Never > 15% GDP per crisis | TARP authorization was $700B on $15T GDP (~5%) |
| `fed_homeowner_bailout_cost` | $0 (default: disabled) | $0 | $0 (unless counterfactual) | — | Enabled only in homeowner bailout scenario |
| `fed_banks_bailed_out` (per crisis) | 0-2 | 0-4 | 0-8 | Never > 12 (of 14) | TBTF: JPM, BofA, Wells, Citi must survive |
| `fed_homeowners_helped` | 0 (default) | 0 | 0 (unless counterfactual) | — | HAMP helped ~1.7M households |
| `fed_reo_units` | 0 | 0 | 0-5% of housing stock | Never > 10% of housing stock | REO inventory peaked at ~500K in 2010 |
| `mortgage_rate` | 4.5-6.5% | 2-8% | 1.5-9% | Never < 1% or > 12% | 30yr fixed avg ~5.5% (1985-2025). Range 2.65-8.5% |
| `corporate_rate` | 5-7% | 3-9% | 2-10% | Never < 1.5% or > 15% | Corporate = FFR + 2% spread + risk premium |

---

### N. Fiscal Stimulus (Phase 12)

| Metric | Target | Acceptable Range | Crisis Range | Hard Limit | Notes |
|--------|--------|------------------|--------------|------------|-------|
| `stimulus_is_active` | Usually false | — | True during crises | Never active > 36 months | Discretionary stimulus is temporary |
| `stimulus_months_active` | 0 | 0 | 0-24 | Never > 36 | ARRA duration ~24 months |
| `ui_payments_this_month` (as % of GDP) | 0.1-0.3% | 0-0.5% | 0-2% | Never > 4% GDP | US UI spending ~0.3% GDP normal, 2%+ in COVID |
| `enhanced_ui_payments` (as % of GDP) | 0 (normally) | 0 | 0-2% | Never > 3% GDP | CARES Act $600/week bonus was ~$300B annualized |
| `stimulus_tax_cuts` (as % of GDP) | 0 (normally) | 0 | 0-2% | Never > 3% GDP | ARRA tax provisions ~$288B ($787B × 37%) |
| `stimulus_spending` (as % of GDP) | 0 (normally) | 0 | 0-3% | Never > 5% GDP | Infrastructure component |
| `stimulus_transfers` (as % of GDP) | 0 (normally) | 0 | 0-2% | Never > 3% GDP | Safety net expansion |
| `stimulus_checks_paid` (per event) | 0 (normally) | 0 | One-time burst | Never > 3 rounds per crisis | US did 3 rounds in COVID ($1200, $600, $1400) |
| `ppp_disbursed` (as % of GDP) | 0 (normally) | 0 | 0-3% | Never > 5% GDP | PPP was ~$800B ($25T GDP = 3.2%) |
| `ppp_forgiven` (as % of PPP disbursed) | — | — | 80-100% | — | PPP forgiveness rate was ~95% |
| `total_ui_paid` (cumulative, per crisis) | — | — | 1-4% of annual GDP | Never > 10% GDP per crisis | UI is largest automatic stabilizer |
| `total_stimulus_cost` (cumulative, per crisis) | — | — | 4-10% of annual GDP | Never > 25% GDP per crisis | CARES Act was ~$2.2T (~9% GDP) |
| `n_receiving_ui` (as % of unemployed) | 25-40% | 15-50% | 30-60% | Never > 80% of unemployed | US UI take-up rate ~28-33% normally |
| `n_receiving_enhanced_ui` | 0 (normally) | 0 | Same as n_receiving_ui when active | — | Enhanced UI reaches same population as base UI |
| `n_ppp_firms` (as % of eligible firms) | 0 (normally) | 0 | 30-70% of eligible | Never > 90% | PPP reached ~5.2M of ~6M eligible businesses |

---

### O. Investment Tracking (Phase 9: Individual Portfolios)

| Metric | Target | Acceptable Range | Crisis Range | Hard Limit | Notes |
|--------|--------|------------------|--------------|------------|-------|
| `total_shares_held` | Growing over time | — | Flat or declining | Never < 0 | Monotonically increasing (model doesn't have sell mechanism) |
| `total_cost_basis` | Growing over time | — | Flat (no new buying) | Never < 0 | Cumulative purchase cost |
| `total_unrealized_gain` (as % of cost basis) | +50% to +200% over 10yr | -30% to +300% | -50% to +500% | Never < -80% of cost basis | Long-term investors should be up significantly |
| `n_shareholders` (as % of households) | 35-55% | 20-65% | 20-65% | Never > 90% or < 10% | US stock ownership ~58% (Gallup). Model participation rates: Q1=10%, Q5=90% |
| `avg_gain_q5` (top 20%) | Positive, growing | -20% to very large | -40% to very large | — | Rich invested early, large gains. Even after crash, long-term holders up |
| `avg_gain_q1` (bottom 20%) | Small positive or zero | -50% to small positive | -80% to small positive | — | Poor invested late (if at all), small positions, vulnerable to crashes |
| `pct_underwater` (% of shareholders with losses) | 10-25% | 5-40% | 30-70% | Never > 90% for > 24 months | Late buyers are underwater after crash. Recovers as market rebounds |

---

### P. Household Sector (Aggregate)

| Metric | Target | Acceptable Range | Crisis Range | Hard Limit | Notes |
|--------|--------|------------------|--------------|------------|-------|
| `total_household_wealth` (as ratio to annual GDP) | 4-5x | 3-7x | 2-8x | Never < 1x or > 12x | US household net worth ~$150T on ~$25T GDP (~6x). Model likely lower |

#### Per-Household Distributions (not in StepMetrics but tracked via Household fields)

| Variable | Target Distribution | Acceptable | Notes |
|----------|-------------------|------------|-------|
| `wealth` (by quintile) | Q1: ~2%, Q5: ~70%+ of total | Q1: 0-5%, Q5: 60-85% | US: bottom 50% owns ~2%, top 10% owns ~70% |
| `income` (by quintile) | Q1: ~3-5%, Q5: ~50%+ of total | Q1: 2-8%, Q5: 40-60% | US income shares (Census) |
| `mpc` | Q1: ~0.90, Q5: ~0.60 | Q1: 0.80-0.95, Q5: 0.50-0.75 | Poor spend more of each dollar. Key for inequality dynamics |
| `investment_wealth` (by quintile) | Q5 holds ~85-90% of total | Q5: 75-95% | Fed SCF: top 10% owns 93% of stocks |
| `home_value` (homeowners only) | Median ≈ 3.5x median annual income | 2.5-5.5x | Tracks home_price_to_income |
| `mortgage_balance` (avg LTV) | 55-65% overall | 40-80% | New buyers ~80%, seasoned ~30-40% |
| `months_unemployed` (median, among unemployed) | 2-4 months | 1-8 months | US median unemployment duration ~8-10 weeks (~2 months) |
| `shares_held` (by quintile) | Q5 >> Q1 | — | Top quintile has 90% participation, bottom has 10% |
| Personal savings rate (1 − consumption_rate) | 6-8% | 3-12% | US personal savings rate avg ~7% (BEA). Ranged 3-33% |

---

### Q. Firm Sector (Per-Firm, not in StepMetrics)

| Variable | Target | Acceptable Range | Notes |
|----------|--------|------------------|-------|
| `cash` (months of costs) | 1-3 months | 0.5-8 months | Cash buffer varies by firm size |
| `employees` (avg per firm) | 10-15 (1000 HH / 80 firms) | 5-30 | Scales with n_households / n_firms |
| `wage_offer` (growth) | 2-3%/yr | 1-5%/yr | Tracks inflation + productivity |
| `posted_wage` vs `wage_offer` | Close (within 5%) | Within 10% | Posted wage adjusts toward market-clearing |
| `price` (growth) | 2-3%/yr | 1-5%/yr | Tracks inflation target |
| `markup` | 15-20% | 10-30% | Mean-reverts to target_markup (17.2%) |
| `capital_stock` (growth) | 1-3%/yr | 0-5%/yr | Investment replaces depreciation + growth |
| `capacity_utilization` | 75-80% | 60-90% | Same as avg_capacity_utilization |
| `inventory` (months of sales) | 1.2-1.5 | 0.5-4.0 | Target from InventoryParams |
| `sales` | Positive, tracking production | — | Sales ≤ production + inventory |
| `revenue` | Positive, growing with GDP | — | Revenue = sales × price |
| `profit` | Positive for most firms | — | Revenue − costs |
| `loan_balance` (working capital) | 0-6 months revenue | — | Short-term borrowing |
| `investment_loan` | 0-3x annual revenue | — | Long-term capital investment |
| `total_debt` (loan + investment) | < 3x annual revenue | < 5x | Model max_debt_to_revenue = 3.0 |
| `months_debt_distress` | 0 for most firms | 0-2 | 3 months triggers insolvency |
| `is_insolvent` | false for most firms | — | <10% of firms at any time normally |
| `sector` shares | Matching SectorParams | ±20% | Private dominant, others stable |

---

### R. Bubble Formation Dynamics

These describe how bubbles should form over the cycle:

| Metric | Target | Acceptable Range | Notes |
|--------|--------|------------------|-------|
| Cycle length (peak to peak) | 10-12 years | 7-15 years | 3-5 crashes in 40 years |
| Bubble formation phase | 5-8 years | 3-10 years | Gradual → feverish |
| Stock P/E at bubble peak | 28-35 | 22-45 | Historical: 25 (2008), 45 (2000) |
| Housing appreciation during bubble | 10-15%/year | 8-20%/year | vs 3-5% normal |
| Price-to-income ratio at peak | 5.5-6.5 | 4.5-7.5 | National average |
| Credit expansion during bubble | +30-50% total bank lending | +20-80% | Bank lending grows |
| Household leverage (LTV) at peak | 85-95% for new buyers | 75-100% | Subprime-style creep |
| Firm debt-to-revenue at peak | 2.5-3.5x | 2-5x | Leverage builds |
| Stock momentum_state | 0.3-0.5 at peak | 0.2-0.6 | Positive = FOMO buying |
| Housing momentum_state | 0.05-0.10 at peak | 0.03-0.15 | Housing momentum is slower |
| Banking credit_cycle_state | 0.5-0.8 at peak | 0.3-1.0 | Banks loosen standards in boom |
| Banking current_max_ltv | 85-95% at peak | 80-100% | From base 80%, creeps up |

---

### S. Crash Dynamics

What the crash itself looks like:

| Metric | Target | Acceptable Range | Notes |
|--------|--------|------------------|-------|
| Stock market peak-to-trough | -35% to -50% | -20% to -60% | Median historical: ~-40% |
| Housing peak-to-trough | -15% to -25% | -10% to -35% | Slower than stocks |
| Stock crash duration | 2-6 months (acute) | 1-12 months | Fast collapse |
| Housing crash duration | 3-5 years (slow bleed) | 2-6 years | Case-Shiller style |
| Peak unemployment | 8-10% | 6-15% | Rises 4-6pp from pre-crash |
| GDP decline (peak to trough) | -2% to -4% | -1% to -6% | Brief but sharp |
| Firm insolvency spike | 2-3x normal | 1.5-5x | Wave of failures |
| Foreclosure rate | 3-5% of mortgages | 2-8% | GFC was ~5% |
| Bank stress (capital ratio) | Drops to 4-6% | 2-8% | From ~10% healthy |
| Banking credit_multiplier | Drops to 0.6-0.8 | 0.4-0.9 | Credit crunch |
| Banking insolvent_count | 0-2 | 0-4 | Small/regional banks fail |
| Fed enters crisis mode | Yes | — | `fed_is_crisis_mode = true` |
| Stock momentum_state | -0.3 to -0.5 | -0.1 to -0.6 | Fear/panic |
| Housing momentum_state | -0.05 to -0.10 | -0.01 to -0.15 | Slower but persistent |

---

### T. Intervention & Bailout Dynamics

The policy response:

| Metric | Target | Acceptable Range | Notes |
|--------|--------|------------------|-------|
| Fed rate cut speed | 0% within 12-18mo of crisis | 0% within 6-24 months | Aggressive cuts |
| QE activation | Within 6mo of hitting ZLB | 3-12 months | When rates aren't enough |
| QE monthly purchases | $80-120B/month | $50-150B | Scales with crisis severity |
| Bank bailout (TBTF) | All Tier 1 banks survive | — | JPM, BofA, Wells, Citi |
| Bailout cost | 3-5% of GDP | 2-10% | TARP was ~$700B on ~$15T GDP |
| Fiscal stimulus size | 4-6% of GDP | 2-10% | ARRA was $787B |
| UI claims spike | 3-5x normal | 2-10x | Automatic stabilizer |
| Stimulus activation | Within 2-3 months of unemployment trigger | 1-6 months | 8% unemployment triggers |
| PPP activation | Same as stimulus | — | If ppp_enabled = true |
| Fed balance sheet expansion | +50-100% from pre-crisis | +30-150% | $4T → $6-8T |

---

### U. Recovery Dynamics

The post-bailout recovery:

| Metric | Target | Acceptable Range | Notes |
|--------|--------|------------------|-------|
| Time to pre-crash GDP | 2-4 years | 1-6 years | With intervention |
| Time to pre-crash unemployment | 3-6 years | 2-8 years | Labor market lags |
| Stock market recovery | 3-5 years | 2-7 years | To previous peak |
| Housing recovery | 5-8 years | 4-10 years | Slower than stocks |
| New bubble begins forming | 2-4 years post-trough | 1-6 years | Low rates fuel it |
| Government debt increase per cycle | +15-30% of GDP | +10-50% | Ratchets up |
| Fed exits crisis mode | 3-5 years post-crisis start | 2-8 years | Gradual normalization |
| Fed rate hiking begins | 2-4 years post-trough | 1-6 years | Slow, cautious |
| QE taper | 1-2 years after recovery | 6mo-3 years | Gradual taper |
| Banking capital ratio recovery | To 10%+ within 3-5 years | 2-8 years | NIM + bailouts rebuild |
| Credit multiplier recovery | To 1.0 within 2-4 years | 1-6 years | Banks start lending again |
| Foreclosure rate normalization | < 1% within 3-5 years | 2-7 years | Overhang clears slowly |
| Stimulus deactivation | 18-24 months post-activation | 12-36 months | Duration from StimulusParams |

---

### V. Long-Term Trends (40-Year Run)

Secular trends across multiple cycles — every major metric should evolve as follows:

#### V.1 Macro Aggregates

| Metric | 40-Year Trajectory | Notes |
|--------|-------------------|-------|
| Real GDP growth (CAGR) | 2-2.5% | Despite crashes. US 1985-2025 ≈ 2.4% |
| Nominal GDP growth (CAGR) | 4-5% | Real + inflation |
| Crashes in 40 years | 1-4 (target 2-3) | Regular feature, not a bug |
| Average cycle length | 10-15 years | Peak-to-peak |

#### V.2 Prices & Wages

| Metric | 40-Year Trajectory | Notes |
|--------|-------------------|-------|
| Price level | ~2.5x initial (2.5% CAGR) | Prices double roughly every 28 years at 2.5% |
| Avg wage (nominal) | ~2.5-3x initial | Tracks prices + small real gains |
| Real median wage growth | 0.5-1%/yr | Stagnant relative to GDP. US median real wage barely grew |
| Markup | Stable around 15-20% | Mean-reverts. No secular trend |

#### V.3 Inequality & Distribution

| Metric | 40-Year Trajectory | Notes |
|--------|-------------------|-------|
| Wealth Gini | Increasing | Each cycle concentrates wealth |
| Top 20% wealth share | 70% → 85%+ | Grows over cycles (bailouts protect asset holders) |
| Top 20% investment wealth share | 85% → 90%+ | Stock/bond holdings increasingly concentrated |
| Bottom 20% wealth share | ~2% → ~1% | Minimal and declining |
| MPC gap (Q5 vs Q1) | Widening slightly | As wealth concentrates, aggregate MPC falls |

#### V.4 Government & Debt

| Metric | 40-Year Trajectory | Notes |
|--------|-------------------|-------|
| Government debt-to-GDP | 40% → 120%+ | Ratchets up each crisis (+15-30% per cycle) |
| Government spending-to-GDP | Slowly rising | Entitlements + crisis spending |
| Government revenue-to-GDP | Roughly stable | Tax base grows with GDP |
| Cumulative stimulus cost | Growing | Each crisis requires bigger intervention |
| Fed balance sheet | $4T → $8-12T+ | Ratchets up (never fully unwinds QE) |

#### V.5 Private Sector

| Metric | 40-Year Trajectory | Notes |
|--------|-------------------|-------|
| Private debt-to-GDP | 50-80% (cyclical) | Builds during bubbles, deleverages in crashes |
| Firm profit margins | Stable or slowly rising | Globalization + market power |
| Corporate cash holdings | Growing | Precautionary savings post-GFC |
| Firm count | Growing slowly | Entry > exit on average |
| Productivity (level) | 1.0 → 1.25-1.35 | 0.6%/yr CAGR over 40 years |

#### V.6 Financial Sector

| Metric | 40-Year Trajectory | Notes |
|--------|-------------------|-------|
| Bank assets-to-GDP | Growing slowly | Financial deepening |
| Bank capital ratio | Stable ~10-12% | Regulatory floor + profit rebuilding |
| Cumulative bank bad debt | Growing (with crises) | Each crisis adds losses |
| Banking concentration | Stable or increasing | Mergers during crises |

#### V.7 Asset Markets

| Metric | 40-Year Trajectory | Notes |
|--------|-------------------|-------|
| Stock index (nominal) | 100 → ~4,500-5,000 (10% CAGR) | Despite 3-4 crashes of -35-50% |
| Stock P/E | Oscillating 12-35, mean ~17 | No secular trend, cycles around mean |
| Home price index (nominal) | 100 → ~400-500 (4% CAGR) | Slower than stocks, less volatile |
| Price-to-income | Oscillating 2.5-6.0, mean ~3.5 | No secular trend if wages keep pace |
| Homeownership rate | Oscillating 63-68% | No clear trend, cycles with credit |
| Total household wealth-to-GDP | 4x → 5-6x | Asset appreciation > GDP growth |

#### V.8 Investment & Portfolios

| Metric | 40-Year Trajectory | Notes |
|--------|-------------------|-------|
| n_shareholders | Growing (more participation over time) | Secular trend toward more stock ownership |
| Total shares held | Monotonically increasing | No sell mechanism in model |
| pct_underwater | Cycles: low in booms, spikes in crashes | Always recovers post-crash |
| Q5 avg unrealized gain | Large and growing | Compounding over decades |
| Q1 avg unrealized gain | Small, can go negative in crashes | Late, small investments |

#### V.9 Employment Sectors

| Metric | 40-Year Trajectory | Notes |
|--------|-------------------|-------|
| Private employment share | Stable ~69-70% | Dominant, no clear trend |
| Government employment share | Stable ~14% | Slow growth in absolute, stable % |
| Nonprofit employment share | Stable ~8% | Growing sector in absolute terms |
| Contractor share | Stable ~6% | Tied to government spending |
| Self-employed share | Stable ~1-2% | Small and stable |

---

### W. The Bubble as Money Creation (Key Insight)

The bubble economy works differently from the stable model:

| Feature | Stable Model (Neolib Utopia) | Bubble Model (Real Economy) |
|---------|------------------------------|----------------------------|
| Money creation | Mainly government deficit | Asset inflation + credit expansion |
| Stimulus source | Keynesian spending | Wealth effect + leverage |
| Debt-to-GDP | High (govt fills gap) | Lower govt, higher private |
| Growth driver | Government + wages | Government + wages + asset appreciation |
| Inequality | Moderate | Increasing (wealth effect) |
| Stability | Constant | Cyclical (stable between crashes) |

**Key metrics to track for this insight:**
- Private credit creation vs government deficit spending
- Wealth effect contribution to consumption (should be 10-20% during bubbles)
- Private debt-to-GDP vs government debt-to-GDP
- Share of GDP growth attributable to asset-driven consumption
- `stock_wealth_effect + home_wealth_effect` relative to total consumption

---

## Hard Constraints (Model Must Not Violate)

These are ABSOLUTE FAILURE conditions. If ANY of these are breached, the model has a bug:

| Constraint | Limit | Notes |
|------------|-------|-------|
| Unemployment | Never > 25% | Even COVID was 15% |
| GDP | Never negative for > 8 consecutive quarters (24 months) | Even GFC was 6 quarters |
| Inflation | Never > 10%/year sustained (3+ months) | We're not modeling hyperinflation |
| Deflation | Never worse than -3%/year sustained | Brief deflation OK in crashes |
| Bank failures | ≤ 4 of 14 banks insolvent simultaneously | TBTF means big ones survive |
| Tier 1 bank failure | Tier 1 banks (>5% market share) must NEVER fail | JPM, BofA, Wells, Citi |
| Recovery | Must happen within 8 years of crash | No permanent depressions |
| Stock market | Must recover to prior peak eventually | History: always has |
| Housing market | Must recover to prior peak eventually | History: always has (nominal) |
| Active firm count | Never < 40% of initial count | Economy must function |
| Banking credit_multiplier | Never = 0.0 for > 6 months | Some credit must exist |
| Fed funds rate | Never negative | No NIRP in US model |
| Home price index | Never < 30 | Price floor for stability |
| Stock index | Never < 20 | Price floor for stability |
| avg_markup | Never < 5% or > 40% | Price params enforce this |
| capacity_utilization | Never > 100% | Physical constraint |
| homeownership_rate | Never < 50% or > 80% | Structural constraint |
| avg_ltv (system-wide) | Never > 100% | System-wide negative equity = model failure |
| inventory_months | Never > 6.0 | Indicates demand collapse / production bug |
| consumption_rate | Never > 1.15 for > 6 months | Means wealth is being devoured |
| NaN or Inf in ANY metric | Never | Numerical stability requirement |

---

## Validation Approach

### Phase 1: Single Cycle
Run 15-year sim. Should see:
1. 5-8 years of expansion with rising asset prices
2. Bubble peaks (P/E > 25, housing > 10%/year)
3. Crash occurs
4. Intervention kicks in (Fed rate cuts, QE, stimulus)
5. Recovery begins
6. All metrics stay within "Acceptable Range" during expansion
7. All metrics stay within "Crisis Range" during crash/recovery
8. No hard limits breached

### Phase 2: Multi-Cycle
Run 40-year sim. Should see:
1. 3-4 complete cycles
2. Each cycle follows the pattern
3. Long-term trends match (Section V)
4. Government debt trends upward
5. Wealth inequality increases
6. All metrics follow their 40-year trajectories

### Phase 3: Metric Coverage Audit
For each field in StepMetrics:
1. Verify it has a success criterion in this document ✓
2. Verify the criterion has real-world justification ✓
3. Verify the acceptable range is wide enough for normal variation ✓
4. Verify the hard limit catches genuine model failures ✓
5. Verify the crisis range covers historical worst cases ✓

### Phase 4: Historical Comparison
Compare 40-year run to actual 1985-2025 data:
- Similar GDP growth trajectory
- Similar crash frequency and severity
- Similar debt and inequality trends
- Similar intervention patterns
- Similar asset market returns

---

## Metric Coverage Checklist

Every field in `StepMetrics` mapped to its criterion section:

| StepMetrics Field | Section | Status |
|-------------------|---------|--------|
| `step` | N/A (time index) | ✓ |
| `gdp` | A | ✓ |
| `total_consumption` | A | ✓ |
| `total_production` | A | ✓ |
| `consumption_rate` | A | ✓ |
| `unemployment_rate` | B | ✓ |
| `avg_wage` | B | ✓ |
| `avg_price` | C | ✓ |
| `inflation` | C | ✓ |
| `avg_profit_margin` | D | ✓ |
| `total_inventory` | D | ✓ |
| `inventory_months` | D | ✓ |
| `active_firm_count` | D | ✓ |
| `avg_productivity` | D | ✓ |
| `avg_capacity_utilization` | D | ✓ |
| `avg_markup` | D | ✓ |
| `total_firm_cash` | D | ✓ |
| `total_dividends` | D | ✓ |
| `total_household_wealth` | P | ✓ |
| `bank_loans` | F | ✓ |
| `bad_debt` | F | ✓ |
| `government_spending` | G | ✓ |
| `government_revenue` | G | ✓ |
| `government_debt` | G | ✓ |
| `govt_flow_direct_payroll` | G | ✓ |
| `govt_flow_grants` | G | ✓ |
| `govt_flow_contracts` | G | ✓ |
| `govt_flow_transfers` | G | ✓ |
| `housing_rent` | H | ✓ |
| `housing_vacancy` | H | ✓ |
| `housing_rent_growth` | H | ✓ |
| `landlord_profit` | H | ✓ |
| `private_firm_count` | I | ✓ |
| `nonprofit_firm_count` | I | ✓ |
| `government_firm_count` | I | ✓ |
| `religious_firm_count` | I | ✓ |
| `contractor_firm_count` | I | ✓ |
| `self_employed_count` | I | ✓ |
| `private_employment` | I | ✓ |
| `nonprofit_employment` | I | ✓ |
| `government_employment` | I | ✓ |
| `religious_employment` | I | ✓ |
| `contractor_employment` | I | ✓ |
| `self_employed_employment` | I | ✓ |
| `stock_index` | J | ✓ |
| `stock_pe_ratio` | J | ✓ |
| `stock_annual_return` | J | ✓ |
| `stock_monthly_return` | J | ✓ |
| `stock_is_bubble` | J | ✓ |
| `stock_is_crashing` | J | ✓ |
| `stock_wealth_effect` | J | ✓ |
| `total_investment_wealth` | J | ✓ |
| `home_price_index` | K | ✓ |
| `home_price_to_income` | K | ✓ |
| `home_annual_return` | K | ✓ |
| `home_monthly_return` | K | ✓ |
| `home_is_bubble` | K | ✓ |
| `home_is_crashing` | K | ✓ |
| `home_wealth_effect` | K | ✓ |
| `homeownership_rate` | K | ✓ |
| `avg_ltv` | K | ✓ |
| `total_home_equity` | K | ✓ |
| `total_mortgage_debt` | K | ✓ |
| `foreclosures_this_month` | K | ✓ |
| `total_foreclosures` | K | ✓ |
| `total_firm_debt` | E | ✓ |
| `avg_debt_to_revenue` | E | ✓ |
| `firms_in_distress` | E | ✓ |
| `insolvencies_this_month` | E | ✓ |
| `total_insolvencies` | E | ✓ |
| `debt_defaults_this_month` | E | ✓ |
| `total_shares_held` | O | ✓ |
| `total_cost_basis` | O | ✓ |
| `total_unrealized_gain` | O | ✓ |
| `n_shareholders` | O | ✓ |
| `avg_gain_q5` | O | ✓ |
| `avg_gain_q1` | O | ✓ |
| `pct_underwater` | O | ✓ |
| `banking_total_assets` | L | ✓ |
| `banking_total_equity` | L | ✓ |
| `banking_avg_capital_ratio` | L | ✓ |
| `banking_credit_multiplier` | L | ✓ |
| `banking_insolvent_count` | L | ✓ |
| `banking_stressed_count` | L | ✓ |
| `banking_bad_debt_month` | L | ✓ |
| `banking_cumulative_bad_debt` | L | ✓ |
| `fed_funds_rate` | M | ✓ |
| `fed_target_rate` | M | ✓ |
| `fed_balance_sheet` | M | ✓ |
| `fed_is_crisis_mode` | M | ✓ |
| `fed_is_qe_active` | M | ✓ |
| `fed_qe_purchases` | M | ✓ |
| `fed_cumulative_qe` | M | ✓ |
| `fed_bank_bailout_cost` | M | ✓ |
| `fed_homeowner_bailout_cost` | M | ✓ |
| `fed_banks_bailed_out` | M | ✓ |
| `fed_homeowners_helped` | M | ✓ |
| `fed_reo_units` | M | ✓ |
| `mortgage_rate` | M | ✓ |
| `corporate_rate` | M | ✓ |
| `stimulus_is_active` | N | ✓ |
| `stimulus_months_active` | N | ✓ |
| `ui_payments_this_month` | N | ✓ |
| `enhanced_ui_payments` | N | ✓ |
| `stimulus_tax_cuts` | N | ✓ |
| `stimulus_spending` | N | ✓ |
| `stimulus_transfers` | N | ✓ |
| `stimulus_checks_paid` | N | ✓ |
| `ppp_disbursed` | N | ✓ |
| `ppp_forgiven` | N | ✓ |
| `total_ui_paid` | N | ✓ |
| `total_stimulus_cost` | N | ✓ |
| `n_receiving_ui` | N | ✓ |
| `n_receiving_enhanced_ui` | N | ✓ |
| `n_ppp_firms` | N | ✓ |

**Total StepMetrics fields: 105 (including `step`). All 105 covered. ✓**

---

## Notes

- These criteria describe the **bank bailout** version (actual history)
- The **homeowner bailout** counterfactual uses the same bubble formation and crash dynamics, but different intervention
- The **AI disruption** scenarios will be layered on TOP of this base economy
- Getting the bubble economy right is prerequisite to realistic AI scenarios
- Any new metric added to `StepMetrics` MUST have criteria added here before merging
