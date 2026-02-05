# Calibration Data for CrashLab v2

*Created: 2026-02-05*
*Purpose: Real-world calibration data for US economy simulation*

## Directory Structure

```
data/calibration/
├── raw/              # Original downloaded data files
├── processed/        # Clean, Julia-readable CSV files
├── crosswalks/       # Mapping tables between classification systems
└── README.md         # This file
```

## Data Files

### Processed Data

| File | Description | Records |
|------|-------------|---------|
| `occupations.csv` | SOC major groups with employment, wages, AI exposure | 23 rows |
| `industries.csv` | NAICS sectors with employment, firms, GDP share | 24 rows |
| `firm_size_distribution.csv` | % of firms by size class per industry | 24 rows |
| `industry_occupation_mix.csv` | % of workers by occupation per industry | 24 rows |

### Crosswalks

| File | Description |
|------|-------------|
| `soc_to_macro.csv` | Maps 23 SOC major groups → 8 macro categories |

## Data Sources

### Occupations (SOC System)
- **BLS OEWS** (Occupational Employment and Wage Statistics): Employment counts, wage percentiles by occupation
  - https://www.bls.gov/oes/tables.htm
- **O*NET**: Occupation attributes, job zones, work context
  - https://www.onetcenter.org/database.html
- **AI Exposure**: Frey-Osborne (2013), AIOE (Felten 2021), OpenAI (2023)
  - https://github.com/AIOE-Data/AIOE

### Industries (NAICS System)
- **BLS QCEW** (Quarterly Census of Employment and Wages): Employment, wages by industry
  - https://www.bls.gov/cew/downloadable-data-files.htm
- **Census SUSB** (Statistics of US Businesses): Firm counts, size distribution
  - https://www.census.gov/data/datasets/2022/econ/susb/2022-susb.html
- **BEA GDP by Industry**: Value added, GDP share
  - https://www.bea.gov/itable/gdp-by-industry

## File Schemas

### occupations.csv

| Column | Type | Description |
|--------|------|-------------|
| soc_code | int | SOC 2-digit major group code (11-55) |
| soc_name | string | Occupation group name |
| employment_thousands | int | Total US employment (thousands) |
| employment_share | float | Share of total workforce (0-1) |
| mean_annual_wage | int | Mean annual wage ($) |
| median_annual_wage | int | Median annual wage ($) |
| wage_10pct | int | 10th percentile wage |
| wage_90pct | int | 90th percentile wage |
| ai_exposure | float | AI/automation exposure score (0-1) |
| collar_type | string | white/blue/mixed/special |

### industries.csv

| Column | Type | Description |
|--------|------|-------------|
| naics_code | int | NAICS 2-digit sector code |
| naics_name | string | Industry sector name |
| employment_thousands | int | Total US employment (thousands) |
| firm_count_thousands | int | Number of firms (thousands) |
| avg_annual_wage | int | Average annual wage ($) |
| gdp_share | float | Share of US GDP (0-1) |
| avg_firm_size | float | Average employees per firm |

### firm_size_distribution.csv

| Column | Type | Description |
|--------|------|-------------|
| naics_code | int | NAICS sector code |
| pct_0_4emp | float | % of firms with 0-4 employees |
| pct_5_9emp | float | % of firms with 5-9 employees |
| pct_10_19emp | float | % of firms with 10-19 employees |
| pct_20_99emp | float | % of firms with 20-99 employees |
| pct_100_499emp | float | % of firms with 100-499 employees |
| pct_500plus | float | % of firms with 500+ employees |

### industry_occupation_mix.csv

| Column | Type | Description |
|--------|------|-------------|
| naics_code | int | NAICS sector code |
| mgmt_prof | float | % management & professional workers |
| edu_health | float | % education & healthcare professionals |
| support_svc | float | % support services workers |
| office_admin | float | % office & administrative workers |
| sales_svc | float | % sales & service workers |
| construction | float | % construction & trades workers |
| prod_trans | float | % production & transportation workers |
| other | float | % other workers |

## Key Numbers

### Employment Totals
- **Total US Employment:** ~161 million
- **White Collar:** ~55-60%
- **Blue Collar:** ~25-30%
- **Mixed/Service:** ~15-20%

### Industry Distribution
- Largest employers: Healthcare (21.9M), Retail (15.8M), Accommodation/Food (14.8M)
- Largest GDP share: Real Estate (13.2%), Healthcare (8.6%), Professional Services (8.2%)
- Most firms: Construction (920K), Healthcare (920K), Professional Services (920K)

### Wage Distribution
- Highest paid: Management ($126K), Information ($129K), Finance ($116K)
- Lowest paid: Food Service ($27K), Retail ($35K), Accommodation ($27K)

### AI Exposure
- Highest exposure: Office/Admin (0.72), Business/Finance (0.68), Computer (0.58)
- Lowest exposure: Building Maintenance (0.12), Construction (0.14), Military (0.15)

## Usage in Julia

```julia
using CSV, DataFrames

# Load calibration data
occupations = CSV.read("data/calibration/processed/occupations.csv", DataFrame, comment="#")
industries = CSV.read("data/calibration/processed/industries.csv", DataFrame, comment="#")
firm_sizes = CSV.read("data/calibration/processed/firm_size_distribution.csv", DataFrame, comment="#")
occ_mix = CSV.read("data/calibration/processed/industry_occupation_mix.csv", DataFrame, comment="#")

# Get occupation employment distribution
occ_dist = occupations.employment_share

# Get industry firm counts
ind_firms = industries.firm_count_thousands .* 1000

# Get firm size distribution for construction
construction_sizes = firm_sizes[firm_sizes.naics_code .== 23, 2:end]
```

## Notes

1. **Data Vintage:** Based on 2022-2023 BLS/Census data (most recent available)
2. **Estimates:** Some values are interpolated from research; will refine with direct downloads
3. **Manufacturing Split:** NAICS 31-33 split into Durables, Nondurables, and Tech for more granularity
4. **Public Admin:** Firm count = 0 (government entities, not private firms)
5. **AI Exposure:** Composite of Frey-Osborne automation risk and AIOE scores

## Research Reference

Full calibration research documentation:
- `~/.openclaw/workspace/memory/research/occupation-classification-research.md`
- `~/.openclaw/workspace/memory/research/industry-classification-research.md`
- `~/.openclaw/workspace/memory/research/household-composition-research.md`
- `~/.openclaw/workspace/memory/research/retiree-economics-research.md`
- `~/.openclaw/workspace/memory/research/disability-benefits-research.md`
- `~/.openclaw/workspace/memory/research/household-investments-research.md`
