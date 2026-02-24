# Runtime parameter resolution for baseline calibration workflow.
#
# Merge order (Phase 3 baseline-default migration):
#   struct defaults -> preset (if used) -> config/parameters.yaml -> explicit overrides

using YAML

const DEFAULT_PARAMETERS_YAML_PATH = joinpath(dirname(dirname(@__DIR__)), "config", "parameters.yaml")
const ACTIVE_BASELINE_PRESET = "real_us_economy"

const RUNTIME_PARAMETER_SPECS = (
    (group = "economy", key = :params, type = EconomyParams),
    (group = "wage", key = :wage_params, type = WageParams),
    (group = "inventory", key = :inventory_params, type = InventoryParams),
    (group = "market", key = :market_params, type = MarketParams),
    (group = "credit", key = :credit_params, type = CreditParams),
    (group = "investment", key = :investment_params, type = InvestmentParams),
    (group = "firm_dynamics", key = :firm_dynamics_params, type = FirmDynamicsParams),
    (group = "productivity", key = :productivity_params, type = ProductivityParams),
    (group = "pricing", key = :pricing_params, type = PricingParams),
    (group = "job_search", key = :job_search_params, type = JobSearchParams),
    (group = "stock_market", key = :stock_market_params, type = StockMarketParams),
    (group = "housing_market", key = :housing_market_params, type = HousingMarketParams),
    (group = "firm_debt", key = :firm_debt_params, type = FirmDebtParams),
    (group = "banking", key = :banking_params, type = BankingParams),
    (group = "fed", key = :fed_params, type = FedParams),
    (group = "qe", key = :qe_params, type = QEParams),
    (group = "bailout", key = :bailout_params, type = BailoutParams),
    (group = "foreclosure", key = :foreclosure_params, type = ForeclosureParams),
    (group = "stimulus", key = :stimulus_params, type = StimulusParams),
    (group = "labor_force", key = :labor_force_params, type = LaborForceParams),
    (group = "fiscal_labor_stabilizer", key = :fiscal_labor_stabilizer_params, type = FiscalLaborStabilizerParams),
    (group = "transfer", key = :transfer_params, type = TransferParams),
    (group = "nonprofit", key = :nonprofit_params, type = NonprofitParams),
)

const _RUNTIME_GROUP_TO_SPEC = let
    specs = Dict{String, NamedTuple}()
    for spec in RUNTIME_PARAMETER_SPECS
        specs[spec.group] = spec
        specs["$(spec.group)_params"] = spec
    end
    specs["labor"] = specs["labor_force"]
    specs["stock"] = specs["stock_market"]
    specs["housing"] = specs["housing_market"]
    specs
end

_valid_runtime_groups() = sort(unique([spec.group for spec in RUNTIME_PARAMETER_SPECS]))

# Optional range validation for high-impact runtime knobs.
# This validates inputs early but does not force/override outcomes.
const RUNTIME_RANGE_CONSTRAINTS = Dict{String, NamedTuple{(:min, :max), Tuple{Union{Nothing, Float64}, Union{Nothing, Float64}}}}(
    # Economy
    "economy.n_households" => (min = 1.0, max = 1_000_000.0),
    "economy.n_firms" => (min = 1.0, max = 100_000.0),
    "economy.base_wage" => (min = 0.0, max = nothing),
    "economy.base_productivity" => (min = 0.0, max = nothing),
    "economy.base_markup" => (min = 0.0, max = 5.0),
    "economy.initial_wealth" => (min = 0.0, max = nothing),
    "economy.wealth_inequality" => (min = 0.0, max = 5.0),
    "economy.initial_firm_cash" => (min = 0.0, max = nothing),
    "economy.output_buffer" => (min = 0.0, max = 5.0),
    "economy.init_employment_rate" => (min = 0.0, max = 1.0),
    "economy.init_inventory_months" => (min = 0.0, max = 60.0),
    "economy.init_debt_multiplier" => (min = 0.0, max = 50.0),
    "economy.init_loan_fraction" => (min = 0.0, max = 1.0),
    "economy.init_loan_months" => (min = 0.0, max = 120.0),
    "economy.init_retained_earnings" => (min = 0.0, max = 50.0),
    "economy.init_borrower_cash" => (min = 0.0, max = 50.0),

    # Wage
    "wage.base_wage" => (min = 0.0, max = nothing),
    "wage.min_wage" => (min = 0.0, max = nothing),
    "wage.wage_adjustment_speed" => (min = 0.0, max = 1.0),
    "wage.max_wage_increase" => (min = 0.0, max = 1.0),
    "wage.max_wage_decrease" => (min = 0.0, max = 1.0),
    "wage.downward_stickiness" => (min = 0.0, max = 1.0),
    "wage.reservation_premium" => (min = 0.0, max = 10.0),
    "wage.reservation_decay_rate" => (min = 0.0, max = 1.0),

    # Market/Credit/Investment
    "market.price_sensitivity" => (min = 0.0, max = 100.0),
    "market.rationing_threshold" => (min = 0.0, max = 100.0),
    "market.demand_price_elasticity" => (min = -20.0, max = 20.0),
    "credit.max_loan_to_value" => (min = 0.0, max = 1.0),
    "credit.spread" => (min = 0.0, max = 1.0),
    "credit.deposit_spread" => (min = 0.0, max = 1.0),
    "credit.reserve_ratio" => (min = 0.0, max = 1.0),
    "credit.capital_requirement" => (min = 0.0, max = 1.0),
    "investment.profit_threshold" => (min = -1.0, max = 1.0),
    "investment.capacity_gap_threshold" => (min = 0.0, max = 5.0),
    "investment.investment_rate" => (min = 0.0, max = 1.0),
    "investment.depreciation_rate" => (min = 0.0, max = 1.0),
    "investment.max_leverage" => (min = 0.0, max = 100.0),
    "investment.internal_finance_rate" => (min = 0.0, max = 1.0),
    "investment.investment_loan_rate" => (min = 0.0, max = 1.0),
    "investment.investment_principal_repayment_rate" => (min = 0.0, max = 1.0),
    "investment.dividend_rate" => (min = 0.0, max = 1.0),
    "firm_debt.principal_repayment_rate" => (min = 0.0, max = 1.0),
    "firm_debt.working_capital_principal_repayment_multiplier" => (min = 0.0, max = 2.0),
    "firm_debt.distress_cash_retention" => (min = 0.0, max = 1.0),

    # Phase 14+ parameter groups
    "stock_market.crash_prob_base" => (min = 0.0, max = 1.0),
    "stock_market.crash_prob_severe" => (min = 0.0, max = 1.0),
    "stock_market.crash_mean" => (min = -1.0, max = 1.0),
    "stock_market.crash_std" => (min = 0.0, max = 1.0),
    "stock_market.crash_floor" => (min = -1.0, max = 0.0),
    "stock_market.volatility" => (min = 0.0, max = 5.0),
    "stock_market.momentum_persistence" => (min = 0.0, max = 1.0),
    "housing_market.crash_prob_base" => (min = 0.0, max = 1.0),
    "housing_market.crash_magnitude_mean" => (min = -1.0, max = 1.0),
    "housing_market.crash_magnitude_std" => (min = 0.0, max = 1.0),
    "housing_market.crash_floor" => (min = -1.0, max = 0.0),
    "housing_market.appreciation_volatility" => (min = 0.0, max = 5.0),
    "housing_market.momentum_persistence" => (min = 0.0, max = 1.0),
    "banking.min_capital_ratio" => (min = 0.0, max = 1.0),
    "banking.target_capital_ratio" => (min = 0.0, max = 1.0),
    "banking.credit_procyclicality" => (min = 0.0, max = 10.0),
    "banking.max_ltv_base" => (min = 0.0, max = 1.0),
    "fed.normal_rate" => (min = 0.0, max = 1.0),
    "fed.rate_floor" => (min = 0.0, max = 1.0),
    "fed.rate_cut_unemployment_trigger" => (min = 0.0, max = 1.0),
    "fed.rate_cut_stock_trigger" => (min = -1.0, max = 1.0),
    "fed.rate_cut_housing_trigger" => (min = -1.0, max = 1.0),
    "fed.rate_cut_increment" => (min = 0.0, max = 1.0),
    "fed.rate_hike_increment" => (min = 0.0, max = 1.0),
    "fed.emergency_cut_increment" => (min = 0.0, max = 1.0),
    "fed.mortgage_spread" => (min = 0.0, max = 1.0),
    "qe.trigger_rate" => (min = 0.0, max = 1.0),
    "qe.monthly_purchases" => (min = 0.0, max = nothing),
    "qe.max_balance_sheet" => (min = 0.0, max = nothing),
    "qe.mbs_share" => (min = 0.0, max = 1.0),
    "bailout.tier1_coverage" => (min = 0.0, max = 1.0),
    "bailout.tier2_coverage" => (min = 0.0, max = 1.0),
    "bailout.hamp_target_dti" => (min = 0.0, max = 1.0),
    "bailout.principal_reduction_ltv" => (min = 0.0, max = 10.0),
    "stimulus.ui_replacement_rate" => (min = 0.0, max = 1.5),
    "stimulus.stimulus_check_amount" => (min = 0.0, max = nothing),
    "labor_force.init_caregiver_rate" => (min = 0.0, max = 1.0),
    "labor_force.init_discouraged_rate" => (min = 0.0, max = 1.0),
    "labor_force.employed_to_caregiver" => (min = 0.0, max = 1.0),
    "labor_force.caregiver_to_unemployed" => (min = 0.0, max = 1.0),
    "labor_force.unemployed_to_discouraged_base" => (min = 0.0, max = 1.0),
    "labor_force.unemployed_to_discouraged_6mo" => (min = 0.0, max = 1.0),
    "labor_force.unemployed_to_discouraged_12mo" => (min = 0.0, max = 1.0),
    "labor_force.discouraged_to_unemployed_base" => (min = 0.0, max = 1.0),
    "labor_force.discouraged_to_unemployed_boom" => (min = 0.0, max = 1.0),
    "labor_force.discouraged_to_unemployed_random" => (min = 0.0, max = 1.0),
    "labor_force.feasible_lfpr_floor" => (min = 0.0, max = 1.0),
    "labor_force.feasible_lfpr_floor_emergency" => (min = 0.0, max = 1.0),
    "labor_force.feasible_lfpr_ceiling" => (min = 0.0, max = 1.0),
    "labor_force.feasible_u3_ceiling" => (min = 0.0, max = 1.0),
    "labor_force.feasibility_feedback_gain" => (min = 0.0, max = 100.0),
    "labor_force.max_layoff_rate" => (min = 0.0, max = 1.0),
    "labor_force.contractor_layoff_dampening" => (min = 0.0, max = 1.0),
    "fiscal_labor_stabilizer.u3_target" => (min = 0.0, max = 1.0),
    "fiscal_labor_stabilizer.u3_response_gain" => (min = 0.0, max = 100.0),
    "fiscal_labor_stabilizer.debt_brake_start" => (min = 0.0, max = 20.0),
    "fiscal_labor_stabilizer.debt_brake_full" => (min = 0.0, max = 20.0),
    "fiscal_labor_stabilizer.max_transfer_uplift" => (min = 0.0, max = 5.0),
    "fiscal_labor_stabilizer.smoothing_months" => (min = 1.0, max = 240.0),
    "fiscal_labor_stabilizer.debt_revenue_start" => (min = 0.0, max = 20.0),
    "fiscal_labor_stabilizer.debt_revenue_full" => (min = 0.0, max = 20.0),
    "fiscal_labor_stabilizer.debt_revenue_max_surtax" => (min = 0.0, max = 5.0),
    "fiscal_labor_stabilizer.debt_revenue_relief_u3_start" => (min = 0.0, max = 1.0),
    "fiscal_labor_stabilizer.debt_revenue_relief_u3_full" => (min = 0.0, max = 1.0),
    "fiscal_labor_stabilizer.debt_revenue_relief_floor" => (min = 0.0, max = 1.0),
    "fiscal_labor_stabilizer.debt_primary_balance_start" => (min = 0.0, max = 20.0),
    "fiscal_labor_stabilizer.debt_primary_balance_full" => (min = 0.0, max = 20.0),
    "fiscal_labor_stabilizer.debt_primary_balance_max_cut" => (min = 0.0, max = 1.0),
    "fiscal_labor_stabilizer.debt_primary_balance_u3_relief_start" => (min = 0.0, max = 1.0),
    "fiscal_labor_stabilizer.debt_primary_balance_u3_relief_full" => (min = 0.0, max = 1.0),
    "fiscal_labor_stabilizer.debt_primary_balance_u3_relief_floor" => (min = 0.0, max = 1.0),
    "fiscal_labor_stabilizer.debt_stock_levy_start" => (min = 0.0, max = 20.0),
    "fiscal_labor_stabilizer.debt_stock_levy_full" => (min = 0.0, max = 20.0),
    "fiscal_labor_stabilizer.debt_stock_levy_max_rate" => (min = 0.0, max = 1.0),
    "fiscal_labor_stabilizer.debt_stock_levy_u3_relief_start" => (min = 0.0, max = 1.0),
    "fiscal_labor_stabilizer.debt_stock_levy_u3_relief_full" => (min = 0.0, max = 1.0),
    "fiscal_labor_stabilizer.debt_stock_levy_u3_relief_floor" => (min = 0.0, max = 1.0),
    "fiscal_labor_stabilizer.debt_surplus_target_start" => (min = 0.0, max = 20.0),
    "fiscal_labor_stabilizer.debt_surplus_target_full" => (min = 0.0, max = 20.0),
    "fiscal_labor_stabilizer.debt_surplus_target_max_annual_gdp_share" => (min = 0.0, max = 1.0),
    "fiscal_labor_stabilizer.debt_surplus_target_u3_relief_start" => (min = 0.0, max = 1.0),
    "fiscal_labor_stabilizer.debt_surplus_target_u3_relief_full" => (min = 0.0, max = 1.0),
    "fiscal_labor_stabilizer.debt_surplus_target_u3_relief_floor" => (min = 0.0, max = 1.0),
    "transfer.eitc_income_threshold" => (min = 0.0, max = 10.0),
    "transfer.eitc_max_benefit_rate" => (min = 0.0, max = 1.0),
    "transfer.eitc_phase_out_start" => (min = 0.0, max = 10.0),
    "transfer.eitc_phase_out_rate" => (min = 0.0, max = 1.0),
    "transfer.eitc_phase_in_rate" => (min = 0.0, max = 1.0),
    "transfer.snap_income_threshold" => (min = 0.0, max = 10.0),
    "transfer.snap_max_benefit" => (min = 0.0, max = 1.0),
    "transfer.snap_benefit_reduction_rate" => (min = 0.0, max = 1.0),
    "transfer.snap_recession_multiplier" => (min = 0.0, max = 10.0),
    "transfer.snap_baseline_unemployment" => (min = 0.0, max = 1.0),
    "transfer.medicaid_income_threshold" => (min = 0.0, max = 10.0),
    "transfer.medicaid_consumption_boost" => (min = 0.0, max = 1.0),
    "nonprofit.overhead_multiplier" => (min = 0.0, max = 10.0),
    "nonprofit.grant_coverage_rate" => (min = 0.0, max = 1.0),
    "nonprofit.donation_rate" => (min = 0.0, max = 1.0),
    "nonprofit.donation_safety_cap" => (min = 0.0, max = 1.0),
    "nonprofit.tithe_rate" => (min = 0.0, max = 1.0),
    "nonprofit.fee_coverage_rate" => (min = 0.0, max = 1.0),
    "nonprofit.transfer_bottom_pct" => (min = 0.0, max = 1.0),
)

function _validate_scalar_constraint(path::String, value)
    if value isa Real
        value_f = Float64(value)
        if !isfinite(value_f)
            throw(ArgumentError("Invalid numeric value at '$path': $value (must be finite)."))
        end

        bounds = get(RUNTIME_RANGE_CONSTRAINTS, path, nothing)
        if !isnothing(bounds)
            if !isnothing(bounds.min) && value_f < bounds.min
                throw(ArgumentError("Out-of-range value at '$path': $value_f < minimum $(bounds.min)."))
            end
            if !isnothing(bounds.max) && value_f > bounds.max
                throw(ArgumentError("Out-of-range value at '$path': $value_f > maximum $(bounds.max)."))
            end
        end
    end
end

function _validate_struct_ranges!(value, path::String)
    _validate_scalar_constraint(path, value)

    # Recurse through nested structs (e.g., economy.sector_params) to catch NaN/Inf.
    if isstructtype(typeof(value)) && fieldcount(typeof(value)) > 0
        for field in fieldnames(typeof(value))
            _validate_struct_ranges!(getfield(value, field), "$path.$(field)")
        end
    end
end

function _validate_cross_field_constraints!(param_map::Dict{Symbol, Any})
    # Sector share accounting should stay normalized to avoid hidden aggregate drift.
    sector = param_map[:params].sector_params
    employment_share_sum = (
        sector.private_employment_share +
        sector.contractor_employment_share +
        sector.nonprofit_employment_share +
        sector.government_employment_share +
        sector.religious_employment_share +
        sector.self_employed_share
    )
    if !(0.95 <= employment_share_sum <= 1.05)
        throw(ArgumentError(
            "economy.sector_params employment shares must sum close to 1.0; got $employment_share_sum."
        ))
    end

    flow_share_sum = (
        sector.govt_direct_payroll_share +
        sector.govt_grants_share +
        sector.govt_contracts_share +
        sector.govt_transfers_share
    )
    if !(0.99 <= flow_share_sum <= 1.01)
        throw(ArgumentError(
            "economy.sector_params government flow shares must sum to 1.0; got $flow_share_sum."
        ))
    end

    stabilizer = param_map[:fiscal_labor_stabilizer_params]
    if stabilizer.debt_brake_full <= stabilizer.debt_brake_start
        throw(ArgumentError(
            "fiscal_labor_stabilizer.debt_brake_full must exceed debt_brake_start; got $(stabilizer.debt_brake_full) <= $(stabilizer.debt_brake_start)."
        ))
    end
    if stabilizer.debt_revenue_full <= stabilizer.debt_revenue_start
        throw(ArgumentError(
            "fiscal_labor_stabilizer.debt_revenue_full must exceed debt_revenue_start; got $(stabilizer.debt_revenue_full) <= $(stabilizer.debt_revenue_start)."
        ))
    end
    if stabilizer.debt_revenue_relief_u3_full <= stabilizer.debt_revenue_relief_u3_start
        throw(ArgumentError(
            "fiscal_labor_stabilizer.debt_revenue_relief_u3_full must exceed debt_revenue_relief_u3_start; got $(stabilizer.debt_revenue_relief_u3_full) <= $(stabilizer.debt_revenue_relief_u3_start)."
        ))
    end
    if !(0.0 <= stabilizer.debt_revenue_relief_floor <= 1.0)
        throw(ArgumentError(
            "fiscal_labor_stabilizer.debt_revenue_relief_floor must be in [0, 1]; got $(stabilizer.debt_revenue_relief_floor)."
        ))
    end
    if stabilizer.debt_primary_balance_full <= stabilizer.debt_primary_balance_start
        throw(ArgumentError(
            "fiscal_labor_stabilizer.debt_primary_balance_full must exceed debt_primary_balance_start; got $(stabilizer.debt_primary_balance_full) <= $(stabilizer.debt_primary_balance_start)."
        ))
    end
    if stabilizer.debt_primary_balance_u3_relief_full <= stabilizer.debt_primary_balance_u3_relief_start
        throw(ArgumentError(
            "fiscal_labor_stabilizer.debt_primary_balance_u3_relief_full must exceed debt_primary_balance_u3_relief_start; got $(stabilizer.debt_primary_balance_u3_relief_full) <= $(stabilizer.debt_primary_balance_u3_relief_start)."
        ))
    end
    if !(0.0 <= stabilizer.debt_primary_balance_u3_relief_floor <= 1.0)
        throw(ArgumentError(
            "fiscal_labor_stabilizer.debt_primary_balance_u3_relief_floor must be in [0, 1]; got $(stabilizer.debt_primary_balance_u3_relief_floor)."
        ))
    end
    if stabilizer.debt_stock_levy_full <= stabilizer.debt_stock_levy_start
        throw(ArgumentError(
            "fiscal_labor_stabilizer.debt_stock_levy_full must exceed debt_stock_levy_start; got $(stabilizer.debt_stock_levy_full) <= $(stabilizer.debt_stock_levy_start)."
        ))
    end
    if stabilizer.debt_stock_levy_u3_relief_full <= stabilizer.debt_stock_levy_u3_relief_start
        throw(ArgumentError(
            "fiscal_labor_stabilizer.debt_stock_levy_u3_relief_full must exceed debt_stock_levy_u3_relief_start; got $(stabilizer.debt_stock_levy_u3_relief_full) <= $(stabilizer.debt_stock_levy_u3_relief_start)."
        ))
    end
    if !(0.0 <= stabilizer.debt_stock_levy_u3_relief_floor <= 1.0)
        throw(ArgumentError(
            "fiscal_labor_stabilizer.debt_stock_levy_u3_relief_floor must be in [0, 1]; got $(stabilizer.debt_stock_levy_u3_relief_floor)."
        ))
    end
    if stabilizer.debt_surplus_target_full <= stabilizer.debt_surplus_target_start
        throw(ArgumentError(
            "fiscal_labor_stabilizer.debt_surplus_target_full must exceed debt_surplus_target_start; got $(stabilizer.debt_surplus_target_full) <= $(stabilizer.debt_surplus_target_start)."
        ))
    end
    if stabilizer.debt_surplus_target_u3_relief_full <= stabilizer.debt_surplus_target_u3_relief_start
        throw(ArgumentError(
            "fiscal_labor_stabilizer.debt_surplus_target_u3_relief_full must exceed debt_surplus_target_u3_relief_start; got $(stabilizer.debt_surplus_target_u3_relief_full) <= $(stabilizer.debt_surplus_target_u3_relief_start)."
        ))
    end
    if !(0.0 <= stabilizer.debt_surplus_target_u3_relief_floor <= 1.0)
        throw(ArgumentError(
            "fiscal_labor_stabilizer.debt_surplus_target_u3_relief_floor must be in [0, 1]; got $(stabilizer.debt_surplus_target_u3_relief_floor)."
        ))
    end

    labor = param_map[:labor_force_params]
    if labor.feasible_lfpr_floor_emergency > labor.feasible_lfpr_floor
        throw(ArgumentError(
            "labor_force.feasible_lfpr_floor_emergency must be <= feasible_lfpr_floor; got $(labor.feasible_lfpr_floor_emergency) > $(labor.feasible_lfpr_floor)."
        ))
    end
    if labor.feasible_lfpr_floor > labor.feasible_lfpr_ceiling
        throw(ArgumentError(
            "labor_force.feasible_lfpr_floor must be <= feasible_lfpr_ceiling; got $(labor.feasible_lfpr_floor) > $(labor.feasible_lfpr_ceiling)."
        ))
    end
end

function _validate_runtime_param_map!(param_map::Dict{Symbol, Any})
    for spec in RUNTIME_PARAMETER_SPECS
        _validate_struct_ranges!(param_map[spec.key], spec.group)
    end
    _validate_cross_field_constraints!(param_map)
end

"""
    default_parameters_yaml_path() -> String

Return the default external override file path (`config/parameters.yaml`).
"""
default_parameters_yaml_path() = DEFAULT_PARAMETERS_YAML_PATH

"""
    active_baseline_preset() -> String

Return the active baseline preset name.
"""
active_baseline_preset() = ACTIVE_BASELINE_PRESET

function _new_runtime_parameter_map()
    map = Dict{Symbol, Any}()
    for spec in RUNTIME_PARAMETER_SPECS
        map[spec.key] = spec.type()
    end
    return map
end

function _apply_preset_layer!(param_map::Dict{Symbol, Any}, preset_data)
    for spec in RUNTIME_PARAMETER_SPECS
        if hasproperty(preset_data, spec.key)
            param_map[spec.key] = getproperty(preset_data, spec.key)
        end
    end
end

function _normalize_dict(value, context::String)::Dict{String, Any}
    if value isa NamedTuple
        return Dict{String, Any}(string(k) => v for (k, v) in pairs(value))
    elseif value isa AbstractDict
        return Dict{String, Any}(string(k) => v for (k, v) in pairs(value))
    else
        throw(ArgumentError("Expected a dictionary at $context, got $(typeof(value))."))
    end
end

function _override_type_error(path::String, expected, got)
    throw(ArgumentError("Type mismatch at '$path': expected $expected, got $got."))
end

function _coerce_value(raw, ::Type{Bool}, path::String)
    raw isa Bool || _override_type_error(path, "Bool", string(typeof(raw)))
    return raw
end

function _coerce_value(raw, ::Type{T}, path::String) where {T <: Integer}
    if raw isa Integer
        return convert(T, raw)
    elseif raw isa AbstractFloat && isinteger(raw)
        return convert(T, round(Int, raw))
    end
    _override_type_error(path, string(T), string(typeof(raw)))
end

function _coerce_value(raw, ::Type{T}, path::String) where {T <: AbstractFloat}
    raw isa Real || _override_type_error(path, string(T), string(typeof(raw)))
    return convert(T, raw)
end

function _coerce_value(raw, ::Type{Symbol}, path::String)
    if raw isa Symbol
        return raw
    elseif raw isa AbstractString
        return Symbol(raw)
    end
    _override_type_error(path, "Symbol", string(typeof(raw)))
end

function _coerce_value(raw, ::Type{T}, path::String) where {T <: AbstractString}
    raw isa AbstractString || _override_type_error(path, string(T), string(typeof(raw)))
    return convert(T, raw)
end

function _coerce_value(raw, ::Type{T}, path::String) where {T}
    if raw isa T
        return raw
    end
    try
        return convert(T, raw)
    catch
        _override_type_error(path, string(T), string(typeof(raw)))
    end
end

function _apply_struct_overrides(base, overrides, path::String)
    if overrides isa typeof(base)
        return overrides
    end

    override_dict = _normalize_dict(overrides, path)
    field_syms = fieldnames(typeof(base))
    valid_keys = Set{String}(string(f) for f in field_syms)

    for key in keys(override_dict)
        if !(key in valid_keys)
            throw(ArgumentError(
                "Unknown parameter key '$key' at '$path'. Valid keys: $(join(sort!(collect(valid_keys)), ", "))."
            ))
        end
    end

    kwargs = Dict{Symbol, Any}()
    for (idx, field_sym) in enumerate(field_syms)
        key = string(field_sym)
        current = getfield(base, field_sym)

        if haskey(override_dict, key)
            raw = override_dict[key]
            target_type = fieldtype(typeof(base), idx)
            if raw isa NamedTuple || raw isa AbstractDict
                # Nested structs (e.g., economy.sector_params) can be overridden recursively.
                kwargs[field_sym] = _apply_struct_overrides(current, raw, "$path.$key")
            else
                kwargs[field_sym] = _coerce_value(raw, target_type, "$path.$key")
            end
        else
            kwargs[field_sym] = current
        end
    end

    return typeof(base)(; kwargs...)
end

function _apply_layer_overrides!(
    param_map::Dict{Symbol, Any},
    layer_overrides;
    source_label::String
)
    layer_dict = _normalize_dict(layer_overrides, source_label)

    for (group_name, group_overrides) in layer_dict
        group_spec = get(_RUNTIME_GROUP_TO_SPEC, lowercase(group_name), nothing)
        if isnothing(group_spec)
            valid_groups = join(_valid_runtime_groups(), ", ")
            throw(ArgumentError(
                "Unknown parameter group '$group_name' in $source_label. Valid groups: $valid_groups."
            ))
        end

        existing = param_map[group_spec.key]
        param_map[group_spec.key] = _apply_struct_overrides(
            existing,
            group_overrides,
            "$source_label.$(group_spec.group)"
        )
    end
end

function _build_step_kwargs(param_map::Dict{Symbol, Any})
    pairs = Pair{Symbol, Any}[]
    for spec in RUNTIME_PARAMETER_SPECS
        spec.key == :params && continue
        push!(pairs, spec.key => param_map[spec.key])
    end
    return (; pairs...)
end

"""
    resolve_runtime_parameter_set(;
        preset::Union{String, Nothing} = "real_us_economy",
        parameters_path::Union{String, Nothing} = default_parameters_yaml_path(),
        explicit_overrides::Union{AbstractDict, NamedTuple, Nothing} = nothing,
        use_parameters_file::Bool = true
    ) -> NamedTuple

Build the effective runtime parameter set using strict merge precedence:

`struct defaults -> preset (if used) -> parameters.yaml -> explicit overrides`

Fails fast on unknown keys and type mismatches.
"""
function resolve_runtime_parameter_set(;
    preset::Union{String, Nothing} = ACTIVE_BASELINE_PRESET,
    parameters_path::Union{String, Nothing} = DEFAULT_PARAMETERS_YAML_PATH,
    explicit_overrides::Union{AbstractDict, NamedTuple, Nothing} = nothing,
    use_parameters_file::Bool = true
)
    param_map = _new_runtime_parameter_map()

    applied_preset = nothing
    applied_preset_description = nothing

    if !isnothing(preset)
        preset_name = lowercase(strip(preset))
        if !(preset_name in ("none", "off", "false"))
            preset_data = load_preset(preset)
            _apply_preset_layer!(param_map, preset_data)
            applied_preset = getproperty(preset_data, :name)
            applied_preset_description = getproperty(preset_data, :description)
        end
    end

    applied_parameters_path = nothing
    if use_parameters_file && !isnothing(parameters_path)
        normalized_path = abspath(parameters_path)
        if isfile(normalized_path)
            yaml_data = YAML.load_file(normalized_path)
            if !isnothing(yaml_data)
                _apply_layer_overrides!(param_map, yaml_data; source_label = normalized_path)
            end
            applied_parameters_path = normalized_path
        else
            default_path = abspath(DEFAULT_PARAMETERS_YAML_PATH)
            if normalized_path != default_path
                throw(ArgumentError("Parameter override file not found: $normalized_path"))
            end
        end
    end

    if !isnothing(explicit_overrides)
        _apply_layer_overrides!(param_map, explicit_overrides; source_label = "explicit_overrides")
    end

    _validate_runtime_param_map!(param_map)

    return (
        params = param_map[:params],
        step_kwargs = _build_step_kwargs(param_map),
        applied_preset = applied_preset,
        applied_preset_description = applied_preset_description,
        parameters_path = applied_parameters_path,
    )
end
