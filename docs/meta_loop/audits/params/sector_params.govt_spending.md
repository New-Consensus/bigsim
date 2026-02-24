# Audit Report: Government Spending Parameters

**Parameter Group:** Government spending channels + reserves  
**File:** `/home/zack/repos/beforeit-sim/src/econsim/types/economy.jl`  
**Struct:** `SectorParams`  
**Date:** 2025-02-24

---

## Current Values

| Parameter | Current Value | Description |
|-----------|---------------|-------------|
| `govt_direct_payroll_share` | 0.50 | 50% → government establishments |
| `govt_grants_share` | 0.20 | 20% → nonprofit grants |
| `govt_contracts_share` | 0.20 | 20% → contractor firms |
| `govt_transfers_share` | 0.10 | 10% → household transfers |
| `govt_excess_stabilization_hold_share` | 0.20 | 20% hold back for stabilization |
| `govt_cash_cap_months` | 3.0 | Legacy cap (months) |
| `govt_reserve_target_months` | 1.0 | Government operating reserve |
| `nonprofit_reserve_target_months` | 1.5 | Nonprofit operating reserve |
| `religious_reserve_target_months` | 1.5 | Religious org operating reserve |

---

## What This Means (Plain English)

When the government spends money, it goes through several channels: direct paychecks to employees, contracts to companies, grants to nonprofits, and transfers to individuals (Social Security, Medicare, etc.). Getting these shares right determines how fiscal policy flows through the simulated economy.

In the real US federal budget:
- **Transfer payments dominate**: ~61% goes to mandatory programs (Social Security, Medicare, Medicaid, income security)
- **Discretionary spending is ~26%** of the budget, split between defense and non-defense
- **Within discretionary**: 
  - Federal employee payroll: ~4-5% of total spending (~15-20% of discretionary)
  - Contracts/procurement: ~13% of total (~50% of discretionary, heavily defense)
  - Grants to state/local: ~16-18% of total (~60% of discretionary)

The simulation's "government spending" channel allocation operates differently from the full federal budget—it's specifically how discretionary spending flows to model sectors. However, the current allocation **over-weights payroll (50%)** and **under-weights contracts (20%)** compared to actual federal spending patterns.

---

## Research Findings

### Federal Spending Composition (FY2024)
- **Mandatory (transfers):** 61% — Social Security, Medicare, Medicaid
- **Discretionary:** 26% — defense + non-defense
- **Net interest:** 13%

### Within Discretionary Spending
| Category | % of Total Budget | % of Discretionary |
|----------|-------------------|-------------------|
| Defense (contracts-heavy) | 13% | ~50% |
| Non-defense contracts | ~5-8% | ~20-30% |
| Federal payroll (civilian) | 4-5% | ~15-20% |
| Grants to state/local | 16-18% | ~60-70% |

### Nonprofit Reserves (Real-World)
- **Standard recommendation:** 3-6 months operating expenses
- **Minimum baseline:** 3 months (Nonprofit Operating Reserves Initiative)
- **Current reality:** Many nonprofits have ≤3 months (52% in 2023)

### Religious Organizations
- Similar to nonprofits but typically run leaner
- No formal benchmark, but churches often hold 1-3 months

---

## Audit Assessment

### ❌ Government Spending Allocation (govt_*_share parameters)

**Issue:** The current allocation (50% payroll, 20% contracts, 20% grants, 10% transfers) does not match US federal spending patterns.

| Issue | Current | Real-World | Severity |
|-------|---------|------------|----------|
| Payroll share | 50% | 15-20% of discretionary | **Too high** |
| Contracts share | 20% | 50%+ of discretionary | **Too low** |
| Grants share | 20% | 60-70% of discretionary | **Too low** |
| Transfers share | 10% | (modeled separately) | N/A |

**Note:** The simulation models transfers separately via `TransferParams` (EITC, SNAP, Medicaid). The `govt_transfers_share` here likely represents direct household transfers outside those programs.

**Recommendation:** Reallocate toward:
- **Payroll:** 25% (closer to actual ~15-20% of discretionary)
- **Contracts:** 35% (reflecting heavy defense procurement)
- **Grants:** 30% (reflecting federal grants to state/local)
- **Transfers:** 10% (direct transfers, separate from mandatory programs)

### ⚠️ Stabilization Hold Share

**Current:** 20%  
**Assessment:** Reasonable. Holding back some excess for counter-cyclical purposes is realistic.

### ⚠️ Cash Cap (Legacy)

**Current:** 3.0 months  
**Assessment:** This is a deprecated parameter kept for compatibility. No change needed.

### ⚠️ Reserve Targets

| Parameter | Current | Recommended | Notes |
|-----------|---------|-------------|-------|
| `govt_reserve_target_months` | 1.0 | 1.0-1.5 | Reasonable for government operations |
| `nonprofit_reserve_target_months` | 1.5 | 3.0 | **Too low** — real-world recommendation is 3-6 months |
| `religious_reserve_target_months` | 1.5 | 2.0 | **Slightly low** — churches run lean but 2 months is safer |

---

## Recommended Fixes

### Option A: Align with Real-World Federal Spending

```julia
# Government spending flow allocation (must sum to 1.0)
govt_direct_payroll_share::Float64 = 0.25   # 25% → government establishments (was 50%)
govt_grants_share::Float64 = 0.30          # 30% → nonprofit grants (was 20%)
govt_contracts_share::Float64 = 0.35       # 35% → contractor firms (was 20%)
govt_transfers_share::Float64 = 0.10      # 10% → household transfers (unchanged)

# Reserve targets
govt_reserve_target_months::Float64 = 1.0       # Unchanged
nonprofit_reserve_target_months::Float64 = 3.0  # 3 months (was 1.5)
religious_reserve_target_months::Float64 = 2.0  # 2 months (was 1.5)
```

### Option B: Conservative Adjustments (More Stable)

```julia
# If the model relies heavily on government payroll for demand:
govt_direct_payroll_share::Float64 = 0.35   # 35% → down from 50%
govt_grants_share::Float64 = 0.25          # 25% → up from 20%
govt_contracts_share::Float64 = 0.30       # 30% → up from 20%
govt_transfers_share::Float64 = 0.10       # 10% → unchanged

# Reserve targets
nonprofit_reserve_target_months::Float64 = 2.5  # 2.5 months
religious_reserve_target_months::Float64 = 2.0 # 2 months
```

---

## Verdict

| Parameter | Old Value | New Value (Option A) | Status |
|-----------|-----------|----------------------|--------|
| `govt_direct_payroll_share` | 0.50 | 0.25 | 🔴 Needs fix |
| `govt_grants_share` | 0.20 | 0.30 | 🔴 Needs fix |
| `govt_contracts_share` | 0.20 | 0.35 | 🔴 Needs fix |
| `govt_transfers_share` | 0.10 | 0.10 | ✅ OK |
| `govt_excess_stabilization_hold_share` | 0.20 | 0.20 | ✅ OK |
| `govt_cash_cap_months` | 3.0 | 3.0 | ✅ OK (legacy) |
| `govt_reserve_target_months` | 1.0 | 1.0 | ✅ OK |
| `nonprofit_reserve_target_months` | 1.5 | 3.0 | 🔴 Needs fix |
| `religious_reserve_target_months` | 1.5 | 2.0 | 🔴 Needs fix |

**Overall Assessment:** The government spending channel allocation significantly misrepresents actual federal spending patterns, with payroll overweighted and contracts/grants underweighted. Nonprofit reserves are also unrealistically low compared to sector best practices.

---

## References

- BEA NIPA Tables 3.9/3.10 (Government consumption expenditures)
- CBO Federal Budget Data (FY2024)
- USAspending.gov federal contract data
- Nonprofit Operating Reserves Initiative (NORI) guidelines
- Tax Policy Center: Federal Grants to State/Local Governments
