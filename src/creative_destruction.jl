# Creative Destruction Extension - Phase 1 & 2: Firm Exit and Entry
# 
# Phase 1: Adds true bankruptcy to BeforeIT - firms that stay insolvent for N 
#          consecutive periods are removed from the economy.
# Phase 2: Adds firm entry - new firms spawn based on market opportunities,
#          reusing slots from dead firms.
#
# Reference: CREATIVE_DESTRUCTION.md

using BeforeIT
using Statistics
using Distributions  # For Poisson distribution

#=============================================================================
  PHASE 1: FIRM EXIT (True Bankruptcy)
=============================================================================#

"""
    FirmHealthTracker

Tracks firm solvency over time to determine when firms should exit.

Fields:
- `consecutive_insolvent`: Periods each firm has been continuously insolvent
- `bankruptcy_threshold`: Periods of insolvency before firm exits (default: 4 = 1 year)
- `exited_firms`: Indices of firms currently dead (may be revived)
- `exit_events`: Detailed records of each exit event
- `total_exits`: Cumulative count of exits (not decremented by revivals)
"""
mutable struct FirmHealthTracker
    consecutive_insolvent::Vector{Int}
    bankruptcy_threshold::Int
    exited_firms::Vector{Int}
    exit_events::Vector{Dict}
    total_exits::Int
    
    function FirmHealthTracker(num_firms::Int; threshold::Int=4)
        new(
            zeros(Int, num_firms),
            threshold,
            Int[],
            Dict[],
            0
        )
    end
end

"""
    is_firm_insolvent(model, firm_idx::Int) -> Bool

Check if a firm is insolvent (negative deposits AND negative equity).
This is the condition that triggers BeforeIT's default refinancing.
"""
function is_firm_insolvent(model, firm_idx::Int)
    # A firm is insolvent if both deposits and equity are negative
    return model.firms.D_i[firm_idx] < 0 && model.firms.E_i[firm_idx] < 0
end

"""
    is_firm_active(model, firm_idx::Int) -> Bool

Check if a firm is still active (has positive capital or employment).
Dead firms have all resources zeroed out.
"""
function is_firm_active(model, firm_idx::Int)
    # A firm is active if it has any capital, workers, or inventory
    return model.firms.K_i[firm_idx] > 0 || 
           model.firms.N_i[firm_idx] > 0 ||
           model.firms.M_i[firm_idx] > 0
end

"""
    get_firm_workers(model, firm_idx::Int) -> Vector{Int}

Find all workers employed by a given firm.
Returns indices of workers in the w_act arrays.
"""
function get_firm_workers(model, firm_idx::Int)
    # O_h contains the employer index for each active worker
    # Note: BeforeIT uses 1-based indexing for firms
    return findall(model.w_act.O_h .== firm_idx)
end

"""
    remove_firm!(model, firm_idx::Int, tracker::FirmHealthTracker, period::Int)

Remove a firm from the economy:
1. Fire all workers (set them to unemployed)
2. Write off the firm's loans (bank takes the loss)
3. Zero out all firm resources
4. Record the exit event
"""
function remove_firm!(model, firm_idx::Int, tracker::FirmHealthTracker, period::Int)
    # Skip if firm already inactive
    if !is_firm_active(model, firm_idx)
        return false
    end
    
    # Record pre-exit state for analytics
    exit_event = Dict(
        "period" => period,
        "firm_idx" => firm_idx,
        "workers_laid_off" => Int(model.firms.N_i[firm_idx]),
        "capital_destroyed" => model.firms.K_i[firm_idx],
        "loans_written_off" => model.firms.L_i[firm_idx],
        "final_equity" => model.firms.E_i[firm_idx],
        "final_deposits" => model.firms.D_i[firm_idx],
        "periods_insolvent" => tracker.consecutive_insolvent[firm_idx]
    )
    
    # 1. Fire all workers at this firm
    workers = get_firm_workers(model, firm_idx)
    for h in workers
        model.w_act.O_h[h] = 0  # 0 = unemployed in BeforeIT
    end
    
    # 2. Write off firm's loans (bank absorbs the loss)
    loan_loss = model.firms.L_i[firm_idx]
    if loan_loss > 0
        model.bank.E_k -= loan_loss
    end
    
    # 3. Mark firm as inactive by zeroing out all resources
    # We keep the firm in arrays but make it economically dead
    model.firms.N_i[firm_idx] = 0      # workers (Int)
    model.firms.K_i[firm_idx] = 0.0      # capital
    model.firms.M_i[firm_idx] = 0.0      # materials/inventory
    model.firms.D_i[firm_idx] = 0.0      # deposits
    model.firms.L_i[firm_idx] = 0.0      # loans
    model.firms.E_i[firm_idx] = 0.0      # equity
    model.firms.Y_i[firm_idx] = 0.0      # output
    model.firms.Q_i[firm_idx] = 0.0      # quantity produced
    model.firms.S_i[firm_idx] = 0.0      # sales
    model.firms.Pi_i[firm_idx] = 0.0     # profits
    
    # Zero out demand/supply signals
    if hasproperty(model.firms, :Q_d_i)
        model.firms.Q_d_i[firm_idx] = 0.0
    end
    if hasproperty(model.firms, :Q_s_i)
        model.firms.Q_s_i[firm_idx] = 0.0
    end
    if hasproperty(model.firms, :N_d_i)
        model.firms.N_d_i[firm_idx] = 0  # desired employment (Int)
    end
    
    # 4. Record the exit
    push!(tracker.exited_firms, firm_idx)
    push!(tracker.exit_events, exit_event)
    tracker.total_exits += 1  # Cumulative count (not decremented by revivals)
    
    return true
end

"""
    process_bankruptcies!(model, tracker::FirmHealthTracker, period::Int) -> Int

Check all firms for insolvency and process bankruptcies.
Returns the number of firms that exited this period.

Note: This should be called BEFORE BeforeIT.step!() to prevent BeforeIT's 
default refinancing behavior from kicking in. Firms in exited_firms are 
skipped (they've already been processed and should stay dead).
"""
function process_bankruptcies!(model, tracker::FirmHealthTracker, period::Int)
    exits_this_period = 0
    num_firms = length(model.firms.D_i)
    
    # Ensure tracker has enough slots (in case model has more firms than expected)
    while length(tracker.consecutive_insolvent) < num_firms
        push!(tracker.consecutive_insolvent, 0)
    end
    
    for i in 1:num_firms
        # Skip already-exited firms (they're permanently dead unless revived)
        if i in tracker.exited_firms
            # Re-zero the firm in case BeforeIT tried to refinance it
            if is_firm_active(model, i)
                model.firms.N_i[i] = 0
                model.firms.K_i[i] = 0.0
                model.firms.M_i[i] = 0.0
                model.firms.D_i[i] = 0.0
                model.firms.L_i[i] = 0.0
                model.firms.E_i[i] = 0.0
            end
            continue
        end
        
        # Skip already-dead firms (not yet in exited list but inactive)
        if !is_firm_active(model, i)
            continue
        end
        
        if is_firm_insolvent(model, i)
            tracker.consecutive_insolvent[i] += 1
        else
            # Firm recovered - reset counter
            tracker.consecutive_insolvent[i] = 0
        end
        
        # Check if firm should exit
        if tracker.consecutive_insolvent[i] >= tracker.bankruptcy_threshold
            if remove_firm!(model, i, tracker, period)
                exits_this_period += 1
            end
        end
    end
    
    return exits_this_period
end

"""
    get_active_firm_count(model) -> Int

Count how many firms are still active in the economy.
"""
function get_active_firm_count(model)
    count = 0
    for i in 1:length(model.firms.K_i)
        if is_firm_active(model, i)
            count += 1
        end
    end
    return count
end

"""
    get_inactive_firm_indices(model) -> Vector{Int}

Get indices of firms that have been deactivated (K_i = 0, N_i = 0, M_i = 0).
"""
function get_inactive_firm_indices(model)
    inactive = Int[]
    for i in 1:length(model.firms.K_i)
        if !is_firm_active(model, i)
            push!(inactive, i)
        end
    end
    return inactive
end

"""
    get_tracker_stats(tracker::FirmHealthTracker) -> Dict

Get summary statistics from the health tracker.
"""
function get_tracker_stats(tracker::FirmHealthTracker)
    # Use cumulative total_exits, not current length of exited_firms
    # (which decreases when slots are revived for new firms)
    total_exits = tracker.total_exits
    
    if total_exits == 0
        return Dict(
            "total_exits" => 0,
            "currently_dead" => length(tracker.exited_firms),
            "total_workers_laid_off" => 0,
            "total_loans_written_off" => 0.0,
            "avg_periods_insolvent" => 0.0,
            "exit_events" => tracker.exit_events
        )
    end
    
    total_workers = sum(e["workers_laid_off"] for e in tracker.exit_events)
    total_loans = sum(e["loans_written_off"] for e in tracker.exit_events)
    avg_periods = mean(e["periods_insolvent"] for e in tracker.exit_events)
    
    return Dict(
        "total_exits" => total_exits,
        "currently_dead" => length(tracker.exited_firms),  # Slots still available for revival
        "total_workers_laid_off" => total_workers,
        "total_loans_written_off" => total_loans,
        "avg_periods_insolvent" => avg_periods,
        "exit_events" => tracker.exit_events
    )
end


#=============================================================================
  PHASE 2: FIRM ENTRY (New Firm Creation)
=============================================================================#

"""
    FirmEntryTracker

Tracks firm entry parameters and history.

Fields:
- `entry_rate`: Base probability of entry per period (e.g., 0.02 = 2% of existing firms)
- `min_unemployment`: Minimum unemployment rate to spawn firms (need available workers)
- `startup_capital_ratio`: Starting K relative to average firm (e.g., 0.5 = half of average)
- `startup_loan_ratio`: Starting L relative to K (e.g., 0.6 = 60% debt financed)
- `min_profitability`: Minimum average firm profitability to enable entry
- `new_firms_spawned`: Total count of firms spawned
- `entry_events`: Detailed records of each entry event
- `revived_slots`: Slots that were dead firms and have been reactivated
"""
mutable struct FirmEntryTracker
    entry_rate::Float64
    min_unemployment::Float64
    startup_capital_ratio::Float64
    startup_loan_ratio::Float64
    min_profitability::Float64
    new_firms_spawned::Int
    entry_events::Vector{Dict}
    revived_slots::Vector{Int}
    
    function FirmEntryTracker(;
        entry_rate::Float64=0.02,           # 2% of active firms per period
        min_unemployment::Float64=0.02,     # At least 2% unemployment needed
        startup_capital_ratio::Float64=0.5, # Start with half of average capital
        startup_loan_ratio::Float64=0.6,    # 60% debt financed
        min_profitability::Float64=0.0      # Average profits must be positive
    )
        new(
            entry_rate,
            min_unemployment,
            startup_capital_ratio,
            startup_loan_ratio,
            min_profitability,
            0,
            Dict[],
            Int[]
        )
    end
end

"""
    get_unemployed_count(model) -> Int

Count unemployed workers (those with O_h == 0).
"""
function get_unemployed_count(model)
    return sum(model.w_act.O_h .== 0)
end

"""
    compute_unemployment_rate(model) -> Float64

Compute the unemployment rate.
"""
function compute_unemployment_rate(model)
    total_workers = length(model.w_act.O_h)
    unemployed = get_unemployed_count(model)
    return total_workers > 0 ? unemployed / total_workers : 0.0
end

"""
    get_active_firm_indices(model) -> Vector{Int}

Get indices of firms that are currently active.
"""
function get_active_firm_indices(model)
    active = Int[]
    for i in 1:length(model.firms.K_i)
        if is_firm_active(model, i)
            push!(active, i)
        end
    end
    return active
end

"""
    safe_mean(arr)

Compute mean with empty array protection.
"""
function safe_mean(arr)
    isempty(arr) ? 0.0 : mean(arr)
end

"""
    compute_average_firm_stats(model) -> Dict

Compute average characteristics of active firms for spawning new ones.
"""
function compute_average_firm_stats(model)
    active = get_active_firm_indices(model)
    
    if isempty(active)
        return nothing
    end
    
    # Filter out any NaN or Inf values when computing means
    safe_values(arr) = filter(x -> isfinite(x), arr)
    
    # Compute means of active firms with safety checks
    return Dict(
        "K" => safe_mean(safe_values(model.firms.K_i[active])),
        "M" => safe_mean(safe_values(model.firms.M_i[active])),
        "D" => safe_mean(safe_values(model.firms.D_i[active])),
        "L" => safe_mean(safe_values(model.firms.L_i[active])),
        "E" => safe_mean(safe_values(model.firms.E_i[active])),
        "N" => safe_mean(Float64.(model.firms.N_i[active])),
        "alpha_bar" => safe_mean(safe_values(model.firms.alpha_bar_i[active])),
        "beta" => safe_mean(safe_values(model.firms.beta_i[active])),
        "kappa" => safe_mean(safe_values(model.firms.kappa_i[active])),
        "w_bar" => safe_mean(safe_values(model.firms.w_bar_i[active])),
        "delta" => safe_mean(safe_values(model.firms.delta_i[active])),
        "tau_Y" => safe_mean(safe_values(model.firms.tau_Y_i[active])),
        "tau_K" => safe_mean(safe_values(model.firms.tau_K_i[active])),
        "pi_bar" => safe_mean(safe_values(model.firms.pi_bar_i[active])),
        "P" => safe_mean(safe_values(model.firms.P_i[active])),
        "Pi" => safe_mean(safe_values(model.firms.Pi_i[active])),  # Average profitability
        "count" => length(active)
    )
end

"""
    find_inactive_slot(model, health_tracker::FirmHealthTracker) -> Union{Int, Nothing}

Find an inactive firm slot that can be reused for a new firm.
Returns the index if found, nothing if no slots available.
"""
function find_inactive_slot(model, health_tracker::FirmHealthTracker)
    inactive = get_inactive_firm_indices(model)
    
    # Prefer slots that were from exited firms
    for i in health_tracker.exited_firms
        if i in inactive
            return i
        end
    end
    
    # Otherwise use any inactive slot
    return isempty(inactive) ? nothing : inactive[1]
end

"""
    spawn_firm!(model, slot::Int, entry_tracker::FirmEntryTracker, 
                health_tracker::FirmHealthTracker, avg_stats::Dict, period::Int) -> Bool

Spawn a new firm in the given slot.
Returns true if successful.
"""
function spawn_firm!(model, slot::Int, entry_tracker::FirmEntryTracker, 
                     health_tracker::FirmHealthTracker, avg_stats::Dict, period::Int)
    
    # Calculate startup values based on averages and ratios
    startup_K = avg_stats["K"] * entry_tracker.startup_capital_ratio
    startup_L = startup_K * entry_tracker.startup_loan_ratio
    startup_E = startup_K - startup_L  # Equity = Capital - Loans
    startup_D = max(avg_stats["D"] * entry_tracker.startup_capital_ratio, 100.0)  # Some starting deposits
    startup_M = avg_stats["M"] * entry_tracker.startup_capital_ratio
    
    # Determine sector - sample from existing firms' sectors
    active = get_active_firm_indices(model)
    if !isempty(active)
        sample_firm = rand(active)
        sector = model.firms.G_i[sample_firm]
    else
        sector = 1  # Default to sector 1 if no active firms
    end
    
    # Initialize the new firm's characteristics
    # Production parameters - sample with some variation from averages
    variation = 0.8 + 0.4 * rand()  # Random factor between 0.8 and 1.2
    
    model.firms.G_i[slot] = sector
    model.firms.alpha_bar_i[slot] = avg_stats["alpha_bar"] * variation  # Productivity
    model.firms.beta_i[slot] = avg_stats["beta"]  # Production elasticity
    model.firms.kappa_i[slot] = avg_stats["kappa"]  # Capacity utilization
    model.firms.w_bar_i[slot] = avg_stats["w_bar"]  # Reference wage
    model.firms.w_i[slot] = 0.0  # Current wage (will be set in labor market)
    model.firms.delta_i[slot] = avg_stats["delta"]  # Depreciation
    model.firms.tau_Y_i[slot] = avg_stats["tau_Y"]  # Output tax
    model.firms.tau_K_i[slot] = avg_stats["tau_K"]  # Capital tax
    model.firms.pi_bar_i[slot] = avg_stats["pi_bar"]  # Markup
    
    # Balance sheet
    model.firms.K_i[slot] = startup_K
    model.firms.M_i[slot] = startup_M
    model.firms.L_i[slot] = startup_L
    model.firms.D_i[slot] = startup_D
    model.firms.E_i[slot] = startup_E
    
    # Initial employment - start with 1 worker, will hire more in labor market
    model.firms.N_i[slot] = 0  # Will hire in next labor market round
    model.firms.N_d_i[slot] = max(1, Int(round(avg_stats["N"] * entry_tracker.startup_capital_ratio)))
    
    # Production/sales (will be computed in simulation step)
    model.firms.Y_i[slot] = 0.0
    model.firms.Q_i[slot] = 0.0
    model.firms.Q_d_i[slot] = avg_stats["K"] * entry_tracker.startup_capital_ratio * avg_stats["alpha_bar"] * 0.1  # Some initial demand
    model.firms.Q_s_i[slot] = 0.0
    model.firms.P_i[slot] = avg_stats["P"]
    model.firms.S_i[slot] = 0.0
    model.firms.Pi_i[slot] = 0.0
    model.firms.V_i[slot] = 0
    model.firms.I_i[slot] = 0.0
    
    # Expected values
    model.firms.P_bar_i[slot] = avg_stats["P"]
    model.firms.P_CF_i[slot] = avg_stats["P"]
    model.firms.Pi_e_i[slot] = avg_stats["Pi"] * entry_tracker.startup_capital_ratio
    model.firms.K_e_i[slot] = startup_K
    model.firms.L_e_i[slot] = startup_L
    
    # Demand/changes
    model.firms.DS_i[slot] = 0.0
    model.firms.DM_i[slot] = 0.0
    model.firms.DL_i[slot] = 0.0
    model.firms.DL_d_i[slot] = 0.0
    model.firms.I_d_i[slot] = 0.0
    model.firms.DM_d_i[slot] = 0.0
    
    # Household fields for the entrepreneur (firm owner)
    model.firms.Y_h[slot] = 0.0
    model.firms.C_d_h[slot] = 0.0
    model.firms.I_d_h[slot] = 0.0
    model.firms.C_h[slot] = 0.0
    model.firms.I_h[slot] = 0.0
    model.firms.K_h[slot] = startup_K * 0.1  # Some personal capital
    model.firms.D_h[slot] = startup_D * 0.1  # Some personal deposits
    
    # Bank provides the startup loan
    # Note: BeforeIT tracks loans in individual firm L_i, not a separate bank L_k field
    # The bank's assets are implicitly the sum of firm loans
    # Bank equity decreases slightly as it extends credit (simplified)
    # This is handled implicitly in BeforeIT's accounting
    
    # Remove from exited firms list (slot is now active)
    filter!(x -> x != slot, health_tracker.exited_firms)
    
    # Reset insolvency counter for this slot
    if slot <= length(health_tracker.consecutive_insolvent)
        health_tracker.consecutive_insolvent[slot] = 0
    end
    
    # Record the entry event
    entry_event = Dict(
        "period" => period,
        "firm_idx" => slot,
        "sector" => sector,
        "startup_capital" => startup_K,
        "startup_loan" => startup_L,
        "startup_equity" => startup_E,
        "desired_employment" => model.firms.N_d_i[slot],
        "productivity" => model.firms.alpha_bar_i[slot]
    )
    push!(entry_tracker.entry_events, entry_event)
    push!(entry_tracker.revived_slots, slot)
    entry_tracker.new_firms_spawned += 1
    
    return true
end

"""
    maybe_spawn_firms!(model, entry_tracker::FirmEntryTracker, 
                       health_tracker::FirmHealthTracker, period::Int) -> Int

Check entry conditions and spawn new firms if appropriate.
Returns the number of new firms spawned this period.
"""
function maybe_spawn_firms!(model, entry_tracker::FirmEntryTracker, 
                            health_tracker::FirmHealthTracker, period::Int)
    
    # Get economy state
    avg_stats = compute_average_firm_stats(model)
    if avg_stats === nothing
        return 0  # No active firms to base new ones on
    end
    
    avg_profit = avg_stats["Pi"]
    unemployment_rate = compute_unemployment_rate(model)
    active_count = avg_stats["count"]
    
    # Check entry conditions
    # 1. Average profitability must be positive (economy is healthy)
    if avg_profit < entry_tracker.min_profitability
        return 0
    end
    
    # 2. There must be available labor (some unemployment)
    if unemployment_rate < entry_tracker.min_unemployment
        return 0
    end
    
    # 3. Need available slots (dead firms to revive)
    available_slots = get_inactive_firm_indices(model)
    if isempty(available_slots)
        return 0  # No slots available - would need to expand arrays
    end
    
    # 4. Bank must have positive equity to provide loans
    if model.bank.E_k <= 0
        return 0
    end
    
    # Calculate expected number of new firms (Poisson distribution)
    # Higher unemployment and profitability = more entry
    profitability_factor = 1.0 + max(0, avg_profit / max(1, abs(avg_stats["K"])))  # Scale by capital
    unemployment_factor = min(2.0, unemployment_rate / entry_tracker.min_unemployment)  # Cap at 2x
    
    expected_new = entry_tracker.entry_rate * active_count * profitability_factor * unemployment_factor
    expected_new = max(0.1, expected_new)  # At least some chance
    
    n_new = rand(Poisson(expected_new))
    
    # Cap at available slots
    n_new = min(n_new, length(available_slots))
    
    # Spawn the firms
    spawned = 0
    for _ in 1:n_new
        slot = find_inactive_slot(model, health_tracker)
        if slot === nothing
            break
        end
        
        if spawn_firm!(model, slot, entry_tracker, health_tracker, avg_stats, period)
            spawned += 1
        end
    end
    
    return spawned
end

"""
    get_entry_tracker_stats(tracker::FirmEntryTracker) -> Dict

Get summary statistics from the entry tracker.
"""
function get_entry_tracker_stats(tracker::FirmEntryTracker)
    total_entries = tracker.new_firms_spawned
    
    if total_entries == 0
        return Dict(
            "total_entries" => 0,
            "total_startup_capital" => 0.0,
            "total_startup_loans" => 0.0,
            "avg_startup_capital" => 0.0,
            "entry_events" => tracker.entry_events
        )
    end
    
    total_capital = sum(e["startup_capital"] for e in tracker.entry_events)
    total_loans = sum(e["startup_loan"] for e in tracker.entry_events)
    
    return Dict(
        "total_entries" => total_entries,
        "total_startup_capital" => total_capital,
        "total_startup_loans" => total_loans,
        "avg_startup_capital" => total_capital / total_entries,
        "entry_events" => tracker.entry_events
    )
end


#=============================================================================
  COMBINED CREATIVE DESTRUCTION (Exit + Entry)
=============================================================================#

"""
    CreativeDestructionTracker

Combined tracker for both firm exit and entry.
"""
mutable struct CreativeDestructionTracker
    health_tracker::FirmHealthTracker
    entry_tracker::FirmEntryTracker
    
    function CreativeDestructionTracker(num_firms::Int;
        bankruptcy_threshold::Int=4,
        entry_rate::Float64=0.02,
        min_unemployment::Float64=0.02,
        startup_capital_ratio::Float64=0.5,
        startup_loan_ratio::Float64=0.6,
        min_profitability::Float64=0.0
    )
        new(
            FirmHealthTracker(num_firms; threshold=bankruptcy_threshold),
            FirmEntryTracker(
                entry_rate=entry_rate,
                min_unemployment=min_unemployment,
                startup_capital_ratio=startup_capital_ratio,
                startup_loan_ratio=startup_loan_ratio,
                min_profitability=min_profitability
            )
        )
    end
end

"""
    process_creative_destruction!(model, tracker::CreativeDestructionTracker, period::Int) -> (Int, Int)

Process both firm exits and entries for the period.
Returns (exits, entries) counts.
"""
function process_creative_destruction!(model, tracker::CreativeDestructionTracker, period::Int)
    # First process exits (bankruptcy)
    exits = process_bankruptcies!(model, tracker.health_tracker, period)
    
    # Then process entries (new firms)
    entries = maybe_spawn_firms!(model, tracker.entry_tracker, tracker.health_tracker, period)
    
    return (exits, entries)
end

"""
    get_creative_destruction_stats(tracker::CreativeDestructionTracker) -> Dict

Get combined statistics for exits and entries.
"""
function get_creative_destruction_stats(tracker::CreativeDestructionTracker)
    exit_stats = get_tracker_stats(tracker.health_tracker)
    entry_stats = get_entry_tracker_stats(tracker.entry_tracker)
    
    return Dict(
        # Exit stats
        "total_exits" => exit_stats["total_exits"],
        "currently_dead" => exit_stats["currently_dead"],
        "total_workers_laid_off" => exit_stats["total_workers_laid_off"],
        "total_loans_written_off" => exit_stats["total_loans_written_off"],
        "avg_periods_insolvent" => exit_stats["avg_periods_insolvent"],
        "exit_events" => exit_stats["exit_events"],
        # Entry stats
        "total_entries" => entry_stats["total_entries"],
        "total_startup_capital" => entry_stats["total_startup_capital"],
        "total_startup_loans" => entry_stats["total_startup_loans"],
        "avg_startup_capital" => entry_stats["avg_startup_capital"],
        "entry_events" => entry_stats["entry_events"],
        # Net change (cumulative exits vs entries, not current dead slots)
        "net_firm_change" => entry_stats["total_entries"] - exit_stats["total_exits"]
    )
end


#=============================================================================
  TEST FUNCTIONS
=============================================================================#

"""
    run_with_firm_exit(; periods=100, threshold=4, verbose=true)

Run a simulation with firm exit enabled (Phase 1 only).
"""
function run_with_firm_exit(; 
    periods::Int=100, 
    threshold::Int=4,
    verbose::Bool=true
)
    model = BeforeIT.Model(
        BeforeIT.AUSTRIA2010Q1.parameters,
        BeforeIT.AUSTRIA2010Q1.initial_conditions
    )
    
    num_firms = length(model.firms.D_i)
    tracker = FirmHealthTracker(num_firms; threshold=threshold)
    
    if verbose
        println("Starting simulation with firm exit enabled")
        println("  Periods: $periods")
        println("  Bankruptcy threshold: $threshold quarters")
        println("  Initial firms: $num_firms")
        println()
    end
    
    history = Dict[]
    
    for t in 1:periods
        exits = process_bankruptcies!(model, tracker, t)
        BeforeIT.step!(model)
        
        if t % 4 == 0
            active_firms = get_active_firm_count(model)
            employed = sum(model.firms.N_i)
            labor_force = model.prop.H_act - model.prop.I - 1
            unemployment = max(0, labor_force - employed) / labor_force
            
            gdp_history = model.data.real_gdp
            gdp = length(gdp_history) > 0 ? gdp_history[end] : 0.0
            
            snapshot = Dict(
                "period" => t,
                "active_firms" => active_firms,
                "total_exits" => length(tracker.exited_firms),
                "exits_this_quarter" => exits,
                "employment" => employed,
                "unemployment_rate" => unemployment,
                "gdp" => gdp,
                "bank_equity" => model.bank.E_k
            )
            push!(history, snapshot)
            
            if verbose && (exits > 0 || t % 20 == 0)
                println("Period $t: $(active_firms) firms, $(round(unemployment*100, digits=1))% unemployment, $exits exits")
            end
        end
    end
    
    final_stats = get_tracker_stats(tracker)
    
    if verbose
        println()
        println("=== SIMULATION COMPLETE ===")
        println("Final active firms: $(get_active_firm_count(model)) / $num_firms")
        println("Total firm exits: $(final_stats["total_exits"])")
        println("Total workers laid off: $(final_stats["total_workers_laid_off"])")
    end
    
    return (
        model = model,
        tracker = tracker,
        history = history,
        stats = final_stats
    )
end

"""
    run_with_creative_destruction(; periods=100, threshold=4, entry_rate=0.02, verbose=true)

Run a simulation with both firm exit AND entry enabled (Phase 1 + 2).
"""
function run_with_creative_destruction(;
    periods::Int=100,
    bankruptcy_threshold::Int=4,
    entry_rate::Float64=0.02,
    min_unemployment::Float64=0.02,
    startup_capital_ratio::Float64=0.5,
    verbose::Bool=true
)
    model = BeforeIT.Model(
        BeforeIT.AUSTRIA2010Q1.parameters,
        BeforeIT.AUSTRIA2010Q1.initial_conditions
    )
    
    num_firms = length(model.firms.D_i)
    tracker = CreativeDestructionTracker(
        num_firms;
        bankruptcy_threshold=bankruptcy_threshold,
        entry_rate=entry_rate,
        min_unemployment=min_unemployment,
        startup_capital_ratio=startup_capital_ratio
    )
    
    if verbose
        println("Starting simulation with creative destruction (exit + entry)")
        println("  Periods: $periods")
        println("  Bankruptcy threshold: $bankruptcy_threshold quarters")
        println("  Entry rate: $(entry_rate*100)% of active firms per period")
        println("  Min unemployment for entry: $(min_unemployment*100)%")
        println("  Initial firms: $num_firms")
        println()
    end
    
    history = Dict[]
    
    for t in 1:periods
        # Process both exits and entries
        exits, entries = process_creative_destruction!(model, tracker, t)
        
        # Standard BeforeIT step
        BeforeIT.step!(model)
        
        if t % 4 == 0
            active_firms = get_active_firm_count(model)
            employed = sum(model.firms.N_i)
            labor_force = model.prop.H_act - model.prop.I - 1
            unemployment = max(0, labor_force - employed) / labor_force
            
            gdp_history = model.data.real_gdp
            gdp = length(gdp_history) > 0 ? gdp_history[end] : 0.0
            
            snapshot = Dict(
                "period" => t,
                "active_firms" => active_firms,
                "total_exits" => length(tracker.health_tracker.exited_firms),
                "total_entries" => tracker.entry_tracker.new_firms_spawned,
                "exits_this_period" => exits,
                "entries_this_period" => entries,
                "employment" => employed,
                "unemployment_rate" => unemployment,
                "gdp" => gdp,
                "bank_equity" => model.bank.E_k
            )
            push!(history, snapshot)
            
            if verbose && (exits > 0 || entries > 0 || t % 20 == 0)
                net = entries - exits
                net_str = net >= 0 ? "+$net" : "$net"
                println("Period $t: $(active_firms) firms ($net_str), $(round(unemployment*100, digits=1))% unemployment")
            end
        end
    end
    
    final_stats = get_creative_destruction_stats(tracker)
    
    if verbose
        println()
        println("=== SIMULATION COMPLETE ===")
        println("Final active firms: $(get_active_firm_count(model)) / $num_firms")
        println("Total exits: $(final_stats["total_exits"])")
        println("Total entries: $(final_stats["total_entries"])")
        println("Net change: $(final_stats["net_firm_change"])")
        println("Workers laid off: $(final_stats["total_workers_laid_off"])")
        println("Startup capital deployed: $(round(final_stats["total_startup_capital"], digits=0))")
    end
    
    return (
        model = model,
        tracker = tracker,
        history = history,
        stats = final_stats
    )
end

"""
    diagnose_firm_health(model) -> Dict

Get diagnostic information about firm financial health.
"""
function diagnose_firm_health(model)
    num_firms = length(model.firms.D_i)
    
    negative_deposits = sum(model.firms.D_i .< 0)
    negative_equity = sum(model.firms.E_i .< 0)
    insolvent = sum((model.firms.D_i .< 0) .& (model.firms.E_i .< 0))
    
    return Dict(
        "num_firms" => num_firms,
        "negative_deposits" => negative_deposits,
        "negative_equity" => negative_equity,
        "insolvent" => insolvent,
        "min_deposits" => minimum(model.firms.D_i),
        "min_equity" => minimum(model.firms.E_i),
        "avg_deposits" => mean(model.firms.D_i),
        "avg_equity" => mean(model.firms.E_i)
    )
end

"""
    stress_test_firms!(model, n_firms::Int, severity::Float64=0.5)

Artificially stress N firms by depleting their deposits and equity.
"""
function stress_test_firms!(model, n_firms::Int; severity::Float64=0.5)
    num_firms = length(model.firms.D_i)
    stressed_indices = rand(1:num_firms, min(n_firms, num_firms))
    
    for i in stressed_indices
        model.firms.D_i[i] = -abs(model.firms.D_i[i]) * severity
        model.firms.E_i[i] = -abs(model.firms.E_i[i]) * severity
    end
    
    return stressed_indices
end

"""
    run_stress_test_with_entry(; periods=100, stress_period=20, n_stressed=10, threshold=4, entry_rate=0.05, verbose=true)

Run stress test with both exit and entry - tests that new firms fill the gaps.
"""
function run_stress_test_with_entry(;
    periods::Int=100,
    stress_period::Int=20,
    n_stressed::Int=10,
    threshold::Int=4,
    entry_rate::Float64=0.05,  # Higher entry rate to fill gaps
    verbose::Bool=true
)
    model = BeforeIT.Model(
        BeforeIT.AUSTRIA2010Q1.parameters,
        BeforeIT.AUSTRIA2010Q1.initial_conditions
    )
    
    num_firms = length(model.firms.D_i)
    tracker = CreativeDestructionTracker(
        num_firms;
        bankruptcy_threshold=threshold,
        entry_rate=entry_rate,
        min_unemployment=0.01  # Lower threshold to allow more entry
    )
    
    max_stress = Int(floor(num_firms * 0.10))
    actual_stressed = min(n_stressed, max_stress)
    
    if verbose
        println("=== STRESS TEST WITH ENTRY ===")
        println("  Stress at period: $stress_period")
        println("  Firms to stress: $actual_stressed")
        println("  Threshold: $threshold periods")
        println("  Entry rate: $(entry_rate*100)%")
        println()
    end
    
    stressed_firms = Int[]
    history = Dict[]
    
    for t in 1:periods
        # Apply stress
        if t == stress_period
            stressed_firms = stress_test_firms!(model, actual_stressed; severity=1.0)
            if verbose
                println("Period $t: Stressed $(length(unique(stressed_firms))) firms")
            end
        end
        
        # Keep stressed firms stressed until they exit
        if t > stress_period && t <= stress_period + threshold + 2
            for i in unique(stressed_firms)
                if !(i in tracker.health_tracker.exited_firms) && is_firm_active(model, i)
                    model.firms.D_i[i] = min(model.firms.D_i[i], -1000.0)
                    model.firms.E_i[i] = min(model.firms.E_i[i], -1000.0)
                end
            end
        end
        
        # Process creative destruction
        exits, entries = process_creative_destruction!(model, tracker, t)
        
        try
            BeforeIT.step!(model)
        catch e
            if verbose
                println("Period $t: BeforeIT error: $e")
            end
            break
        end
        
        if t % 4 == 0 || exits > 0 || entries > 0
            active = get_active_firm_count(model)
            total_exits = length(tracker.health_tracker.exited_firms)
            total_entries = tracker.entry_tracker.new_firms_spawned
            
            push!(history, Dict(
                "period" => t,
                "active_firms" => active,
                "total_exits" => total_exits,
                "total_entries" => total_entries,
                "exits_this_period" => exits,
                "entries_this_period" => entries
            ))
            
            if verbose && (exits > 0 || entries > 0)
                println("Period $t: $exits exits, $entries entries → $active active firms")
            end
        end
    end
    
    final_stats = get_creative_destruction_stats(tracker)
    
    if verbose
        println()
        println("=== STRESS TEST COMPLETE ===")
        println("Initial firms: $num_firms")
        println("Final active: $(get_active_firm_count(model))")
        println("Total exits: $(final_stats["total_exits"])")
        println("Total entries: $(final_stats["total_entries"])")
        println("Net change: $(final_stats["net_firm_change"])")
        
        if final_stats["total_exits"] > 0 && final_stats["total_entries"] > 0
            println("✓ Both exit AND entry mechanisms working!")
        elseif final_stats["total_exits"] > 0
            println("✓ Exit working, entry may need different conditions")
        else
            println("⚠ Check mechanisms")
        end
    end
    
    return (
        model = model,
        tracker = tracker,
        stats = final_stats,
        history = history,
        stressed_firms = unique(stressed_firms)
    )
end


#=============================================================================
  PHASE 3: PRODUCTIVITY DYNAMICS (Basic)
=============================================================================#

"""
    ProductivityDynamics

Manages productivity evolution over time through:
1. Gradual improvement - all firms get slightly more productive (tech diffusion)
2. Random shocks - some firms get lucky breakthroughs

Note: AI revolution features (ai_enabled, ai_start_period, etc.) are Phase 5.
This implementation focuses on basic productivity dynamics only.

Fields:
- `base_growth_rate`: Annual productivity growth (e.g., 0.02 = 2%)
- `shock_probability`: Chance of random productivity shock per firm per period
- `shock_magnitude`: (min, max) multiplier for shocks (e.g., (0.95, 1.15))
- `initial_productivity`: Records initial productivity for tracking growth
- `productivity_history`: Tracks average productivity over time
"""
mutable struct ProductivityDynamics
    base_growth_rate::Float64       # Annual productivity growth (e.g., 0.02 = 2%)
    shock_probability::Float64      # Chance of shock per firm per period
    shock_magnitude_min::Float64    # Minimum shock multiplier
    shock_magnitude_max::Float64    # Maximum shock multiplier
    initial_productivity::Vector{Float64}  # Starting productivity by firm
    productivity_history::Vector{Float64}  # Average productivity each period
    shock_events::Vector{Dict}      # Record of shocks applied
    total_shocks::Int               # Count of shocks applied
    
    function ProductivityDynamics(;
        base_growth_rate::Float64=0.02,    # 2% annual growth
        shock_probability::Float64=0.02,   # 2% chance per firm per period
        shock_magnitude_min::Float64=0.90, # -10% worst case
        shock_magnitude_max::Float64=1.15  # +15% best case
    )
        new(
            base_growth_rate,
            shock_probability,
            shock_magnitude_min,
            shock_magnitude_max,
            Float64[],    # initialized when first run
            Float64[],
            Dict[],
            0
        )
    end
end

"""
    initialize_productivity_tracking!(dynamics::ProductivityDynamics, model)

Initialize productivity tracking with current firm productivities.
Should be called once at the start of simulation.
"""
function initialize_productivity_tracking!(dynamics::ProductivityDynamics, model)
    # Store initial productivity for each firm
    dynamics.initial_productivity = copy(model.firms.alpha_bar_i)
    
    # Record initial average
    active = get_active_firm_indices(model)
    if !isempty(active)
        avg_prod = safe_mean(model.firms.alpha_bar_i[active])
        push!(dynamics.productivity_history, avg_prod)
    end
end

"""
    update_productivity!(model, dynamics::ProductivityDynamics, period::Int)

Update firm productivities for the period:
1. Apply base growth (all firms)
2. Apply random shocks (some firms)

Returns (num_shocks, avg_productivity).
"""
function update_productivity!(model, dynamics::ProductivityDynamics, period::Int)
    # Initialize tracking if this is the first call
    if isempty(dynamics.initial_productivity)
        initialize_productivity_tracking!(dynamics, model)
    end
    
    num_firms = length(model.firms.alpha_bar_i)
    active_indices = get_active_firm_indices(model)
    
    if isempty(active_indices)
        return (0, 0.0)
    end
    
    # 1. Base productivity growth (convert annual to quarterly)
    # If annual growth is g, quarterly growth factor is (1+g)^0.25
    quarterly_growth = (1 + dynamics.base_growth_rate)^0.25 - 1
    
    for i in active_indices
        model.firms.alpha_bar_i[i] *= (1 + quarterly_growth)
    end
    
    # 2. Random productivity shocks
    shocks_this_period = 0
    
    for i in active_indices
        if rand() < dynamics.shock_probability
            # Sample shock multiplier uniformly from [min, max]
            shock = dynamics.shock_magnitude_min + 
                    rand() * (dynamics.shock_magnitude_max - dynamics.shock_magnitude_min)
            
            old_productivity = model.firms.alpha_bar_i[i]
            new_productivity = old_productivity * shock
            model.firms.alpha_bar_i[i] = new_productivity
            
            # Record shock event
            shock_event = Dict(
                "period" => period,
                "firm_idx" => i,
                "shock_multiplier" => shock,
                "old_productivity" => old_productivity,
                "new_productivity" => new_productivity
            )
            push!(dynamics.shock_events, shock_event)
            shocks_this_period += 1
        end
    end
    
    dynamics.total_shocks += shocks_this_period
    
    # Record average productivity
    avg_prod = safe_mean(model.firms.alpha_bar_i[active_indices])
    push!(dynamics.productivity_history, avg_prod)
    
    return (shocks_this_period, avg_prod)
end

"""
    get_productivity_stats(dynamics::ProductivityDynamics, model) -> Dict

Get summary statistics for productivity dynamics.
"""
function get_productivity_stats(dynamics::ProductivityDynamics, model)
    active = get_active_firm_indices(model)
    
    if isempty(active) || isempty(dynamics.initial_productivity)
        return Dict(
            "current_avg_productivity" => 0.0,
            "initial_avg_productivity" => 0.0,
            "productivity_growth_pct" => 0.0,
            "total_shocks" => dynamics.total_shocks,
            "periods_tracked" => length(dynamics.productivity_history),
            "shock_events" => dynamics.shock_events
        )
    end
    
    # Filter to active firms that existed initially
    initial_active = [i for i in active if i <= length(dynamics.initial_productivity)]
    
    if isempty(initial_active)
        current_avg = safe_mean(model.firms.alpha_bar_i[active])
        initial_avg = safe_mean(dynamics.initial_productivity)
    else
        current_avg = safe_mean(model.firms.alpha_bar_i[initial_active])
        initial_avg = safe_mean(dynamics.initial_productivity[initial_active])
    end
    
    growth_pct = initial_avg > 0 ? (current_avg / initial_avg - 1) * 100 : 0.0
    
    # Calculate productivity dispersion (coefficient of variation)
    current_productivities = model.firms.alpha_bar_i[active]
    cv = length(current_productivities) > 1 ? 
         std(current_productivities) / mean(current_productivities) : 0.0
    
    return Dict(
        "current_avg_productivity" => current_avg,
        "initial_avg_productivity" => initial_avg,
        "productivity_growth_pct" => growth_pct,
        "productivity_dispersion" => cv,
        "total_shocks" => dynamics.total_shocks,
        "periods_tracked" => length(dynamics.productivity_history),
        "productivity_history" => dynamics.productivity_history,
        "shock_events" => dynamics.shock_events[max(1, end-20):end]  # Last 20 shocks
    )
end

"""
    get_productivity_growth_rate(dynamics::ProductivityDynamics) -> Float64

Calculate the actual productivity growth rate from history.
Returns quarterly growth rate.
"""
function get_productivity_growth_rate(dynamics::ProductivityDynamics)
    if length(dynamics.productivity_history) < 2
        return 0.0
    end
    
    first_val = dynamics.productivity_history[1]
    last_val = dynamics.productivity_history[end]
    n_periods = length(dynamics.productivity_history) - 1
    
    if first_val <= 0 || n_periods <= 0
        return 0.0
    end
    
    # Calculate compound growth rate
    total_growth = last_val / first_val
    quarterly_rate = total_growth^(1/n_periods) - 1
    
    return quarterly_rate
end


#=============================================================================
  EXTENDED CREATIVE DESTRUCTION WITH PRODUCTIVITY
=============================================================================#

"""
    CreativeDestructionWithProductivity

Extended tracker that combines firm exit, entry, AND productivity dynamics.
"""
mutable struct CreativeDestructionWithProductivity
    health_tracker::FirmHealthTracker
    entry_tracker::FirmEntryTracker
    productivity::ProductivityDynamics
    
    function CreativeDestructionWithProductivity(num_firms::Int;
        # Firm exit parameters
        bankruptcy_threshold::Int=4,
        # Firm entry parameters
        entry_rate::Float64=0.02,
        min_unemployment::Float64=0.02,
        startup_capital_ratio::Float64=0.5,
        startup_loan_ratio::Float64=0.6,
        min_profitability::Float64=0.0,
        # Productivity parameters
        productivity_growth::Float64=0.02,
        shock_probability::Float64=0.02,
        shock_magnitude_min::Float64=0.90,
        shock_magnitude_max::Float64=1.15
    )
        new(
            FirmHealthTracker(num_firms; threshold=bankruptcy_threshold),
            FirmEntryTracker(
                entry_rate=entry_rate,
                min_unemployment=min_unemployment,
                startup_capital_ratio=startup_capital_ratio,
                startup_loan_ratio=startup_loan_ratio,
                min_profitability=min_profitability
            ),
            ProductivityDynamics(
                base_growth_rate=productivity_growth,
                shock_probability=shock_probability,
                shock_magnitude_min=shock_magnitude_min,
                shock_magnitude_max=shock_magnitude_max
            )
        )
    end
end

"""
    process_creative_destruction_with_productivity!(model, tracker::CreativeDestructionWithProductivity, period::Int)

Process firm exits, entries, AND productivity updates for the period.
Returns (exits, entries, shocks, avg_productivity).
"""
function process_creative_destruction_with_productivity!(
    model, 
    tracker::CreativeDestructionWithProductivity, 
    period::Int
)
    # 1. Update productivity FIRST (before bankruptcy checks)
    # Higher productivity helps firms survive, lower productivity hurts them
    shocks, avg_prod = update_productivity!(model, tracker.productivity, period)
    
    # 2. Process exits (bankruptcy)
    exits = process_bankruptcies!(model, tracker.health_tracker, period)
    
    # 3. Process entries (new firms)
    # New firms inherit average productivity from compute_average_firm_stats
    entries = maybe_spawn_firms!(model, tracker.entry_tracker, tracker.health_tracker, period)
    
    return (exits, entries, shocks, avg_prod)
end

"""
    get_full_creative_destruction_stats(tracker::CreativeDestructionWithProductivity, model) -> Dict

Get combined statistics for exits, entries, and productivity.
"""
function get_full_creative_destruction_stats(tracker::CreativeDestructionWithProductivity, model)
    exit_stats = get_tracker_stats(tracker.health_tracker)
    entry_stats = get_entry_tracker_stats(tracker.entry_tracker)
    productivity_stats = get_productivity_stats(tracker.productivity, model)
    
    return Dict(
        # Exit stats
        "total_exits" => exit_stats["total_exits"],
        "currently_dead" => exit_stats["currently_dead"],
        "total_workers_laid_off" => exit_stats["total_workers_laid_off"],
        "total_loans_written_off" => exit_stats["total_loans_written_off"],
        "avg_periods_insolvent" => exit_stats["avg_periods_insolvent"],
        # Entry stats
        "total_entries" => entry_stats["total_entries"],
        "total_startup_capital" => entry_stats["total_startup_capital"],
        "total_startup_loans" => entry_stats["total_startup_loans"],
        "avg_startup_capital" => entry_stats["avg_startup_capital"],
        # Net change
        "net_firm_change" => entry_stats["total_entries"] - exit_stats["total_exits"],
        # Productivity stats
        "current_avg_productivity" => productivity_stats["current_avg_productivity"],
        "initial_avg_productivity" => productivity_stats["initial_avg_productivity"],
        "productivity_growth_pct" => productivity_stats["productivity_growth_pct"],
        "productivity_dispersion" => productivity_stats["productivity_dispersion"],
        "total_shocks" => productivity_stats["total_shocks"],
        "productivity_history" => productivity_stats["productivity_history"]
    )
end


#=============================================================================
  PHASE 5: AI REVOLUTION
=============================================================================#

"""
    AIRevolutionTracker

Manages AI adoption across firms and its effects on productivity and labor.

The AI Revolution models a transformative technology that:
1. Dramatically increases firm productivity (3-5x or more)
2. Dramatically reduces labor requirements (70-80% fewer workers)
3. Spreads gradually across the economy
4. Creates massive structural unemployment during transition

Fields:
- `ai_enabled`: Whether AI features are active
- `ai_start_period`: Period when AI becomes available
- `ai_adoption_rate`: Fraction of non-AI firms that adopt per period
- `ai_productivity_boost`: Multiplier for AI firms (e.g., 4.0 = 4x productivity)
- `ai_labor_reduction`: Fraction of labor needs eliminated (e.g., 0.75 = 75% fewer workers)
- `has_ai`: Vector tracking which firms have adopted AI
- `adoption_events`: Records of each AI adoption
- `total_adoptions`: Count of firms that have adopted AI
"""
mutable struct AIRevolutionTracker
    ai_enabled::Bool
    ai_start_period::Int
    ai_adoption_rate::Float64       # Fraction of non-AI firms that adopt per period
    ai_productivity_boost::Float64  # Multiplier for productivity (e.g., 4.0 = 4x)
    ai_labor_reduction::Float64     # Fraction of labor needs eliminated (e.g., 0.75)
    has_ai::Vector{Bool}            # Which firms have AI
    adoption_events::Vector{Dict}   # Records of adoptions
    total_adoptions::Int
    
    function AIRevolutionTracker(num_firms::Int;
        ai_enabled::Bool=true,
        ai_start_period::Int=40,           # Default: AI starts at year 10
        ai_adoption_rate::Float64=0.05,    # 5% of non-AI firms adopt per period
        ai_productivity_boost::Float64=4.0, # 4x productivity
        ai_labor_reduction::Float64=0.75    # 75% fewer workers needed
    )
        new(
            ai_enabled,
            ai_start_period,
            ai_adoption_rate,
            ai_productivity_boost,
            ai_labor_reduction,
            fill(false, num_firms),
            Dict[],
            0
        )
    end
end

"""
    apply_ai_adoption!(model, ai_tracker::AIRevolutionTracker, period::Int)

Apply AI adoption for the current period.
Returns (num_adoptions, num_ai_firms, avg_ai_productivity).

Each period after AI becomes available:
1. Some fraction of non-AI firms adopt AI
2. Newly AI-enabled firms get massive productivity boost
3. AI firms have reduced labor demand (handled in labor market)
"""
function apply_ai_adoption!(model, ai_tracker::AIRevolutionTracker, period::Int)
    if !ai_tracker.ai_enabled || period < ai_tracker.ai_start_period
        # Return current state (0 new adoptions)
        num_ai = sum(ai_tracker.has_ai)
        return (0, num_ai, 0.0)
    end
    
    num_firms = length(model.firms.K_i)
    active_indices = get_active_firm_indices(model)
    
    if isempty(active_indices)
        return (0, 0, 0.0)
    end
    
    # Ensure has_ai vector is right size
    while length(ai_tracker.has_ai) < num_firms
        push!(ai_tracker.has_ai, false)
    end
    
    # Find non-AI active firms
    non_ai_firms = [i for i in active_indices if !ai_tracker.has_ai[i]]
    
    if isempty(non_ai_firms)
        # All active firms already have AI
        num_ai = sum(ai_tracker.has_ai[i] for i in active_indices)
        ai_productivities = [model.firms.alpha_bar_i[i] for i in active_indices if ai_tracker.has_ai[i]]
        avg_ai_prod = isempty(ai_productivities) ? 0.0 : mean(ai_productivities)
        return (0, num_ai, avg_ai_prod)
    end
    
    # Determine number of new adoptions
    # Use adoption rate applied to non-AI firms
    expected_adoptions = ai_tracker.ai_adoption_rate * length(non_ai_firms)
    n_adopt = rand(Poisson(max(0.1, expected_adoptions)))
    n_adopt = min(n_adopt, length(non_ai_firms))
    
    # Select firms to adopt (random selection, could be biased to larger/more profitable firms)
    adopters = if n_adopt > 0
        # Bias toward more profitable firms (they can afford AI investment)
        profits = [max(0.0, model.firms.Pi_i[i]) + 1.0 for i in non_ai_firms]
        weights = profits ./ sum(profits)
        
        # Weighted sampling without replacement
        selected = Int[]
        remaining = copy(non_ai_firms)
        remaining_weights = copy(weights)
        
        for _ in 1:n_adopt
            if isempty(remaining)
                break
            end
            # Normalize weights
            remaining_weights ./= sum(remaining_weights)
            # Select based on weights
            r = rand()
            cumsum = 0.0
            idx = 1
            for (j, w) in enumerate(remaining_weights)
                cumsum += w
                if r <= cumsum
                    idx = j
                    break
                end
            end
            push!(selected, remaining[idx])
            deleteat!(remaining, idx)
            deleteat!(remaining_weights, idx)
        end
        selected
    else
        Int[]
    end
    
    # Apply AI to selected firms
    adoptions_this_period = 0
    for i in adopters
        if !ai_tracker.has_ai[i] && is_firm_active(model, i)
            # Mark as AI-enabled
            ai_tracker.has_ai[i] = true
            
            # Record pre-adoption state
            old_productivity = model.firms.alpha_bar_i[i]
            old_employment = model.firms.N_i[i]
            
            # Apply productivity boost
            model.firms.alpha_bar_i[i] *= ai_tracker.ai_productivity_boost
            
            # Reduce desired employment (AI replaces workers)
            # The firm's labor demand will be recalculated, but we can reduce N_d_i
            new_desired_N = max(1, Int(round(old_employment * (1 - ai_tracker.ai_labor_reduction))))
            model.firms.N_d_i[i] = new_desired_N
            
            # Record adoption event
            adoption_event = Dict(
                "period" => period,
                "firm_idx" => i,
                "old_productivity" => old_productivity,
                "new_productivity" => model.firms.alpha_bar_i[i],
                "old_employment" => old_employment,
                "new_desired_employment" => new_desired_N,
                "workers_displaced" => old_employment - new_desired_N
            )
            push!(ai_tracker.adoption_events, adoption_event)
            adoptions_this_period += 1
            ai_tracker.total_adoptions += 1
        end
    end
    
    # Calculate stats
    num_ai = sum(ai_tracker.has_ai[i] for i in active_indices)
    ai_firms = [i for i in active_indices if ai_tracker.has_ai[i]]
    avg_ai_prod = isempty(ai_firms) ? 0.0 : mean(model.firms.alpha_bar_i[ai_firms])
    
    return (adoptions_this_period, num_ai, avg_ai_prod)
end

"""
    get_ai_stats(ai_tracker::AIRevolutionTracker, model) -> Dict

Get summary statistics for AI adoption.
"""
function get_ai_stats(ai_tracker::AIRevolutionTracker, model)
    active = get_active_firm_indices(model)
    
    if isempty(active)
        return Dict(
            "ai_enabled" => ai_tracker.ai_enabled,
            "ai_start_period" => ai_tracker.ai_start_period,
            "total_adoptions" => ai_tracker.total_adoptions,
            "ai_firms_count" => 0,
            "non_ai_firms_count" => 0,
            "ai_adoption_pct" => 0.0,
            "total_workers_displaced" => 0,
            "avg_ai_productivity" => 0.0,
            "avg_non_ai_productivity" => 0.0,
            "productivity_gap" => 0.0,
            "adoption_events" => ai_tracker.adoption_events[max(1, end-10):end]
        )
    end
    
    ai_firms = [i for i in active if ai_tracker.has_ai[i]]
    non_ai_firms = [i for i in active if !ai_tracker.has_ai[i]]
    
    ai_count = length(ai_firms)
    non_ai_count = length(non_ai_firms)
    total_count = ai_count + non_ai_count
    
    ai_adoption_pct = total_count > 0 ? ai_count / total_count * 100 : 0.0
    
    avg_ai_prod = isempty(ai_firms) ? 0.0 : mean(model.firms.alpha_bar_i[ai_firms])
    avg_non_ai_prod = isempty(non_ai_firms) ? 0.0 : mean(model.firms.alpha_bar_i[non_ai_firms])
    
    productivity_gap = avg_non_ai_prod > 0 ? avg_ai_prod / avg_non_ai_prod : 0.0
    
    # Calculate total workers displaced
    total_displaced = sum(
        get(e, "workers_displaced", 0) 
        for e in ai_tracker.adoption_events
    )
    
    return Dict(
        "ai_enabled" => ai_tracker.ai_enabled,
        "ai_start_period" => ai_tracker.ai_start_period,
        "total_adoptions" => ai_tracker.total_adoptions,
        "ai_firms_count" => ai_count,
        "non_ai_firms_count" => non_ai_count,
        "ai_adoption_pct" => ai_adoption_pct,
        "total_workers_displaced" => total_displaced,
        "avg_ai_productivity" => avg_ai_prod,
        "avg_non_ai_productivity" => avg_non_ai_prod,
        "productivity_gap" => productivity_gap,
        "adoption_events" => ai_tracker.adoption_events[max(1, end-10):end]
    )
end


#=============================================================================
  FULL CREATIVE DESTRUCTION WITH AI REVOLUTION
=============================================================================#

"""
    CreativeDestructionWithAI

Complete tracker combining firm exit, entry, productivity dynamics, AND AI revolution.
This is the full Phase 5 implementation.
"""
mutable struct CreativeDestructionWithAI
    health_tracker::FirmHealthTracker
    entry_tracker::FirmEntryTracker
    productivity::ProductivityDynamics
    ai_tracker::AIRevolutionTracker
    
    function CreativeDestructionWithAI(num_firms::Int;
        # Firm exit parameters
        bankruptcy_threshold::Int=4,
        # Firm entry parameters
        entry_rate::Float64=0.02,
        min_unemployment::Float64=0.02,
        startup_capital_ratio::Float64=0.5,
        startup_loan_ratio::Float64=0.6,
        min_profitability::Float64=0.0,
        # Productivity parameters
        productivity_growth::Float64=0.02,
        shock_probability::Float64=0.02,
        shock_magnitude_min::Float64=0.90,
        shock_magnitude_max::Float64=1.15,
        # AI Revolution parameters
        ai_enabled::Bool=true,
        ai_start_period::Int=40,
        ai_adoption_rate::Float64=0.05,
        ai_productivity_boost::Float64=4.0,
        ai_labor_reduction::Float64=0.75
    )
        new(
            FirmHealthTracker(num_firms; threshold=bankruptcy_threshold),
            FirmEntryTracker(
                entry_rate=entry_rate,
                min_unemployment=min_unemployment,
                startup_capital_ratio=startup_capital_ratio,
                startup_loan_ratio=startup_loan_ratio,
                min_profitability=min_profitability
            ),
            ProductivityDynamics(
                base_growth_rate=productivity_growth,
                shock_probability=shock_probability,
                shock_magnitude_min=shock_magnitude_min,
                shock_magnitude_max=shock_magnitude_max
            ),
            AIRevolutionTracker(
                num_firms;
                ai_enabled=ai_enabled,
                ai_start_period=ai_start_period,
                ai_adoption_rate=ai_adoption_rate,
                ai_productivity_boost=ai_productivity_boost,
                ai_labor_reduction=ai_labor_reduction
            )
        )
    end
end

"""
    process_creative_destruction_with_ai!(model, tracker::CreativeDestructionWithAI, period::Int)

Process firm exits, entries, productivity updates, AND AI adoption.
Returns (exits, entries, shocks, avg_productivity, ai_adoptions, ai_firm_count).
"""
function process_creative_destruction_with_ai!(
    model, 
    tracker::CreativeDestructionWithAI, 
    period::Int
)
    # 1. Update base productivity FIRST
    shocks, avg_prod = update_productivity!(model, tracker.productivity, period)
    
    # 2. Apply AI adoption (after base productivity, so AI boost stacks)
    ai_adoptions, ai_firm_count, avg_ai_prod = apply_ai_adoption!(
        model, tracker.ai_tracker, period
    )
    
    # 3. Process exits (bankruptcy) - AI firms less likely to fail
    exits = process_bankruptcies!(model, tracker.health_tracker, period)
    
    # 4. Process entries (new firms)
    # New firms can be AI-native if we're in AI era
    entries = maybe_spawn_firms!(model, tracker.entry_tracker, tracker.health_tracker, period)
    
    # 5. Make new firms AI-native if we're past AI start period
    if tracker.ai_tracker.ai_enabled && period >= tracker.ai_tracker.ai_start_period
        # New firms are AI-native (they wouldn't start without AI at this point)
        recent_entries = tracker.entry_tracker.entry_events
        for event in recent_entries
            if event["period"] == period
                firm_idx = event["firm_idx"]
                if !tracker.ai_tracker.has_ai[firm_idx]
                    # Make new firm AI-native
                    tracker.ai_tracker.has_ai[firm_idx] = true
                    model.firms.alpha_bar_i[firm_idx] *= tracker.ai_tracker.ai_productivity_boost
                    # AI firms start with minimal labor
                    model.firms.N_d_i[firm_idx] = max(1, Int(round(
                        model.firms.N_d_i[firm_idx] * (1 - tracker.ai_tracker.ai_labor_reduction)
                    )))
                    tracker.ai_tracker.total_adoptions += 1
                    push!(tracker.ai_tracker.adoption_events, Dict(
                        "period" => period,
                        "firm_idx" => firm_idx,
                        "type" => "ai_native_startup",
                        "old_productivity" => event["productivity"],
                        "new_productivity" => model.firms.alpha_bar_i[firm_idx]
                    ))
                end
            end
        end
    end
    
    # Calculate updated AI firm count
    active = get_active_firm_indices(model)
    ai_firm_count = sum(tracker.ai_tracker.has_ai[i] for i in active)
    
    return (exits, entries, shocks, avg_prod, ai_adoptions, ai_firm_count)
end

"""
    get_full_ai_stats(tracker::CreativeDestructionWithAI, model) -> Dict

Get combined statistics for all creative destruction features including AI.
"""
function get_full_ai_stats(tracker::CreativeDestructionWithAI, model)
    exit_stats = get_tracker_stats(tracker.health_tracker)
    entry_stats = get_entry_tracker_stats(tracker.entry_tracker)
    productivity_stats = get_productivity_stats(tracker.productivity, model)
    ai_stats = get_ai_stats(tracker.ai_tracker, model)
    
    return Dict(
        # Exit stats
        "total_exits" => exit_stats["total_exits"],
        "currently_dead" => exit_stats["currently_dead"],
        "total_workers_laid_off" => exit_stats["total_workers_laid_off"],
        "total_loans_written_off" => exit_stats["total_loans_written_off"],
        # Entry stats
        "total_entries" => entry_stats["total_entries"],
        "total_startup_capital" => entry_stats["total_startup_capital"],
        "total_startup_loans" => entry_stats["total_startup_loans"],
        # Net change
        "net_firm_change" => entry_stats["total_entries"] - exit_stats["total_exits"],
        # Productivity stats
        "current_avg_productivity" => productivity_stats["current_avg_productivity"],
        "initial_avg_productivity" => productivity_stats["initial_avg_productivity"],
        "productivity_growth_pct" => productivity_stats["productivity_growth_pct"],
        "productivity_dispersion" => productivity_stats["productivity_dispersion"],
        "total_shocks" => productivity_stats["total_shocks"],
        # AI stats
        "ai_enabled" => ai_stats["ai_enabled"],
        "ai_start_period" => ai_stats["ai_start_period"],
        "total_ai_adoptions" => ai_stats["total_adoptions"],
        "ai_firms_count" => ai_stats["ai_firms_count"],
        "non_ai_firms_count" => ai_stats["non_ai_firms_count"],
        "ai_adoption_pct" => ai_stats["ai_adoption_pct"],
        "ai_workers_displaced" => ai_stats["total_workers_displaced"],
        "avg_ai_productivity" => ai_stats["avg_ai_productivity"],
        "avg_non_ai_productivity" => ai_stats["avg_non_ai_productivity"],
        "ai_productivity_gap" => ai_stats["productivity_gap"]
    )
end


#=============================================================================
  HELPER FUNCTION FOR STANDALONE USE
=============================================================================#

"""
    get_economy_snapshot_basic(model)

Basic economy snapshot for standalone creative_destruction use.
For full features, use get_economy_snapshot from stabilizer.jl.
"""
function get_economy_snapshot_basic(model)
    gdp_history = model.data.real_gdp
    current_gdp = length(gdp_history) > 0 ? gdp_history[end] : 0.0
    prev_gdp = length(gdp_history) > 1 ? gdp_history[end-1] : current_gdp
    gdp_growth = prev_gdp > 0 ? (current_gdp / prev_gdp - 1) : 0.0
    
    total_workers = model.prop.H_act - model.prop.I - 1
    employed = sum(model.firms.N_i)
    unemployed = max(0, total_workers - employed)
    unemployment_rate = total_workers > 0 ? unemployed / total_workers : 0.0
    
    return Dict(
        "period" => length(gdp_history),
        "gdp" => current_gdp,
        "gdp_growth" => gdp_growth,
        "unemployment_rate" => unemployment_rate,
        "employment" => employed,
        "labor_force" => total_workers,
        "num_firms" => model.prop.I,
        "govt_spending" => model.gov.C_G,
        "govt_debt" => model.gov.L_G,
        "interest_rate" => model.cb.r_bar,
        "income_tax" => model.prop.tau_INC,
        "corporate_tax" => model.prop.tau_FIRM,
        "vat" => model.prop.tau_VAT,
        "unemployment_benefit" => model.prop.theta_UB
    )
end


#=============================================================================
  AI REVOLUTION SCENARIO RUNNER
=============================================================================#

"""
    run_ai_revolution_scenario(;
        pre_ai_years=10, ai_ramp_years=5, post_ai_years=10,
        ai_productivity=4.0, ai_labor_reduction=0.75,
        ai_adoption_rate=0.05, verbose=true
    )

Run a complete AI Revolution scenario with three phases:
1. Pre-AI: Normal economy establishing baseline
2. AI Ramp: AI becomes available and spreads across firms
3. Post-AI: Observe aftermath and new equilibrium

Returns detailed history and statistics for analysis.
"""
function run_ai_revolution_scenario(;
    # Timeline (in years)
    pre_ai_years::Int=10,           # Years before AI
    ai_ramp_years::Int=5,           # Years for AI to spread
    post_ai_years::Int=10,          # Years after AI saturates
    
    # AI parameters
    ai_productivity_boost::Float64=4.0,   # AI firms are 4x more productive
    ai_labor_reduction::Float64=0.75,     # AI firms need 75% fewer workers
    ai_adoption_rate::Float64=0.05,       # 5% of non-AI firms adopt per quarter
    
    # Base economy parameters
    productivity_growth::Float64=0.02,    # 2% annual baseline growth
    bankruptcy_threshold::Int=4,
    entry_rate::Float64=0.02,
    
    verbose::Bool=true
)
    # Calculate periods
    pre_ai_periods = pre_ai_years * 4
    total_periods = (pre_ai_years + ai_ramp_years + post_ai_years) * 4
    ai_start_period = pre_ai_periods
    
    # Initialize model
    model = BeforeIT.Model(
        BeforeIT.AUSTRIA2010Q1.parameters,
        BeforeIT.AUSTRIA2010Q1.initial_conditions
    )
    
    num_firms = length(model.firms.D_i)
    
    # Create full tracker with AI
    tracker = CreativeDestructionWithAI(
        num_firms;
        bankruptcy_threshold=bankruptcy_threshold,
        entry_rate=entry_rate,
        min_unemployment=0.02,
        startup_capital_ratio=0.5,
        productivity_growth=productivity_growth,
        shock_probability=0.02,
        shock_magnitude_min=0.90,
        shock_magnitude_max=1.15,
        ai_enabled=true,
        ai_start_period=ai_start_period,
        ai_adoption_rate=ai_adoption_rate,
        ai_productivity_boost=ai_productivity_boost,
        ai_labor_reduction=ai_labor_reduction
    )
    
    if verbose
        println("=" ^ 60)
        println("AI REVOLUTION SCENARIO")
        println("=" ^ 60)
        println()
        println("Timeline:")
        println("  Pre-AI phase: Years 0-$(pre_ai_years) (periods 0-$pre_ai_periods)")
        println("  AI starts: Period $ai_start_period (Year $(pre_ai_years))")
        println("  AI ramp phase: Years $(pre_ai_years)-$(pre_ai_years + ai_ramp_years)")
        println("  Post-AI phase: Years $(pre_ai_years + ai_ramp_years)-$(pre_ai_years + ai_ramp_years + post_ai_years)")
        println("  Total: $total_periods periods ($(total_periods/4) years)")
        println()
        println("AI Parameters:")
        println("  Productivity boost: $(ai_productivity_boost)x")
        println("  Labor reduction: $(ai_labor_reduction * 100)%")
        println("  Adoption rate: $(ai_adoption_rate * 100)% per quarter")
        println()
        println("Initial economy: $num_firms firms")
        println()
    end
    
    history = Dict[]
    
    for t in 1:total_periods
        # Process full creative destruction with AI
        exits, entries, shocks, avg_prod, ai_adoptions, ai_firm_count = 
            process_creative_destruction_with_ai!(model, tracker, t)
        
        # Standard BeforeIT step
        BeforeIT.step!(model)
        
        # Record snapshot every quarter
        if t % 4 == 0
            active_firms = get_active_firm_count(model)
            employed = sum(model.firms.N_i)
            labor_force = model.prop.H_act - model.prop.I - 1
            unemployment = max(0, labor_force - employed) / labor_force
            
            gdp_history = model.data.real_gdp
            gdp = length(gdp_history) > 0 ? gdp_history[end] : 0.0
            prev_gdp = length(gdp_history) > 1 ? gdp_history[end-1] : gdp
            gdp_growth = prev_gdp > 0 ? (gdp / prev_gdp - 1) : 0.0
            
            # Get AI-specific metrics
            active = get_active_firm_indices(model)
            ai_firms = [i for i in active if tracker.ai_tracker.has_ai[i]]
            non_ai_firms = [i for i in active if !tracker.ai_tracker.has_ai[i]]
            
            ai_adoption_pct = length(active) > 0 ? length(ai_firms) / length(active) * 100 : 0.0
            ai_employment = sum(model.firms.N_i[i] for i in ai_firms; init=0)
            non_ai_employment = sum(model.firms.N_i[i] for i in non_ai_firms; init=0)
            
            # Determine phase
            phase = if t < ai_start_period
                "pre_ai"
            elseif ai_adoption_pct < 90
                "ai_ramp"
            else
                "post_ai"
            end
            
            snapshot = Dict(
                "period" => t,
                "t" => t,  # For dashboard compatibility
                "year" => t / 4,
                "phase" => phase,
                "active_firms" => active_firms,
                "ai_firms_count" => length(ai_firms),
                "non_ai_firms_count" => length(non_ai_firms),
                "ai_adoption_pct" => ai_adoption_pct,
                "total_exits" => tracker.health_tracker.total_exits,
                "total_entries" => tracker.entry_tracker.new_firms_spawned,
                "employment" => employed,
                "ai_employment" => ai_employment,
                "non_ai_employment" => non_ai_employment,
                "unemployment_rate" => unemployment,
                "gdp" => gdp,
                "gdp_growth" => gdp_growth,
                "avg_productivity" => avg_prod,
                "bank_equity" => model.bank.E_k,
                "total_shocks" => tracker.productivity.total_shocks,
                "ai_adoptions_cumulative" => tracker.ai_tracker.total_adoptions,
                "govt_debt" => model.gov.L_G
            )
            
            # Add productivity growth if available
            if !isempty(tracker.productivity.initial_productivity)
                initial_avg = safe_mean(tracker.productivity.initial_productivity)
                if initial_avg > 0
                    snapshot["productivity_growth_pct"] = (avg_prod / initial_avg - 1) * 100
                end
            end
            
            push!(history, snapshot)
            
            if verbose && (t % 20 == 0 || ai_adoptions > 0)
                year = t / 4
                println("Year $(round(year, digits=1)) [$phase]: " *
                        "$(round(unemployment*100, digits=1))% unemp, " *
                        "$ai_firm_count AI firms ($(round(ai_adoption_pct, digits=1))%), " *
                        "GDP $(round(gdp/1e6, digits=2))M")
            end
        end
    end
    
    # Final statistics
    final_stats = get_full_ai_stats(tracker, model)
    
    # Add final snapshot data
    final = get_economy_snapshot_basic(model)
    final["t"] = total_periods
    final["active_firms"] = get_active_firm_count(model)
    
    # Merge with AI stats
    for (k, v) in final_stats
        final[k] = v
    end
    
    if verbose
        println()
        println("=" ^ 60)
        println("AI REVOLUTION COMPLETE")
        println("=" ^ 60)
        println()
        println("Timeline completed: $(total_periods/4) years")
        println()
        println("Final Economy State:")
        println("  Unemployment: $(round(final["unemployment_rate"]*100, digits=1))%")
        println("  GDP: $(round(final["gdp"]/1e6, digits=2))M")
        println("  Active firms: $(final["active_firms"])")
        println()
        println("AI Adoption:")
        println("  Total AI adoptions: $(final_stats["total_ai_adoptions"])")
        println("  AI firms: $(final_stats["ai_firms_count"])")
        println("  Non-AI firms: $(final_stats["non_ai_firms_count"])")
        println("  AI adoption rate: $(round(final_stats["ai_adoption_pct"], digits=1))%")
        println("  Workers displaced by AI: $(final_stats["ai_workers_displaced"])")
        println()
        println("Productivity:")
        println("  Avg AI firm productivity: $(round(final_stats["avg_ai_productivity"], digits=4))")
        println("  Avg non-AI productivity: $(round(final_stats["avg_non_ai_productivity"], digits=4))")
        println("  AI productivity gap: $(round(final_stats["ai_productivity_gap"], digits=2))x")
        println()
        println("Firm Dynamics:")
        println("  Total exits: $(final_stats["total_exits"])")
        println("  Total entries: $(final_stats["total_entries"])")
        println("  Net change: $(final_stats["net_firm_change"])")
        
        # Unemployment analysis
        if !isempty(history)
            pre_ai = filter(h -> h["phase"] == "pre_ai", history)
            ai_ramp = filter(h -> h["phase"] == "ai_ramp", history)
            post_ai = filter(h -> h["phase"] == "post_ai", history)
            
            if !isempty(pre_ai)
                avg_unemp_pre = mean(h["unemployment_rate"] for h in pre_ai) * 100
                println()
                println("Unemployment by Phase:")
                println("  Pre-AI avg: $(round(avg_unemp_pre, digits=1))%")
            end
            if !isempty(ai_ramp)
                avg_unemp_ramp = mean(h["unemployment_rate"] for h in ai_ramp) * 100
                max_unemp_ramp = maximum(h["unemployment_rate"] for h in ai_ramp) * 100
                println("  AI Ramp avg: $(round(avg_unemp_ramp, digits=1))%")
                println("  AI Ramp max: $(round(max_unemp_ramp, digits=1))%")
            end
            if !isempty(post_ai)
                avg_unemp_post = mean(h["unemployment_rate"] for h in post_ai) * 100
                println("  Post-AI avg: $(round(avg_unemp_post, digits=1))%")
            end
        end
    end
    
    return (
        model = model,
        tracker = tracker,
        history = history,
        final = final,
        stats = final_stats
    )
end


#=============================================================================
  TEST FUNCTIONS FOR PRODUCTIVITY DYNAMICS
=============================================================================#

"""
    run_with_productivity_dynamics(; periods=200, verbose=true, kwargs...)

Run a simulation with productivity dynamics enabled.
Tests Phase 3 implementation.
"""
function run_with_productivity_dynamics(;
    periods::Int=200,
    # Firm exit/entry params
    bankruptcy_threshold::Int=4,
    entry_rate::Float64=0.02,
    min_unemployment::Float64=0.02,
    startup_capital_ratio::Float64=0.5,
    # Productivity params
    productivity_growth::Float64=0.02,
    shock_probability::Float64=0.02,
    shock_magnitude_min::Float64=0.90,
    shock_magnitude_max::Float64=1.15,
    verbose::Bool=true
)
    model = BeforeIT.Model(
        BeforeIT.AUSTRIA2010Q1.parameters,
        BeforeIT.AUSTRIA2010Q1.initial_conditions
    )
    
    num_firms = length(model.firms.D_i)
    tracker = CreativeDestructionWithProductivity(
        num_firms;
        bankruptcy_threshold=bankruptcy_threshold,
        entry_rate=entry_rate,
        min_unemployment=min_unemployment,
        startup_capital_ratio=startup_capital_ratio,
        productivity_growth=productivity_growth,
        shock_probability=shock_probability,
        shock_magnitude_min=shock_magnitude_min,
        shock_magnitude_max=shock_magnitude_max
    )
    
    if verbose
        println("Starting simulation with productivity dynamics")
        println("  Periods: $periods ($(periods/4) years)")
        println("  Bankruptcy threshold: $bankruptcy_threshold quarters")
        println("  Entry rate: $(entry_rate*100)% of active firms per period")
        println("  Productivity growth: $(productivity_growth*100)%/year")
        println("  Shock probability: $(shock_probability*100)% per firm per period")
        println("  Shock range: [$(shock_magnitude_min), $(shock_magnitude_max)]")
        println("  Initial firms: $num_firms")
        println()
    end
    
    history = Dict[]
    
    for t in 1:periods
        # Process creative destruction with productivity
        exits, entries, shocks, avg_prod = process_creative_destruction_with_productivity!(
            model, tracker, t
        )
        
        # Standard BeforeIT step
        BeforeIT.step!(model)
        
        # Record snapshot every quarter
        if t % 4 == 0
            active_firms = get_active_firm_count(model)
            employed = sum(model.firms.N_i)
            labor_force = model.prop.H_act - model.prop.I - 1
            unemployment = max(0, labor_force - employed) / labor_force
            
            gdp_history = model.data.real_gdp
            gdp = length(gdp_history) > 0 ? gdp_history[end] : 0.0
            prev_gdp = length(gdp_history) > 1 ? gdp_history[end-1] : gdp
            gdp_growth = prev_gdp > 0 ? (gdp / prev_gdp - 1) : 0.0
            
            snapshot = Dict(
                "period" => t,
                "year" => t / 4,
                "active_firms" => active_firms,
                "total_exits" => tracker.health_tracker.total_exits,
                "total_entries" => tracker.entry_tracker.new_firms_spawned,
                "employment" => employed,
                "unemployment_rate" => unemployment,
                "gdp" => gdp,
                "gdp_growth_quarterly" => gdp_growth,
                "avg_productivity" => avg_prod,
                "bank_equity" => model.bank.E_k,
                "total_shocks" => tracker.productivity.total_shocks
            )
            push!(history, snapshot)
            
            if verbose && (t % 20 == 0 || exits > 0 || entries > 0)
                year = t / 4
                net_firms = entries - exits
                net_str = net_firms >= 0 ? "+$net_firms" : "$net_firms"
                prod_growth = length(tracker.productivity.productivity_history) > 1 ?
                    (avg_prod / tracker.productivity.productivity_history[1] - 1) * 100 : 0.0
                println("Year $(round(year, digits=1)): " *
                        "$(active_firms) firms ($net_str), " *
                        "$(round(unemployment*100, digits=1))% unemp, " *
                        "prod +$(round(prod_growth, digits=1))%")
            end
        end
    end
    
    final_stats = get_full_creative_destruction_stats(tracker, model)
    
    if verbose
        println()
        println("=== SIMULATION COMPLETE ===")
        println("Duration: $(periods/4) years")
        println("Final active firms: $(get_active_firm_count(model)) / $num_firms")
        println("Total exits: $(final_stats["total_exits"])")
        println("Total entries: $(final_stats["total_entries"])")
        println("Net change: $(final_stats["net_firm_change"])")
        println("Workers laid off: $(final_stats["total_workers_laid_off"])")
        println()
        println("Productivity:")
        println("  Initial avg: $(round(final_stats["initial_avg_productivity"], digits=4))")
        println("  Final avg: $(round(final_stats["current_avg_productivity"], digits=4))")
        println("  Growth: $(round(final_stats["productivity_growth_pct"], digits=2))%")
        println("  Dispersion (CV): $(round(final_stats["productivity_dispersion"], digits=3))")
        println("  Total shocks: $(final_stats["total_shocks"])")
        
        # Calculate actual annual growth rate
        if !isempty(history)
            years = periods / 4
            if years > 0 && final_stats["initial_avg_productivity"] > 0
                annual_growth = (final_stats["current_avg_productivity"] / 
                                final_stats["initial_avg_productivity"])^(1/years) - 1
                println("  Actual annual growth: $(round(annual_growth*100, digits=2))%")
            end
        end
        
        # Calculate final unemployment rate
        if !isempty(history)
            final_unemp = history[end]["unemployment_rate"]
            println()
            println("Final unemployment: $(round(final_unemp*100, digits=1))%")
            
            # GDP growth over simulation
            if length(history) >= 4
                gdps = [h["gdp"] for h in history]
                avg_growth = mean([gdps[i]/gdps[i-1] - 1 for i in 5:length(gdps)])
                println("Avg quarterly GDP growth: $(round(avg_growth*100, digits=2))%")
                println("Annualized GDP growth: $(round((1+avg_growth)^4 - 1, digits=4)*100)%")
            end
        end
    end
    
    return (
        model = model,
        tracker = tracker,
        history = history,
        stats = final_stats
    )
end


#=============================================================================
  MAIN TEST RUNNER
=============================================================================#

if abspath(PROGRAM_FILE) == @__FILE__
    println("=" ^ 60)
    println("CREATIVE DESTRUCTION - PHASE 1, 2, 3 & 5 TESTS")
    println("=" ^ 60)
    println()
    
    # Test 1: FirmHealthTracker (Phase 1)
    println("Test 1: FirmHealthTracker struct")
    tracker = FirmHealthTracker(100; threshold=4)
    @assert length(tracker.consecutive_insolvent) == 100
    @assert tracker.bankruptcy_threshold == 4
    @assert isempty(tracker.exited_firms)
    println("  ✓ FirmHealthTracker created correctly")
    
    # Test 2: FirmEntryTracker (Phase 2)
    println("\nTest 2: FirmEntryTracker struct")
    entry_tracker = FirmEntryTracker(entry_rate=0.03, min_unemployment=0.02)
    @assert entry_tracker.entry_rate == 0.03
    @assert entry_tracker.min_unemployment == 0.02
    @assert entry_tracker.new_firms_spawned == 0
    println("  ✓ FirmEntryTracker created correctly")
    
    # Test 3: ProductivityDynamics (Phase 3)
    println("\nTest 3: ProductivityDynamics struct")
    prod_dynamics = ProductivityDynamics(
        base_growth_rate=0.02,
        shock_probability=0.05,
        shock_magnitude_min=0.90,
        shock_magnitude_max=1.15
    )
    @assert prod_dynamics.base_growth_rate == 0.02
    @assert prod_dynamics.shock_probability == 0.05
    @assert prod_dynamics.shock_magnitude_min == 0.90
    @assert prod_dynamics.shock_magnitude_max == 1.15
    @assert prod_dynamics.total_shocks == 0
    println("  ✓ ProductivityDynamics created correctly")
    
    # Test 4: AIRevolutionTracker (Phase 5)
    println("\nTest 4: AIRevolutionTracker struct (Phase 5)")
    ai_tracker = AIRevolutionTracker(
        100;
        ai_enabled=true,
        ai_start_period=40,
        ai_adoption_rate=0.05,
        ai_productivity_boost=4.0,
        ai_labor_reduction=0.75
    )
    @assert ai_tracker.ai_enabled == true
    @assert ai_tracker.ai_start_period == 40
    @assert ai_tracker.ai_adoption_rate == 0.05
    @assert ai_tracker.ai_productivity_boost == 4.0
    @assert ai_tracker.ai_labor_reduction == 0.75
    @assert ai_tracker.total_adoptions == 0
    @assert length(ai_tracker.has_ai) == 100
    println("  ✓ AIRevolutionTracker created correctly")
    
    # Test 5: CreativeDestructionWithAI (Full Phase 5)
    println("\nTest 5: CreativeDestructionWithAI struct (full Phase 5)")
    full_ai_tracker = CreativeDestructionWithAI(
        100;
        bankruptcy_threshold=4,
        entry_rate=0.02,
        productivity_growth=0.02,
        ai_enabled=true,
        ai_start_period=40,
        ai_adoption_rate=0.05,
        ai_productivity_boost=4.0,
        ai_labor_reduction=0.75
    )
    @assert full_ai_tracker.health_tracker.bankruptcy_threshold == 4
    @assert full_ai_tracker.entry_tracker.entry_rate == 0.02
    @assert full_ai_tracker.productivity.base_growth_rate == 0.02
    @assert full_ai_tracker.ai_tracker.ai_enabled == true
    @assert full_ai_tracker.ai_tracker.ai_productivity_boost == 4.0
    println("  ✓ CreativeDestructionWithAI created correctly")
    
    # Test 6: Quick baseline test
    println("\n" * "=" ^ 60)
    println("\nTest 6: Quick baseline (no AI)")
    result1 = run_with_firm_exit(periods=20, threshold=4, verbose=false)
    println("  ✓ Baseline runs successfully")
    println("  Final firms: $(get_active_firm_count(result1.model))")
    
    # Test 7: PHASE 5 - AI REVOLUTION SCENARIO (the main event!)
    println("\n" * "=" ^ 60)
    println("\n🤖 Test 7: PHASE 5 - AI REVOLUTION SCENARIO")
    println("=" ^ 60)
    println()
    println("This test simulates:")
    println("  • 10 years pre-AI (baseline economy)")
    println("  • 5 years AI ramp-up (technology spreads)")
    println("  • 10 years post-AI (new equilibrium)")
    println("  • AI boost: 4x productivity")
    println("  • AI labor reduction: 75%")
    println()
    
    result_ai = run_ai_revolution_scenario(
        pre_ai_years=10,
        ai_ramp_years=5,
        post_ai_years=10,
        ai_productivity_boost=4.0,
        ai_labor_reduction=0.75,
        ai_adoption_rate=0.05,
        verbose=true
    )
    
    # Validate AI Revolution results
    has_ai_adoptions = result_ai.stats["total_ai_adoptions"] > 0
    has_ai_firms = result_ai.stats["ai_firms_count"] > 0
    has_displaced_workers = result_ai.stats["ai_workers_displaced"] > 0
    
    # Check unemployment spike during AI ramp
    ai_ramp = filter(h -> h["phase"] == "ai_ramp", result_ai.history)
    max_unemployment_during_ramp = isempty(ai_ramp) ? 0.0 : 
        maximum(h["unemployment_rate"] for h in ai_ramp)
    unemployment_spiked = max_unemployment_during_ramp > 0.20  # Should spike above 20%
    
    # Check AI adoption reached high levels
    high_ai_adoption = result_ai.stats["ai_adoption_pct"] > 80  # Should be mostly adopted
    
    println("\n" * "=" ^ 60)
    println("\n=== PHASE 5 VALIDATION ===")
    println()
    println("AI Adoption: $(has_ai_adoptions ? "✓ WORKING" : "⚠ No adoptions")")
    println("  Total AI adoptions: $(result_ai.stats["total_ai_adoptions"])")
    println("  AI firms: $(result_ai.stats["ai_firms_count"])")
    println("  AI adoption %: $(round(result_ai.stats["ai_adoption_pct"], digits=1))%")
    println("  High adoption (>80%): $(high_ai_adoption ? "✓ YES" : "⚠ NO")")
    println()
    println("Labor Displacement: $(has_displaced_workers ? "✓ WORKING" : "⚠ No displacement")")
    println("  Workers displaced: $(result_ai.stats["ai_workers_displaced"])")
    println("  Max unemployment during ramp: $(round(max_unemployment_during_ramp*100, digits=1))%")
    println("  Unemployment spiked (>20%): $(unemployment_spiked ? "✓ YES" : "⚠ NO")")
    println()
    println("Productivity Gap:")
    println("  AI firm productivity: $(round(result_ai.stats["avg_ai_productivity"], digits=4))")
    println("  Non-AI productivity: $(round(result_ai.stats["avg_non_ai_productivity"], digits=4))")
    println("  Productivity gap: $(round(result_ai.stats["ai_productivity_gap"], digits=2))x")
    
    println("\n" * "=" ^ 60)
    println("\n=== OVERALL PHASE 5 RESULTS ===")
    
    all_working = has_ai_adoptions && has_ai_firms && has_displaced_workers
    
    if all_working
        println("\n🎉 PHASE 5 (AI REVOLUTION) IS WORKING!")
        println()
        println("The simulation successfully models:")
        println("  ✓ AI adoption spreading across firms")
        println("  ✓ Massive productivity boost for AI firms")
        println("  ✓ Labor displacement causing unemployment")
        println("  ✓ Structural economic transformation")
        
        if unemployment_spiked
            println()
            println("📈 Key finding: Unemployment SPIKED to $(round(max_unemployment_during_ramp*100, digits=1))%")
            println("   during AI transition - this is the AI revolution effect!")
        end
    else
        println("\n⚠ Some AI Revolution features need attention")
    end
    
    println("\n" * "=" ^ 60)
end
