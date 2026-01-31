# Stabilizer - LLM-powered economic policy agent
# Monitors the economy and applies interventions to maintain stability

using BeforeIT
using Statistics
using Dates

# Include creative destruction module
include("creative_destruction.jl")

#=
POLICY LEVERS available to the stabilizer:

1. MONETARY POLICY (Central Bank)
   - r_bar: Base interest rate (0-15%)
   
2. FISCAL POLICY (Government)
   - tau_INC: Income tax rate (0-50%)
   - tau_FIRM: Corporate tax rate (0-50%)
   - tau_VAT: VAT rate (0-30%)
   - theta_UB: Unemployment benefit rate (0-100% of prev wage)
   - stimulus: Direct injection into government consumption

3. Coming soon: Sector-specific interventions
=#

"""
Policy lever specification with bounds and descriptions.
"""
const POLICY_LEVERS = Dict(
    # Monetary
    "interest_rate" => (
        field = :r_bar,
        target = :cb,  # central bank
        min = 0.0,
        max = 0.15,
        description = "Central bank base interest rate",
        effect = "Higher rates slow economy but reduce inflation"
    ),
    
    # Fiscal - taxes
    "income_tax" => (
        field = :tau_INC,
        target = :prop,
        min = 0.0,
        max = 0.5,
        description = "Income tax rate on wages",
        effect = "Higher taxes reduce consumption but increase govt revenue"
    ),
    "corporate_tax" => (
        field = :tau_FIRM,
        target = :prop,
        min = 0.0,
        max = 0.5,
        description = "Corporate tax rate",
        effect = "Higher taxes reduce investment but increase govt revenue"
    ),
    "vat" => (
        field = :tau_VAT,
        target = :prop,
        min = 0.0,
        max = 0.3,
        description = "Value-added tax rate",
        effect = "Higher VAT reduces consumption"
    ),
    
    # Fiscal - benefits
    "unemployment_benefit" => (
        field = :theta_UB,
        target = :prop,
        min = 0.0,
        max = 1.0,
        description = "Unemployment benefit as fraction of previous wage",
        effect = "Higher benefits support unemployed but may reduce job search"
    ),
    
    # Fiscal - direct spending
    "stimulus" => (
        field = :C_G,
        target = :gov,
        min = 0.0,
        max = Inf,
        description = "Government consumption (direct spending)",
        effect = "Direct stimulus injection - specify as multiplier (1.1 = 10% increase)"
    )
)

"""
Target ranges for a "healthy" economy.

Note: BeforeIT reaches full employment quickly (unemployment → 0%).
The economy then becomes labor-constrained: firms want to hire more workers
than exist. Without population growth, the model cannot simulate sustained
economic growth beyond this point.
"""
const STABILITY_TARGETS = Dict(
    # Realistic targets now that we calculate unemployment correctly
    "unemployment_rate" => (min = 0.02, max = 0.08, ideal = 0.04),
    "gdp_growth_quarterly" => (min = -0.02, max = 0.04, ideal = 0.005),
    "inflation_quarterly" => (min = -0.01, max = 0.03, ideal = 0.005)
)

"""
    get_economy_snapshot(model)

Extract current state of the economy for analysis.

Note on unemployment calculation:
- H_act = total economically active population
- This includes: workers + entrepreneurs (firm owners) + banker
- Entrepreneurs are self-employed, not "unemployed"
- True labor force = H_act - I (entrepreneurs) - 1 (banker)
"""
function get_economy_snapshot(model)
    gdp_history = model.data.real_gdp
    current_gdp = length(gdp_history) > 0 ? gdp_history[end] : 0.0
    prev_gdp = length(gdp_history) > 1 ? gdp_history[end-1] : current_gdp
    gdp_growth = prev_gdp > 0 ? (current_gdp / prev_gdp - 1) : 0.0
    
    # Correct unemployment calculation
    # H_act includes entrepreneurs (I) and banker (1) who are not "job seekers"
    total_workers = model.prop.H_act - model.prop.I - 1  # exclude entrepreneurs + banker
    employed = sum(model.firms.N_i)
    unemployed = max(0, total_workers - employed)
    unemployment_rate = total_workers > 0 ? unemployed / total_workers : 0.0
    
    return Dict(
        "period" => length(gdp_history),
        "gdp" => current_gdp,
        "gdp_growth" => gdp_growth,
        "unemployment_rate" => unemployment_rate,
        "employment" => employed,
        "unemployed" => unemployed,
        "labor_force" => total_workers,  # actual job-seeking workers
        "labor_force_total" => model.prop.H_act,  # includes entrepreneurs
        "num_firms" => model.prop.I,
        "govt_spending" => model.gov.C_G,
        "govt_debt" => model.gov.L_G,
        # Current policy settings
        "interest_rate" => model.cb.r_bar,
        "income_tax" => model.prop.tau_INC,
        "corporate_tax" => model.prop.tau_FIRM,
        "vat" => model.prop.tau_VAT,
        "unemployment_benefit" => model.prop.theta_UB
    )
end

"""
    check_stability(snapshot)

Check if the economy is within stability targets.
Returns (is_stable, issues) tuple.
"""
function check_stability(snapshot)
    issues = String[]
    
    # Check unemployment
    unemp = snapshot["unemployment_rate"]
    target = STABILITY_TARGETS["unemployment_rate"]
    if unemp > target.max
        push!(issues, "HIGH_UNEMPLOYMENT: $(round(unemp*100, digits=1))% > $(target.max*100)%")
    elseif unemp < target.min
        push!(issues, "LOW_UNEMPLOYMENT: $(round(unemp*100, digits=1))% < $(target.min*100)%")
    end
    
    # Check GDP growth
    growth = snapshot["gdp_growth"]
    target = STABILITY_TARGETS["gdp_growth_quarterly"]
    if growth < target.min
        push!(issues, "GDP_DECLINING: $(round(growth*100, digits=2))% growth")
    elseif growth > target.max
        push!(issues, "GDP_OVERHEATING: $(round(growth*100, digits=2))% growth")
    end
    
    is_stable = isempty(issues)
    return (is_stable, issues)
end

"""
    apply_policy!(model, lever::String, value)

Apply a policy change to the model.
For "stimulus", value is a multiplier (1.1 = 10% increase).
"""
function apply_policy!(model, lever::String, value)
    if !haskey(POLICY_LEVERS, lever)
        @warn "Unknown policy lever: $lever"
        return false
    end
    
    spec = POLICY_LEVERS[lever]
    
    # Get the target object
    target_obj = if spec.target == :cb
        model.cb
    elseif spec.target == :prop
        model.prop
    elseif spec.target == :gov
        model.gov
    else
        error("Unknown target: $(spec.target)")
    end
    
    # Handle stimulus specially (it's a multiplier)
    if lever == "stimulus"
        current = getfield(target_obj, spec.field)
        new_value = current * value  # value is multiplier
        setfield!(target_obj, spec.field, new_value)
        return true
    end
    
    # For other levers, clamp to valid range
    clamped = clamp(value, spec.min, spec.max)
    if clamped != value
        @warn "$lever value $value clamped to $clamped"
    end
    
    setfield!(target_obj, spec.field, clamped)
    return true
end

"""
    format_snapshot_for_llm(snapshot, issues)

Format economy state as text for LLM consumption.
"""
function format_snapshot_for_llm(snapshot, issues)
    """
ECONOMY STATUS - Period $(snapshot["period"])
$(isempty(issues) ? "✓ STABLE" : "⚠ ISSUES DETECTED")

INDICATORS:
  GDP: $(round(snapshot["gdp"], digits=0)) ($(round(snapshot["gdp_growth"]*100, digits=2))% quarterly growth)
  Unemployment: $(round(snapshot["unemployment_rate"]*100, digits=1))% ($(Int(snapshot["employment"]))/$(snapshot["labor_force"]))
  Government Spending: $(round(snapshot["govt_spending"], digits=0))
  Government Debt: $(round(snapshot["govt_debt"], digits=0))

CURRENT POLICY:
  Interest Rate: $(round(snapshot["interest_rate"]*100, digits=2))%
  Income Tax: $(round(snapshot["income_tax"]*100, digits=1))%
  Corporate Tax: $(round(snapshot["corporate_tax"]*100, digits=1))%
  VAT: $(round(snapshot["vat"]*100, digits=1))%
  Unemployment Benefit: $(round(snapshot["unemployment_benefit"]*100, digits=1))% of previous wage

$(isempty(issues) ? "" : "ISSUES:\\n  " * join(issues, "\\n  "))
"""
end

"""
    run_with_stabilization(; periods=100, check_every=4, verbose=true, policy_fn=nothing, 
                           enable_firm_exit=false, bankruptcy_threshold=4,
                           enable_firm_entry=false, entry_rate=0.02, min_unemployment=0.02,
                           enable_productivity=false, productivity_growth=0.02,
                           shock_probability=0.02, shock_magnitude_min=0.90, shock_magnitude_max=1.15,
                           enable_ai=false, ai_start_period=40, ai_adoption_rate=0.05,
                           ai_productivity_boost=4.0, ai_labor_reduction=0.75)

Run simulation with periodic stability checks and optional creative destruction.

# Arguments
- `periods`: Total periods to simulate
- `check_every`: Check stability every N periods (default: 4 = quarterly)
- `verbose`: Print progress
- `policy_fn`: Function(snapshot, issues) -> Dict of policy changes
              If nothing, just monitor without intervention

## Creative Destruction (Phase 1 & 2)
- `enable_firm_exit`: Enable Phase 1 creative destruction (firms can go bankrupt)
- `bankruptcy_threshold`: Periods of insolvency before firm exits (default: 4 = 1 year)
- `enable_firm_entry`: Enable Phase 2 creative destruction (new firms can spawn)
- `entry_rate`: Base probability of entry per period as fraction of active firms
- `min_unemployment`: Minimum unemployment rate required for firm entry

## Productivity Dynamics (Phase 3)
- `enable_productivity`: Enable productivity dynamics (growth + shocks)
- `productivity_growth`: Annual productivity growth rate (default: 0.02 = 2%)
- `shock_probability`: Chance of productivity shock per firm per period (default: 0.02)
- `shock_magnitude_min`: Minimum shock multiplier (default: 0.90 = -10%)
- `shock_magnitude_max`: Maximum shock multiplier (default: 1.15 = +15%)

## AI Revolution (Phase 5)
- `enable_ai`: Enable AI revolution features
- `ai_start_period`: Period when AI becomes available (default: 40 = year 10)
- `ai_adoption_rate`: Fraction of non-AI firms adopting per period (default: 0.05)
- `ai_productivity_boost`: Productivity multiplier for AI firms (default: 4.0 = 4x)
- `ai_labor_reduction`: Labor needs reduction for AI firms (default: 0.75 = 75% fewer workers)

# Returns
History of snapshots and any interventions applied.
"""
function run_with_stabilization(; 
    periods::Int=100, 
    check_every::Int=4, 
    verbose::Bool=true,
    policy_fn=nothing,
    # Phase 1 & 2: Firm exit/entry
    enable_firm_exit::Bool=false,
    bankruptcy_threshold::Int=4,
    enable_firm_entry::Bool=false,
    entry_rate::Float64=0.02,
    min_unemployment::Float64=0.02,
    startup_capital_ratio::Float64=0.5,
    # Phase 3: Productivity dynamics
    enable_productivity::Bool=false,
    productivity_growth::Float64=0.02,
    shock_probability::Float64=0.02,
    shock_magnitude_min::Float64=0.90,
    shock_magnitude_max::Float64=1.15,
    # Phase 5: AI Revolution
    enable_ai::Bool=false,
    ai_start_period::Int=40,
    ai_adoption_rate::Float64=0.05,
    ai_productivity_boost::Float64=4.0,
    ai_labor_reduction::Float64=0.75
)
    model = BeforeIT.Model(
        BeforeIT.AUSTRIA2010Q1.parameters, 
        BeforeIT.AUSTRIA2010Q1.initial_conditions
    )
    
    num_firms = length(model.firms.D_i)
    
    # Initialize trackers based on what's enabled
    # Use extended tracker with productivity if productivity is enabled
    cd_tracker = nothing
    full_tracker = nothing  # CreativeDestructionWithProductivity
    ai_tracker = nothing    # CreativeDestructionWithAI
    firm_tracker = nothing
    entry_tracker = nothing
    productivity_tracker = nothing
    ai_revolution_tracker = nothing
    
    if enable_ai
        # Use the full AI tracker (includes productivity, exit, entry)
        ai_tracker = CreativeDestructionWithAI(
            num_firms;
            bankruptcy_threshold=bankruptcy_threshold,
            entry_rate=entry_rate,
            min_unemployment=min_unemployment,
            startup_capital_ratio=startup_capital_ratio,
            productivity_growth=productivity_growth,
            shock_probability=shock_probability,
            shock_magnitude_min=shock_magnitude_min,
            shock_magnitude_max=shock_magnitude_max,
            ai_enabled=true,
            ai_start_period=ai_start_period,
            ai_adoption_rate=ai_adoption_rate,
            ai_productivity_boost=ai_productivity_boost,
            ai_labor_reduction=ai_labor_reduction
        )
        firm_tracker = ai_tracker.health_tracker
        entry_tracker = ai_tracker.entry_tracker
        productivity_tracker = ai_tracker.productivity
        ai_revolution_tracker = ai_tracker.ai_tracker
    elseif enable_productivity
        # Use the extended tracker that includes productivity
        full_tracker = CreativeDestructionWithProductivity(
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
        firm_tracker = full_tracker.health_tracker
        entry_tracker = full_tracker.entry_tracker
        productivity_tracker = full_tracker.productivity
    elseif enable_firm_exit || enable_firm_entry
        # Use basic tracker without productivity
        cd_tracker = CreativeDestructionTracker(
            num_firms;
            bankruptcy_threshold=bankruptcy_threshold,
            entry_rate=entry_rate,
            min_unemployment=min_unemployment,
            startup_capital_ratio=startup_capital_ratio
        )
        firm_tracker = cd_tracker.health_tracker
        entry_tracker = cd_tracker.entry_tracker
    end
    
    history = Dict[]
    interventions = Dict[]
    
    if verbose
        println("Starting stabilized simulation: $periods periods")
        println("Checking stability every $check_every periods")
        println("Policy function: $(policy_fn === nothing ? "NONE (monitor only)" : "ACTIVE")")
        println("Firm exit: $(enable_firm_exit ? "ENABLED (threshold=$bankruptcy_threshold)" : "DISABLED")")
        println("Firm entry: $(enable_firm_entry ? "ENABLED (rate=$(entry_rate*100)%)" : "DISABLED")")
        println("Productivity: $(enable_productivity ? "ENABLED ($(productivity_growth*100)%/year, $(shock_probability*100)% shock rate)" : "DISABLED")")
        println("AI Revolution: $(enable_ai ? "ENABLED (start period $ai_start_period, $(ai_productivity_boost)x boost, $(ai_labor_reduction*100)% labor reduction)" : "DISABLED")")
        println()
    end
    
    for t in 1:periods
        # Process creative destruction BEFORE BeforeIT step
        exits_this_period = 0
        entries_this_period = 0
        shocks_this_period = 0
        avg_productivity = 0.0
        ai_adoptions_this_period = 0
        ai_firm_count = 0
        
        if ai_tracker !== nothing
            # Use full AI tracker (includes productivity, exit, entry, AI)
            exits_this_period, entries_this_period, shocks_this_period, avg_productivity, 
                ai_adoptions_this_period, ai_firm_count = 
                process_creative_destruction_with_ai!(model, ai_tracker, t)
            
            if verbose && (exits_this_period > 0 || entries_this_period > 0 || ai_adoptions_this_period > 0)
                active = get_active_firm_count(model)
                ai_pct = active > 0 ? ai_firm_count / active * 100 : 0.0
                println("Period $t: $exits_this_period exit(s), $entries_this_period entry(ies), $ai_adoptions_this_period AI adoption(s) → $active firms ($ai_firm_count AI, $(round(ai_pct, digits=1))%)")
            end
        elseif full_tracker !== nothing
            # Use extended tracker with productivity
            exits_this_period, entries_this_period, shocks_this_period, avg_productivity = 
                process_creative_destruction_with_productivity!(model, full_tracker, t)
            
            if verbose && (exits_this_period > 0 || entries_this_period > 0)
                active = get_active_firm_count(model)
                println("Period $t: $exits_this_period exit(s), $entries_this_period entry(ies) → $active active firms")
            end
        elseif cd_tracker !== nothing
            # Use basic tracker
            if enable_firm_exit
                exits_this_period = process_bankruptcies!(model, firm_tracker, t)
            end
            if enable_firm_entry
                entries_this_period = maybe_spawn_firms!(model, entry_tracker, firm_tracker, t)
            end
            
            if verbose && (exits_this_period > 0 || entries_this_period > 0)
                active = get_active_firm_count(model)
                println("Period $t: $exits_this_period exit(s), $entries_this_period entry(ies) → $active active firms")
            end
        end
        
        # Step the simulation
        BeforeIT.step!(model)
        
        # Periodic check
        if t % check_every == 0
            snapshot = get_economy_snapshot(model)
            snapshot["t"] = t
            
            # Add creative destruction data if enabled
            if ai_tracker !== nothing || full_tracker !== nothing || cd_tracker !== nothing
                snapshot["active_firms"] = get_active_firm_count(model)
                if (enable_firm_exit || enable_ai) && firm_tracker !== nothing
                    snapshot["total_exits"] = firm_tracker.total_exits
                end
                if (enable_firm_entry || enable_ai) && entry_tracker !== nothing
                    snapshot["total_entries"] = entry_tracker.new_firms_spawned
                end
            end
            
            # Add productivity data if enabled
            if (enable_productivity || enable_ai) && productivity_tracker !== nothing
                active = get_active_firm_indices(model)
                if !isempty(active)
                    snapshot["avg_productivity"] = safe_mean(model.firms.alpha_bar_i[active])
                else
                    snapshot["avg_productivity"] = 0.0
                end
                snapshot["total_shocks"] = productivity_tracker.total_shocks
                
                # Calculate productivity growth since start
                if !isempty(productivity_tracker.initial_productivity)
                    initial_avg = safe_mean(productivity_tracker.initial_productivity)
                    if initial_avg > 0
                        snapshot["productivity_growth_pct"] = 
                            (snapshot["avg_productivity"] / initial_avg - 1) * 100
                    else
                        snapshot["productivity_growth_pct"] = 0.0
                    end
                end
            end
            
            # Add AI data if enabled
            if enable_ai && ai_revolution_tracker !== nothing
                active = get_active_firm_indices(model)
                ai_firms = [i for i in active if ai_revolution_tracker.has_ai[i]]
                non_ai_firms = [i for i in active if !ai_revolution_tracker.has_ai[i]]
                
                snapshot["ai_firms_count"] = length(ai_firms)
                snapshot["non_ai_firms_count"] = length(non_ai_firms)
                snapshot["ai_adoption_pct"] = length(active) > 0 ? length(ai_firms) / length(active) * 100 : 0.0
                snapshot["total_ai_adoptions"] = ai_revolution_tracker.total_adoptions
                
                # Employment by AI status
                snapshot["ai_employment"] = sum(model.firms.N_i[i] for i in ai_firms; init=0)
                snapshot["non_ai_employment"] = sum(model.firms.N_i[i] for i in non_ai_firms; init=0)
                
                # Productivity by AI status
                snapshot["avg_ai_productivity"] = isempty(ai_firms) ? 0.0 : mean(model.firms.alpha_bar_i[ai_firms])
                snapshot["avg_non_ai_productivity"] = isempty(non_ai_firms) ? 0.0 : mean(model.firms.alpha_bar_i[non_ai_firms])
            end
            
            push!(history, snapshot)
            
            is_stable, issues = check_stability(snapshot)
            
            if verbose && !is_stable
                println("Period $t: $(join(issues, ", "))")
            end
            
            # Apply policy if function provided and issues exist
            if policy_fn !== nothing && !is_stable
                changes = policy_fn(snapshot, issues)
                
                if !isempty(changes)
                    intervention = Dict(
                        "period" => t,
                        "issues" => issues,
                        "changes" => changes,
                        "snapshot_before" => copy(snapshot)
                    )
                    
                    for (lever, value) in changes
                        apply_policy!(model, lever, value)
                        if verbose
                            println("  → Applied $lever = $value")
                        end
                    end
                    
                    push!(interventions, intervention)
                end
            end
        end
    end
    
    # Final snapshot
    final = get_economy_snapshot(model)
    final["t"] = periods
    
    # Add final creative destruction stats
    firm_exit_stats = nothing
    firm_entry_stats = nothing
    productivity_stats = nothing
    ai_stats = nothing
    
    if ai_tracker !== nothing || full_tracker !== nothing || cd_tracker !== nothing
        final["active_firms"] = get_active_firm_count(model)
        
        if (enable_firm_exit || enable_ai) && firm_tracker !== nothing
            firm_exit_stats = get_tracker_stats(firm_tracker)
            final["total_exits"] = firm_exit_stats["total_exits"]
            final["workers_laid_off"] = firm_exit_stats["total_workers_laid_off"]
        end
        
        if (enable_firm_entry || enable_ai) && entry_tracker !== nothing
            firm_entry_stats = get_entry_tracker_stats(entry_tracker)
            final["total_entries"] = firm_entry_stats["total_entries"]
            final["startup_capital_deployed"] = firm_entry_stats["total_startup_capital"]
        end
    end
    
    # Add final productivity stats
    if (enable_productivity || enable_ai) && productivity_tracker !== nothing
        productivity_stats = get_productivity_stats(productivity_tracker, model)
        final["avg_productivity"] = productivity_stats["current_avg_productivity"]
        final["initial_avg_productivity"] = productivity_stats["initial_avg_productivity"]
        final["productivity_growth_pct"] = productivity_stats["productivity_growth_pct"]
        final["productivity_dispersion"] = productivity_stats["productivity_dispersion"]
        final["total_shocks"] = productivity_stats["total_shocks"]
    end
    
    # Add final AI stats
    if enable_ai && ai_revolution_tracker !== nothing
        ai_stats = get_ai_stats(ai_revolution_tracker, model)
        final["ai_enabled"] = ai_stats["ai_enabled"]
        final["ai_start_period"] = ai_stats["ai_start_period"]
        final["total_ai_adoptions"] = ai_stats["total_adoptions"]
        final["ai_firms_count"] = ai_stats["ai_firms_count"]
        final["non_ai_firms_count"] = ai_stats["non_ai_firms_count"]
        final["ai_adoption_pct"] = ai_stats["ai_adoption_pct"]
        final["ai_workers_displaced"] = ai_stats["total_workers_displaced"]
        final["avg_ai_productivity"] = ai_stats["avg_ai_productivity"]
        final["avg_non_ai_productivity"] = ai_stats["avg_non_ai_productivity"]
        final["ai_productivity_gap"] = ai_stats["productivity_gap"]
    end
    
    if verbose
        println()
        println("=== FINAL STATE ===")
        println("Unemployment: $(round(final["unemployment_rate"]*100, digits=1))%")
        println("GDP: $(round(final["gdp"], digits=0))")
        println("Total interventions: $(length(interventions))")
        if firm_exit_stats !== nothing
            println("Firm exits: $(firm_exit_stats["total_exits"])")
            println("Workers laid off: $(firm_exit_stats["total_workers_laid_off"])")
        end
        if firm_entry_stats !== nothing
            println("Firm entries: $(firm_entry_stats["total_entries"])")
            println("Startup capital: $(round(firm_entry_stats["total_startup_capital"], digits=0))")
        end
        if productivity_stats !== nothing
            println("Productivity growth: $(round(productivity_stats["productivity_growth_pct"], digits=2))%")
            println("Productivity shocks: $(productivity_stats["total_shocks"])")
        end
        if ai_stats !== nothing
            println("AI firms: $(ai_stats["ai_firms_count"]) ($(round(ai_stats["ai_adoption_pct"], digits=1))%)")
            println("Workers displaced by AI: $(ai_stats["total_workers_displaced"])")
            println("AI productivity gap: $(round(ai_stats["productivity_gap"], digits=2))x")
        end
    end
    
    return (
        model = model,
        history = history,
        interventions = interventions,
        final = final,
        firm_tracker = firm_tracker,
        firm_exit_stats = firm_exit_stats,
        entry_tracker = entry_tracker,
        firm_entry_stats = firm_entry_stats,
        productivity_tracker = productivity_tracker,
        productivity_stats = productivity_stats,
        ai_tracker = ai_revolution_tracker,
        ai_stats = ai_stats
    )
end

"""
Simple rule-based policy function (for testing before LLM integration).
"""
function simple_policy(snapshot, issues)
    changes = Dict{String, Float64}()
    
    for issue in issues
        if startswith(issue, "HIGH_UNEMPLOYMENT")
            # Stimulate: lower rates, increase spending
            current_rate = snapshot["interest_rate"]
            if current_rate > 0.005
                changes["interest_rate"] = max(0.001, current_rate - 0.005)
            end
            # Small stimulus
            changes["stimulus"] = 1.02  # 2% spending increase
            
        elseif startswith(issue, "GDP_DECLINING")
            # Emergency stimulus
            changes["stimulus"] = 1.05  # 5% spending increase
            # Lower taxes
            if snapshot["corporate_tax"] > 0.05
                changes["corporate_tax"] = snapshot["corporate_tax"] - 0.01
            end
        end
    end
    
    return changes
end


# Test if run directly
if abspath(PROGRAM_FILE) == @__FILE__
    println("=== TESTING STABILIZER ===\n")
    
    # First: monitor-only run
    println("1. Monitor-only run (200 periods)...")
    result1 = run_with_stabilization(periods=200, verbose=false)
    println("   Final unemployment: $(round(result1.final["unemployment_rate"]*100, digits=1))%")
    println("   Issues detected: $(sum(!check_stability(s)[1] for s in result1.history))/$(length(result1.history)) checks")
    
    # Second: with simple policy
    println("\n2. With simple policy intervention (200 periods)...")
    result2 = run_with_stabilization(periods=200, policy_fn=simple_policy, verbose=false)
    println("   Final unemployment: $(round(result2.final["unemployment_rate"]*100, digits=1))%")
    println("   Interventions made: $(length(result2.interventions))")
    
    if length(result2.interventions) > 0
        println("   First intervention: ", result2.interventions[1]["changes"])
    end
end
