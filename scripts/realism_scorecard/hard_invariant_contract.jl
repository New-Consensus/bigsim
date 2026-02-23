module HardInvariantContract

export HARD_INVARIANT_SPECS,
       DEFAULT_INVARIANTS_PATH,
       DEFAULT_SEED_POLICY_PATH,
       supported_hard_invariant_ids,
       resolve_condition_to_invariant_id,
       validate_hard_invariant_contract,
       evaluate_hard_invariant,
       evaluate_hard_invariants,
       load_registry_invariant_ids,
       load_seed_policy_hard_fail_conditions

using YAML

const ROOT_DIR = normpath(joinpath(@__DIR__, "..", ".."))
const DEFAULT_INVARIANTS_PATH = joinpath(ROOT_DIR, "docs", "registry", "data", "invariants.yaml")
const DEFAULT_SEED_POLICY_PATH = joinpath(ROOT_DIR, "docs", "realism_scorecard", "data", "seed_batch_policy.yaml")

const HARD_INVARIANT_SPECS = Dict{String, NamedTuple}(
    "inv.hard_invariant.labor_state_possible" => (
        condition_id = "labor_state_impossible",
        rationale = "U3 unemployment should remain in feasible [0, 35] percent range.",
    ),
    "inv.hard_invariant.participation_state_possible" => (
        condition_id = "participation_state_impossible",
        rationale = "Labor-force participation should remain in feasible [40, 85] percent range.",
    ),
    "inv.hard_invariant.debt_explosion_absent" => (
        condition_id = "debt_explosion",
        rationale = "Debt-to-GDP ratio above 2.0 for 12 consecutive months is a structural hard fail.",
    ),
)

const LEGACY_CONDITION_TO_INVARIANT = Dict(
    spec.condition_id => invariant_id for (invariant_id, spec) in HARD_INVARIANT_SPECS
)

function _to_plain(value)
    if value isa AbstractDict
        return Dict{String, Any}(string(k) => _to_plain(v) for (k, v) in pairs(value))
    elseif value isa AbstractVector
        return [_to_plain(v) for v in value]
    else
        return value
    end
end

function _load_yaml(path::String)::Dict{String, Any}
    isfile(path) || error("File not found: $path")
    payload = YAML.load_file(path)
    payload isa AbstractDict || error("Expected dictionary YAML at $path")
    return _to_plain(payload)
end

function supported_hard_invariant_ids()::Set{String}
    return Set{String}(keys(HARD_INVARIANT_SPECS))
end

function resolve_condition_to_invariant_id(condition::Dict{String, Any})::Union{Nothing, String}
    if haskey(condition, "invariant_id")
        invariant_id = String(condition["invariant_id"])
        isempty(invariant_id) || return invariant_id
    end

    condition_id = String(get(condition, "id", ""))
    isempty(condition_id) && return nothing
    return get(LEGACY_CONDITION_TO_INVARIANT, condition_id, nothing)
end

function _hard_fail_labor_state_impossible(rows)
    for row in rows
        u3 = row.metrics.unemployment_rate_u3 * 100.0
        if u3 < 0.0 || u3 > 35.0
            return true
        end
    end
    return false
end

function _hard_fail_participation_state_impossible(rows)
    for row in rows
        lfpr = row.metrics.labor_force_participation * 100.0
        if lfpr < 40.0 || lfpr > 85.0
            return true
        end
    end
    return false
end

function _hard_fail_debt_explosion(rows)
    consecutive = 0
    for row in rows
        m = row.metrics
        ratio = m.gdp > 0 ? (m.government_debt / (m.gdp * 12.0)) : Inf
        if ratio > 2.0
            consecutive += 1
            consecutive >= 12 && return true
        else
            consecutive = 0
        end
    end
    return false
end

function evaluate_hard_invariant(invariant_id::String, rows)::Union{Nothing, Bool}
    if invariant_id == "inv.hard_invariant.labor_state_possible"
        return _hard_fail_labor_state_impossible(rows)
    elseif invariant_id == "inv.hard_invariant.participation_state_possible"
        return _hard_fail_participation_state_impossible(rows)
    elseif invariant_id == "inv.hard_invariant.debt_explosion_absent"
        return _hard_fail_debt_explosion(rows)
    end

    return nothing
end

function evaluate_hard_invariants(
    rows,
    hard_fail_conditions;
    strict_errors::Vector{String} = String[],
    strict::Bool = false,
    seed::Int = 0,
)
    results = Dict{String, Any}[]

    for condition_raw in hard_fail_conditions
        condition_raw isa AbstractDict || continue
        condition = Dict{String, Any}(string(k) => v for (k, v) in pairs(condition_raw))

        condition_id = String(get(condition, "id", ""))
        invariant_id = resolve_condition_to_invariant_id(condition)

        if isnothing(invariant_id)
            if strict
                push!(strict_errors, "seed=$seed hard_fail=$condition_id: missing invariant_id mapping")
            end
            continue
        end

        triggered = evaluate_hard_invariant(invariant_id, rows)
        if isnothing(triggered)
            if strict
                push!(strict_errors, "seed=$seed hard_fail=$(condition_id): unsupported invariant_id=$invariant_id")
            end
            continue
        end

        push!(results, Dict(
            "condition_id" => condition_id,
            "invariant_id" => invariant_id,
            "triggered" => triggered,
            "pass" => !triggered,
        ))
    end

    return results
end

function validate_hard_invariant_contract(
    hard_fail_conditions;
    invariants_path::String = DEFAULT_INVARIANTS_PATH,
    require_full_coverage::Bool = true,
)::Vector{String}
    errors = String[]
    registry_ids = load_registry_invariant_ids(invariants_path)
    supported_ids = supported_hard_invariant_ids()
    resolved_ids = Set{String}()

    for condition_raw in hard_fail_conditions
        condition_raw isa AbstractDict || continue
        condition = Dict{String, Any}(string(k) => v for (k, v) in pairs(condition_raw))
        condition_id = String(get(condition, "id", ""))
        invariant_id = resolve_condition_to_invariant_id(condition)

        if isnothing(invariant_id)
            push!(errors, "hard_fail condition `$(condition_id)` is missing invariant mapping")
            continue
        end

        push!(resolved_ids, invariant_id)
        if !(invariant_id in supported_ids)
            push!(errors, "hard_fail condition `$(condition_id)` maps to unsupported invariant `$(invariant_id)`")
        end
        if !(invariant_id in registry_ids)
            push!(errors, "hard_fail condition `$(condition_id)` maps to non-registry invariant `$(invariant_id)`")
        end
    end

    if require_full_coverage
        missing_ids = sort(collect(setdiff(supported_ids, resolved_ids)))
        for invariant_id in missing_ids
            push!(errors, "supported hard invariant `$(invariant_id)` is not mapped from seed policy hard_fail_conditions")
        end
    end

    return errors
end

function load_registry_invariant_ids(path::String = DEFAULT_INVARIANTS_PATH)::Set{String}
    rows = YAML.load_file(path)
    rows isa AbstractVector || error("invariants registry must be an array")
    return Set(string(row["id"]) for row in rows)
end

function load_seed_policy_hard_fail_conditions(path::String = DEFAULT_SEED_POLICY_PATH)
    root = _load_yaml(path)
    return Any[get(root, "hard_fail_conditions", Any[])...]
end

end # module HardInvariantContract
