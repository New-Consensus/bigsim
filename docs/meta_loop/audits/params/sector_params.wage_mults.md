# Audit Report: Sector Wage Multipliers

## Current Values (in `economy.jl`)

| Parameter | Current Value | Interpretation |
|-----------|---------------|----------------|
| `private_wage_mult` | 1.0 | Baseline (reference) |
| `contractor_wage_mult` | 1.0 | Same as private |
| `nonprofit_wage_mult` | 0.85 | 15% below private |
| `government_wage_mult` | 0.90 | 10% below private |
| `religious_wage_mult` | 0.70 | 30% below private |
| `self_employed_wage_mult` | 0.80 | 20% below private |

## Research Findings

### Government (Federal Employees)
- **CBO 2022**: Total federal compensation ~5% higher than comparable private-sector after adjusting for education/experience
- **Wages alone**: Federal wages 8-18% lower than private (especially for highly educated)
- **By education level**: High school or less = +40% premium; doctorate = -22%
- **Benefits**: Federal benefits cost 43% more than private
- **Verdict**: ~10% wage penalty is realistic for average federal worker

### Nonprofit Sector
- **Unadjusted (2022)**: 97.2% of for-profit wages
- **Skill-adjusted**: 4-7% penalty vs. for-profit
- **Variability**: Social assistance +52.8%, health +12%, but religious/civic/professional -18%
- **Verdict**: Current 0.85 is too low — should be ~0.95-0.97

### Government Contractors
- **Clearance premiums**: 10-25% over market for cleared personnel
- **Minimum wage**: $17.20/hour (vs. federal $7.25)
- **Specialization premium**: Technical/professional roles command premium
- **Verdict**: Current 1.0 is too low — should be ~1.05-1.15 to reflect premium

### Religious Organizations
- **Clergy wages (2023)**: Mean $63,720, median $58,920
- **Comparable private sector**: Similar roles (counseling/management) ~$70K+
- **Gap**: Roughly 10-20% below comparable private
- **Note**: Housing allowances often excluded from BLS data
- **Verdict**: Current 0.70 is too low — should be ~0.80-0.85

### Self-Employed
- **IRS data**: Average Schedule C net income ~$13K (but includes many part-time/incidental)
- **Full-time self-employed**: Higher earnings, but high variability
- ** Census/IRS combined**: Self-employed earnings roughly 80-95% of wage workers
- **Verdict**: Current 0.80 is reasonable, could be 0.85-0.90

## Recommended Changes

| Parameter | Current | Recommended | Change |
|-----------|---------|-------------|--------|
| `private_wage_mult` | 1.0 | 1.0 | — |
| `contractor_wage_mult` | 1.0 | **1.10** | +10% |
| `nonprofit_wage_mult` | 0.85 | **0.96** | +11% |
| `government_wage_mult` | 0.90 | 0.90 | — |
| `religious_wage_mult` | 0.70 | **0.82** | +12% |
| `self_employed_wage_mult` | 0.80 | **0.85** | +5% |

## Rationale

1. **Contractors**: Real-world data shows 10-25% premium for specialized/cleared work. Using 10% as midpoint.

2. **Nonprofit**: Actual wages are ~97% of private (unadjusted), or ~93-96% after controls. The mission-driven wage compression means they're close to private but slightly below.

3. **Religious**: Clergy pay is 10-20% below comparable secular roles. Using 18% as midpoint.

4. **Government**: Current value is accurate (10% wage penalty, benefits offset).

5. **Self-employed**: Slightly upward revision to 0.85 reflects that many self-employed have higher earnings potential (but high variance).

## What This Means (Plain English)

Not all jobs pay the same, and it depends heavily on who you work for:

- **Government jobs** tend to pay about 10% less in wages than private sector, but make up for it with better benefits (health insurance, pension). So total compensation is about equal.

- **Nonprofits** pay nearly as much as private companies — about 96-97%. The "penalty" is small because mission-driven workers accept slightly lower pay for meaningful work.

- **Government contractors** often earn a premium (10-15% more) because they need special skills, security clearances, or specialized expertise that commands higher rates.

- **Religious organizations** (clergy) typically pay 15-20% less than comparable jobs in the secular world. Many take vows or enter ministry for purpose, not pay.

- **Self-employed** workers have highly variable income. On average they earn slightly less than employees, but top earners can make much more. The 15% discount in the model reflects the reality that many self-employed have lower-than-wage-earner average (due to part-timers, gig workers, and business expenses).

## Verdict

**NEEDS FIX**: Yes — 4 of 6 parameters are miscalibrated based on real-world data.

### Changes Applied

| Parameter | Old → New | Reason |
|-----------|-----------|--------|
| `contractor_wage_mult` | 1.0 → 1.10 | Reflects 10-25% premium for specialized/cleared work |
| `nonprofit_wage_mult` | 0.85 → 0.96 | Closer to 97% reality (was too low) |
| `government_wage_mult` | 0.90 → 0.90 | No change needed |
| `religious_wage_mult` | 0.70 → 0.82 | Was 30% too low; 18% gap is realistic |
| `self_employed_wage_mult` | 0.80 → 0.85 | Slight upward adjustment |
| `private_wage_mult` | 1.0 → 1.0 | Reference, no change |
