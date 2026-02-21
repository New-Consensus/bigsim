# New Charts Plan — 2026-02-06

## Charts to Add

### Group A: Homeownership & Mortgage Health (connect to BUG-002 fix)
1. **Homeownership Rate** — line chart of `homeownership_rate` over time with 65% target line
2. **Mortgage & Foreclosure Dashboard** — combo chart: `avg_ltv` (line), `foreclosures_this_month` (bar), `total_mortgage_debt` (area)
3. **Home Price to Income** — `home_price_to_income` with bubble threshold shading

### Group B: Firm Distress & Insolvency  
4. **Firm Distress** — combo: `insolvencies_this_month` (bar), `firms_in_distress` (line), `debt_defaults_this_month` (bar, different color)
5. **Firm Debt Health** — `avg_debt_to_revenue` and `total_firm_debt` dual-axis

### Group C: Investment & Inequality
6. **Investment Wealth Distribution** — `avg_gain_q5` vs `avg_gain_q1` (rich vs poor unrealized gains), plus `pct_underwater`
7. **Shareholder Stats** — `n_shareholders` and `total_unrealized_gain` over time

### Group D: Fed Crisis Tools
8. **Bailout Tracker** — combo chart: `fed_bank_bailout_cost` and `fed_homeowner_bailout_cost` (cumulative areas), `fed_banks_bailed_out` and `fed_homeowners_helped` (secondary axis)
9. **Interest Rate Transmission** — `fed_funds_rate`, `mortgage_rate`, `corporate_rate` on same chart (shows spread mechanics)
10. **QE & Balance Sheet** — `fed_balance_sheet` (area), `fed_qe_purchases` (bar), with crisis mode shading

### Group E: Fiscal Stimulus
11. **Stimulus Spending Breakdown** — stacked area: `ui_payments_this_month`, `enhanced_ui_payments`, `stimulus_checks_paid`, `ppp_disbursed`, `stimulus_spending`
12. **Stimulus Recipients** — `n_receiving_ui`, `n_receiving_enhanced_ui`, `n_ppp_firms`

### Group F: Sector Employment
13. **Employment by Sector** — stacked area: `private_employment`, `government_employment`, `nonprofit_employment`, `contractor_employment`, `self_employed_employment`

## Implementation Notes
- All charts go in new component files under `dashboard/src/components/`
- Use Recharts (already installed)
- Color scheme: match existing charts (NC brand colors)
- Responsive, tooltips on hover
- Group into tab sections on the simulate page

## Priority
A & D are highest priority (connect to bugs being fixed + core narrative of bank vs homeowner bailouts)
B & C next (inequality story)
E & F nice to have (detail views)
