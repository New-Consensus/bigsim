# Policy Agent - LLM-powered economic stabilizer
# This module interfaces BeforeIT with an LLM that can propose policy interventions

using BeforeIT
using Statistics
using HTTP
using JSON3

# Include baseline utilities
include("baseline.jl")

"""
Policy levers available to the LLM agent.
These map to parameters in the BeforeIT model.
"""
const POLICY_LEVERS = Dict(
    "interest_rate" => (
        description = "Central bank base interest rate",
        field = :r_bar,
        min = 0.0,
        max = 0.15,
        unit = "proportion (0.03 = 3%)"
    ),
    "income_tax_rate" => (
        description = "Income tax rate on wages",
        field = :tau_INC,
        min = 0.0,
        max = 0.5,
        unit = "proportion"
    ),
    "corporate_tax_rate" => (
        description = "Corporate/firm tax rate",
        field = :tau_FIRM,
        min = 0.0,
        max = 0.5,
        unit = "proportion"
    ),
    "unemployment_benefit_rate" => (
        description = "Unemployment benefit as fraction of previous wage",
        field = :theta_UB,
        min = 0.0,
        max = 1.0,
        unit = "proportion"
    )
)

"""
    get_economy_state(model)

Extract current economic state for the LLM to analyze.
"""
function get_economy_state(model)
    gdp = model.data.real_gdp
    gdp_current = length(gdp) > 0 ? gdp[end] : 0.0
    gdp_prev = length(gdp) > 1 ? gdp[end-1] : gdp_current
    gdp_growth = gdp_prev > 0 ? (gdp_current / gdp_prev - 1) : 0.0
    
    unemployment = get_unemployment_rate(model)
    employment = get_total_employment(model)
    
    # Inflation from data if available
    # inflation = ... (would need to compute from price indices)
    
    return Dict(
        "gdp" => gdp_current,
        "gdp_growth_rate" => gdp_growth,
        "unemployment_rate" => unemployment,
        "employment" => employment,
        "labor_force" => model.prop.H_act,
        "num_firms" => model.prop.I,
        "current_period" => length(gdp),
        # Current policy settings
        "interest_rate" => model.prop.r_bar,
        "income_tax_rate" => model.prop.tau_INC,
        "corporate_tax_rate" => model.prop.tau_FIRM,
        "unemployment_benefit_rate" => model.prop.theta_UB
    )
end

"""
    apply_policy_change!(model, lever::String, new_value::Float64)

Apply a policy change to the model.
Returns true if successful, false if invalid.
"""
function apply_policy_change!(model, lever::String, new_value::Float64)
    if !haskey(POLICY_LEVERS, lever)
        @warn "Unknown policy lever: $lever"
        return false
    end
    
    spec = POLICY_LEVERS[lever]
    
    # Clamp to valid range
    clamped_value = clamp(new_value, spec.min, spec.max)
    if clamped_value != new_value
        @warn "Value $new_value clamped to $clamped_value for $lever"
    end
    
    # Apply to model properties
    # Note: This modifies the model in place
    setfield!(model.prop, spec.field, clamped_value)
    
    return true
end

"""
    format_state_for_llm(state::Dict)

Format the economy state as a string for the LLM prompt.
"""
function format_state_for_llm(state::Dict)
    """
    Current Economic State (Period $(state["current_period"])):
    
    OUTPUT:
    - GDP: $(round(state["gdp"], digits=0))
    - GDP Growth Rate: $(round(state["gdp_growth_rate"] * 100, digits=2))%
    
    LABOR MARKET:
    - Employment: $(Int(round(state["employment"]))) / $(state["labor_force"])
    - Unemployment Rate: $(round(state["unemployment_rate"] * 100, digits=1))%
    
    CURRENT POLICY:
    - Interest Rate: $(round(state["interest_rate"] * 100, digits=2))%
    - Income Tax Rate: $(round(state["income_tax_rate"] * 100, digits=1))%
    - Corporate Tax Rate: $(round(state["corporate_tax_rate"] * 100, digits=1))%
    - Unemployment Benefit Rate: $(round(state["unemployment_benefit_rate"] * 100, digits=1))%
    """
end

"""
    call_llm(prompt::String; api_key::String, model::String="claude-sonnet-4-20250514")

Call an LLM API with the given prompt.
Returns the response text.
"""
function call_llm(prompt::String; api_key::String, model::String="claude-sonnet-4-20250514")
    headers = [
        "Content-Type" => "application/json",
        "x-api-key" => api_key,
        "anthropic-version" => "2023-06-01"
    ]
    
    body = JSON3.write(Dict(
        "model" => model,
        "max_tokens" => 1024,
        "messages" => [
            Dict("role" => "user", "content" => prompt)
        ]
    ))
    
    response = HTTP.post(
        "https://api.anthropic.com/v1/messages",
        headers,
        body
    )
    
    result = JSON3.read(String(response.body))
    return result["content"][1]["text"]
end

"""
Example system prompt for the policy agent.
"""
const POLICY_AGENT_SYSTEM_PROMPT = """
You are an economic policy advisor managing a simulated economy.
Your goal is to maintain stability: keep unemployment low (target: 4-6%) 
and GDP growing steadily (target: 2-3% annual growth).

You have the following policy levers:
- interest_rate: 0-15% (higher rates slow economy, lower inflation)
- income_tax_rate: 0-50% (affects household consumption)
- corporate_tax_rate: 0-50% (affects business investment)
- unemployment_benefit_rate: 0-100% (affects unemployed consumption and job search)

When you see the economy state, respond with a JSON object containing
any policy changes you want to make. Example:

{
  "reasoning": "Unemployment is too high at 8%, lowering interest rates to stimulate hiring",
  "changes": {
    "interest_rate": 0.02
  }
}

If no changes needed, respond with:
{
  "reasoning": "Economy is stable",
  "changes": {}
}
"""

# Placeholder for full policy agent loop
# This would be expanded to:
# 1. Run simulation for N periods
# 2. Check stability criteria
# 3. If unstable, call LLM for policy recommendation
# 4. Apply policy changes
# 5. Log intervention to scenario knowledge base
# 6. Repeat

println("Policy agent module loaded.")
println("Available levers: ", keys(POLICY_LEVERS))
