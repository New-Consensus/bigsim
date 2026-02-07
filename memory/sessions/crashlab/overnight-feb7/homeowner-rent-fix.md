# Homeowner Rent Double-Charge Fix

**Date:** 2026-02-07
**Commit:** `9bb16b5` — "Fix double housing cost: skip rent for homeowners (they pay mortgage)"

## Problem
`collect_rent!` in `housing.jl` charged ALL households rent, including homeowners who already pay mortgages. ~60% of households were paying both rent (~30% of income) AND mortgage — a massive double-charge.

## Changes Made

### 1. `collect_rent!` — Skip homeowners in rent loop
Added early `continue` for households with `h.home_value > 0`. Only renters (`home_value == 0`) now pay rent.

### 2. `collect_rent!` — Fix occupied_units / vacancy_rate
Changed from `length(households)` to `count(h -> h.home_value <= 0, households)` so vacancy rate reflects actual rental demand, not total population.

### 3. `distribute_landlord_profits!` — No changes needed
Already works correctly: distributes `housing.landlord_profit` (derived from `total_rent`) to top 30% by wealth. Lower `total_rent` → lower profit → smaller distribution. Logic is sound.

## Expected Impact
- Homeowners recover ~30% of income as disposable income
- Higher consumption → higher GDP, tax revenue
- Should improve Debt/GDP ratio and homeownership stability
- Vacancy rate will increase (fewer "renters" in the pool)
