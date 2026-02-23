# Inventory Dynamics for economic simulation
# Implements buffer management and production adjustment based on inventory levels

#==============================================================================#
# Constants
#==============================================================================#

"""Urgent adjustment multiplier when inventory is critically low/high."""
const URGENT_ADJUSTMENT_MULTIPLIER = 1.5  # +/-30% when at 20% base speed

"""Minimum avg_sales value to prevent division by zero."""
const MIN_AVG_SALES = 0.001

#==============================================================================#
# Main Functions
#==============================================================================#

"""
    update_production_target!(firm::Firm, params::InventoryParams; demand_pressure::Float64=1.0)

Adjust a firm's production target (target_employees) based on inventory coverage.

# Algorithm

## 1. Calculate Inventory Coverage
`coverage = inventory / max(avg_sales, 0.001)` (in months)

Where avg_sales is:
- Mean of sales_history if available
- Otherwise expected_demand
- Falls back to 0.001 if both are empty/zero

## 2. Determine Adjustment Based on Coverage

| Condition | Action | Adjustment |
|-----------|--------|------------|
| coverage < min_months (0.5) | Urgent increase | +30% (speed × 1.5) |
| coverage < target_months (2.0) | Gradual increase | Up to +20% (speed × gap_ratio) |
| coverage > max_months (4.0) | Urgent decrease | -30% (speed × 1.5) |
| coverage > target_months (2.0) | Gradual decrease | Up to -20% (speed × gap_ratio) |
| At target | No change | 0% |

## 3. Apply Adjustment to target_employees
`new_target = current_target * (1 + adjustment)`

Bounded: minimum 1 employee (labor market handles actual hiring/firing)

# Arguments
- `firm::Firm`: The firm to update
- `params::InventoryParams`: Inventory management parameters

# Modifies
- `firm.target_employees`: Adjusted based on inventory coverage

# Returns
- `Float64`: The adjustment factor applied (for testing/logging)

# Example
```julia
firm = Firm(inventory=10.0, sales_history=[5.0, 5.0, 5.0], target_employees=10)
params = InventoryParams()  # defaults: target=2, min=0.5, max=4
# coverage = 10 / 5 = 2.0 months → at target, no change
update_production_target!(firm, params)
# firm.target_employees unchanged
```
"""
function update_production_target!(firm::Firm, params::InventoryParams; demand_pressure::Float64=1.0)
    # Step 1: Calculate average sales
    avg_sales = calculate_avg_sales(firm)
    
    # Step 2: Calculate inventory coverage in months
    coverage = firm.inventory / max(avg_sales, MIN_AVG_SALES)
    
    # Step 3: Determine adjustment based on coverage
    adjustment = calculate_production_adjustment(coverage, params)
    
    # Step 4: Adjust expected_demand (NOT target_employees directly)
    # This lets the labor market apply proper smoothing to employment changes.
    # Phase 5: blend inventory and recent realized-demand pressure with hard caps.
    inventory_adjustment = clamp(adjustment, -0.05, 0.05)
    pressure_gap = clamp(demand_pressure - 1.0, -params.demand_pressure_cap, params.demand_pressure_cap)
    pressure_adjustment = params.demand_pressure_inventory_weight * pressure_gap
    total_adjustment = clamp(
        inventory_adjustment + pressure_adjustment,
        -params.expected_demand_adjustment_cap,
        params.expected_demand_adjustment_cap
    )
    firm.expected_demand *= (1.0 + total_adjustment)
    firm.expected_demand = max(firm.expected_demand, 1.0)  # Floor
    
    return adjustment
end

"""
    update_all_production_targets!(
        firms::Vector{Firm},
        params::InventoryParams;
        demand_pressure::Float64=1.0
    )

Update production targets for all firms based on their inventory levels.

# Arguments
- `firms::Vector{Firm}`: All firms to update
- `params::InventoryParams`: Shared inventory parameters

# Returns
- `Vector{Float64}`: Adjustment factors for each firm
"""
function update_all_production_targets!(
    firms::Vector{Firm},
    params::InventoryParams;
    demand_pressure::Float64=1.0
)
    adjustments = Float64[]
    for firm in firms
        adj = update_production_target!(firm, params; demand_pressure=demand_pressure)
        push!(adjustments, adj)
    end
    return adjustments
end

"""
    apply_inventory_depreciation!(firms::Vector{Firm}, params::InventoryParams)

Apply depreciation to all firms' inventory.

Each period: `inventory *= (1 - depreciation_rate)`

Default depreciation_rate is 0.02 (2% monthly spoilage/obsolescence).

# Arguments
- `firms::Vector{Firm}`: All firms
- `params::InventoryParams`: Contains depreciation_rate

# Modifies
- `firms[i].inventory`: Reduced by depreciation
"""
function apply_inventory_depreciation!(firms::Vector{Firm}, params::InventoryParams)
    depreciation_factor = 1.0 - params.depreciation_rate
    
    for firm in firms
        firm.inventory *= depreciation_factor
        
        # Ensure non-negative (floating point safety)
        firm.inventory = max(0.0, firm.inventory)
    end
end

"""
    apply_inventory_depreciation!(firm::Firm, params::InventoryParams)

Apply depreciation to a single firm's inventory.
"""
function apply_inventory_depreciation!(firm::Firm, params::InventoryParams)
    firm.inventory *= (1.0 - params.depreciation_rate)
    firm.inventory = max(0.0, firm.inventory)
end

#==============================================================================#
# Helper Functions
#==============================================================================#

"""
    calculate_avg_sales(firm::Firm) -> Float64

Calculate average sales for a firm from sales_history or expected_demand.

# Priority
1. Mean of sales_history if non-empty
2. expected_demand if positive
3. Falls back to MIN_AVG_SALES

# Arguments
- `firm::Firm`: The firm

# Returns
- `Float64`: Average sales (always positive)
"""
function calculate_avg_sales(firm::Firm)
    # Priority 1: Use sales_history mean
    if !isempty(firm.sales_history)
        avg = sum(firm.sales_history) / length(firm.sales_history)
        if avg > 0
            return avg
        end
    end
    
    # Priority 2: Use expected_demand
    if firm.expected_demand > 0
        return firm.expected_demand
    end
    
    # Fallback: minimum value to prevent division issues
    return MIN_AVG_SALES
end

"""
    calculate_production_adjustment(
        coverage::Float64, 
        params::InventoryParams
    ) -> Float64

Calculate the production adjustment factor based on inventory coverage.

# Logic
- Urgent low (coverage < min_months): +production_adjustment_speed * 1.5
- Gradual low (coverage < target_months): +speed * (target - coverage) / target
- Urgent high (coverage > max_months): -production_adjustment_speed * 1.5
- Gradual high (coverage > target_months): -speed * (coverage - target) / target
- At target: 0

# Arguments
- `coverage::Float64`: Inventory coverage in months
- `params::InventoryParams`: Parameters

# Returns
- `Float64`: Adjustment factor (positive = increase production, negative = decrease)
"""
function calculate_production_adjustment(
    coverage::Float64, 
    params::InventoryParams
)
    # Urgent increase: critically low inventory
    if coverage < params.min_months
        # Urgently increase production by 30% (speed * 1.5)
        return params.production_adjustment_speed * URGENT_ADJUSTMENT_MULTIPLIER
    end
    
    # Gradual increase: below target but not critical
    if coverage < params.target_months
        # Gap ratio: how far below target (0 to 1)
        gap_ratio = (params.target_months - coverage) / params.target_months
        return params.production_adjustment_speed * gap_ratio
    end
    
    # Urgent decrease: critically high inventory
    if coverage > params.max_months
        # Urgently decrease production by 30% (speed * 1.5)
        return -params.production_adjustment_speed * URGENT_ADJUSTMENT_MULTIPLIER
    end
    
    # Gradual decrease: above target but not critical
    if coverage > params.target_months
        # Gap ratio: how far above target (0 to 1, capped)
        gap_ratio = (coverage - params.target_months) / params.target_months
        gap_ratio = min(gap_ratio, 1.0)  # Cap at 1.0 to prevent huge decreases
        return -params.production_adjustment_speed * gap_ratio
    end
    
    # At target: no adjustment
    return 0.0
end

"""
    calculate_inventory_coverage(firm::Firm) -> Float64

Calculate inventory coverage in months for a firm.

# Returns
Coverage = inventory / max(avg_sales, 0.001)
"""
function calculate_inventory_coverage(firm::Firm)
    avg_sales = calculate_avg_sales(firm)
    return firm.inventory / max(avg_sales, MIN_AVG_SALES)
end

#==============================================================================#
# Analytics Functions
#==============================================================================#

"""
    inventory_statistics(firms::Vector{Firm}) -> NamedTuple

Calculate summary statistics for inventory levels across all firms.

# Returns NamedTuple with:
- `total_inventory::Float64`: Sum of all inventory
- `avg_inventory::Float64`: Mean inventory per firm
- `avg_coverage::Float64`: Mean inventory coverage in months
- `low_coverage_count::Int`: Firms with coverage < 1.0 month
- `high_coverage_count::Int`: Firms with coverage > 3.0 months
"""
function inventory_statistics(firms::Vector{Firm})
    if isempty(firms)
        return (
            total_inventory = 0.0,
            avg_inventory = 0.0,
            avg_coverage = 0.0,
            low_coverage_count = 0,
            high_coverage_count = 0
        )
    end
    
    total = sum(f.inventory for f in firms)
    coverages = [calculate_inventory_coverage(f) for f in firms]
    
    return (
        total_inventory = total,
        avg_inventory = total / length(firms),
        avg_coverage = sum(coverages) / length(coverages),
        low_coverage_count = count(c -> c < 1.0, coverages),
        high_coverage_count = count(c -> c > 3.0, coverages)
    )
end
