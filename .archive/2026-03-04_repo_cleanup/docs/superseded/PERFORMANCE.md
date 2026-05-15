# Performance Analysis & Optimization

## Benchmark Results

| Scale | Before | After | Speedup |
|-------|--------|-------|---------|
| 10K households / 800 firms / 480 months | 9.8s | 2.9s | **3.4×** |
| 20K households / 920 firms / 480 months | 21.7s | 5.7s | **3.8×** |

*Benchmarked on Linode VPS (Linux 6.1.0-42-amd64, x64). Julia 1.x, 3 trials, best time.*

## Bottlenecks Found

### 1. Unnecessary Array Allocations (FIXED — biggest win)

The dominant bottleneck was **`filter()` calls rebuilding arrays every step**. Each `filter(h -> h.employed, households)` on 20K households allocates a new ~19K-element array. With ~20 such calls per step × 480 steps = ~10,000 allocations of 20K arrays.

**Household-level filters (20K allocations each, called per step):**
- `filter(h -> h.employed, households)` — used for donations, fees, taxes (3 calls)
- `filter(h -> !h.employed, households)` — used for UI, hiring in govt/nonprofit/religious (5 calls)
- `[h.wage for h in households if h.employed]` — array comprehension for avg wage
- `filter(h -> !h.employed || h.wealth_quintile <= 2, households)` — stimulus recipients

**Fix:** Replaced all household `filter()` calls with:
- Inline `if h.employed; continue; end` checks in existing loops
- Pre-built unemployed index vector (built once, shared across phases 15b/c/d)
- Direct computation without intermediate arrays

### 2. Dict Allocations Every Step (FIXED)

Multiple functions built `Dict(h.id => h for h in households)` every step:
- `process_layoffs!` in labor_market.jl — 20K-entry Dict
- `run_labor_market!` — both `household_by_id` AND `firm_by_id` Dicts
- `run_job_search!` — `firm_by_id` Dict
- `process_bankruptcy!` in firm_dynamics.jl — `household_by_id` Dict

**Fix:** 
- Eliminated `household_by_id` entirely — since `h.id == vector index` (established in `initialize_economy`), `households[worker_id]` is O(1) direct access
- Used `sizehint!` for remaining `firm_by_id` Dicts to reduce hash table resizing
- Reused the `firm_by_id` Dict built once at the top of `step!`

### 3. Redundant Loops Over Collections (FIXED)

Multiple passes over the same collection computing one thing each:

**step.jl Phase 11:**
- Loop 1: Reset `revenue=0, sales=0` for all active firms
- Loop 2: Set synthetic demand for non-private firms
- **Merged** into single pass

**step.jl Phase 9:**
- `count(h -> h.employed, households)` — pass 1
- `sum(h.wage for h in households if h.employed)` — pass 2
- **Merged** into single pass computing both

**goods_market.jl:**
- `[h.wage for h in households if h.employed]` then `sum/length` — allocated array + 2 passes
- **Replaced** with single-pass accumulation

**metrics.jl (already optimized):**
- Single-pass household loop computing consumption, wages, unemployment, wealth, shares
- Single-pass firm loop computing production, GDP, prices, inventory, sector counts

### 4. Expensive Sampling in Job Search (FIXED)

`sample()` was called for every searching household (~20% of 20K = 4K calls per step). The old implementation shuffled the entire `active_firms` array (900 elements) for each sample of 5 firms.

**Fix:** Fisher-Yates partial shuffle for small samples — O(n) instead of O(N).
For typical case (5 samples from 800 firms), uses random index selection with collision retry instead of shuffling 800 elements.

### 5. collect() + shuffle!() in Investment Phase (FIXED)

`shuffle(rng, collect(firms))` created a new copy of the entire firms vector every step.

**Fix:** Shuffle an index vector instead, iterate by index.

### 6. Array Allocations in Goods Market (FIXED)

- `prices = [f.price for f in firms]` — allocated price array
- `available = [firms[i].inventory for i in 1:n_firms]` — allocated inventory array
- `attractiveness .* available` — allocated product array
- `available_per_firm = [firms[i].inventory for i in 1:length(firms)]` — rationing array

**Fix:** Single-pass computation accessing `firms[i].price` and `firms[i].inventory` directly.

## Loop Analysis

### Before: ~33 household loops per step
Across step.jl + called functions, households were iterated approximately 33 times per step.

### After: ~30 explicit household loops per step in step.jl
However, the **effective work per loop is now much less** because:
- Many loops now do 2-3 things per iteration (merged)
- No loops allocate intermediate arrays
- filter() calls eliminated (each was an implicit loop + allocation)

The remaining loops are structurally necessary — they implement different phases of the simulation (banking, taxes, consumption, housing, UI, etc.) that modify household state sequentially.

### Remaining filter() calls
- **35 total** across all files (down from ~55+)
- **0 on household vectors** (all eliminated or replaced with inline checks)
- **~7 on firm vectors** (~900 elements) — acceptable overhead
- **Rest are in comments** or conditional paths (firm dynamics, one-time operations)

## Remaining Optimization Opportunities

### Multi-threading (Next Phase)
Independent household operations could be parallelized with `Threads.@threads`:
- Phase 2: Deposit interest (per-household, independent)
- Phase 5e: Job search (per-household, mostly independent)
- Phase 9: Tax collection (per-household, independent except total accumulation)
- Metrics collection (per-household aggregation)

**Estimated gain:** 2-4× on multi-core machines for the household-dominant phases.

### Algorithmic Improvements
1. **`findfirst(==(h.id), emp_list)`** in natural separations — linear scan through employee list for each separation. Could maintain a reverse index (household → position in employer's employee list), but the employee lists are typically 10-50 elements, so the constant factor is small.

2. **Firm entry `filter(f -> f.is_active, firms)`** — called 4+ times in firm_dynamics.jl. Could pass `active_firms` from step.jl instead of recomputing.

3. **`sum(f.revenue for f in active_firms)` variants** — multiple generator-based sums that iterate active_firms. Could be merged into single passes where they occur close together.

### Structural Optimizations (Higher Effort)
1. **Struct-of-Arrays (SoA) for households** — Instead of `Vector{Household}` (array of structs), use separate arrays for each field (`employed::BitVector`, `wealth::Vector{Float64}`, etc.). This would dramatically improve cache locality and enable SIMD vectorization.

2. **Pre-maintained employment indices** — Keep `employed_ids::Vector{Int}` and `unemployed_ids::Vector{Int}` as persistent state on the Economy, updated incrementally when employment changes. Currently we rebuild these when needed.

3. **Batch firm operations** — Several firm loops in step.jl could be merged (COLA + sector anchoring + demand signals).
