'use client';

import {
  LineChart,
  Line,
  XAxis,
  YAxis,
  CartesianGrid,
  Tooltip,
  Legend,
  ResponsiveContainer,
  AreaChart,
  Area,
} from 'recharts';
import { StepMetrics } from '@/lib/econsim-api';

interface ChartProps {
  data: StepMetrics[];
  title?: string;
}

// ============================================================
// AI Adoption Charts
// ============================================================

export function AIAdoptionChart({ data, title = 'AI Adoption' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    avg_adoption: (d.avg_ai_adoption ?? 0) * 100,
    ai_capital: d.total_ai_capital ?? 0,
    displaced: d.ai_displaced_workers ?? 0,
  }));

  return (
    <div className="bg-white rounded-lg shadow p-4">
      <h3 className="text-lg font-semibold mb-4">{title}</h3>
      <ResponsiveContainer width="100%" height={300}>
        <LineChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis yAxisId="pct" tickFormatter={(v) => `${v.toFixed(0)}%`} />
          <YAxis yAxisId="abs" orientation="right" />
          <Tooltip labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`} />
          <Legend />
          <Line yAxisId="pct" type="monotone" dataKey="avg_adoption" stroke="#8b5cf6" name="Avg AI Adoption %" strokeWidth={2} dot={false} />
          <Line yAxisId="abs" type="monotone" dataKey="displaced" stroke="#ef4444" name="Displaced Workers" strokeWidth={1} dot={false} />
        </LineChart>
      </ResponsiveContainer>
    </div>
  );
}

// ============================================================
// Public Ownership Charts
// ============================================================

export function PublicOwnershipChart({ data, title = 'Public Ownership' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    public_firms: d.public_firm_count ?? 0,
    public_employment: d.public_firm_employment ?? 0,
    avg_hours: ((d.avg_hours_per_worker ?? 1) * 100),
    leisure: ((d.leisure_index ?? 0) * 100),
  }));

  return (
    <div className="bg-white rounded-lg shadow p-4">
      <h3 className="text-lg font-semibold mb-4">{title}</h3>
      <ResponsiveContainer width="100%" height={300}>
        <LineChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis yAxisId="count" />
          <YAxis yAxisId="pct" orientation="right" tickFormatter={(v) => `${v.toFixed(0)}%`} />
          <Tooltip labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`} />
          <Legend />
          <Line yAxisId="count" type="monotone" dataKey="public_firms" stroke="#10b981" name="Public Firms" strokeWidth={2} dot={false} />
          <Line yAxisId="count" type="monotone" dataKey="public_employment" stroke="#059669" name="Public Employment" strokeWidth={1} dot={false} />
          <Line yAxisId="pct" type="monotone" dataKey="avg_hours" stroke="#6366f1" name="Avg Hours %" strokeWidth={1} dot={false} />
        </LineChart>
      </ResponsiveContainer>
    </div>
  );
}

// ============================================================
// Tax Decomposition & UBI Failure Charts
// ============================================================

export function TaxDecompositionChart({ data, title = 'Tax Revenue Decomposition' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    income_tax: d.income_tax_revenue ?? 0,
    corporate_tax: d.corporate_tax_revenue ?? 0,
    ubi_cost: d.ubi_monthly_cost ?? 0,
  }));

  return (
    <div className="bg-white rounded-lg shadow p-4">
      <h3 className="text-lg font-semibold mb-4">{title}</h3>
      <ResponsiveContainer width="100%" height={300}>
        <AreaChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis />
          <Tooltip labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`} />
          <Legend />
          <Area type="monotone" dataKey="income_tax" stackId="1" stroke="#3b82f6" fill="#93c5fd" name="Income Tax" />
          <Area type="monotone" dataKey="corporate_tax" stackId="1" stroke="#10b981" fill="#6ee7b7" name="Corporate Tax" />
          <Line type="monotone" dataKey="ubi_cost" stroke="#ef4444" strokeWidth={2} strokeDasharray="5 5" name="UBI Cost" dot={false} />
        </AreaChart>
      </ResponsiveContainer>
    </div>
  );
}

export function UBIFundingGapChart({ data, title = 'UBI Funding Gap' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    funding_gap: d.ubi_funding_gap ?? 0,
    required_rate: ((d.required_corp_tax_rate ?? 0) * 100),
    debt_to_gdp: ((d.debt_to_gdp ?? 0) * 100),
  }));

  return (
    <div className="bg-white rounded-lg shadow p-4">
      <h3 className="text-lg font-semibold mb-4">{title}</h3>
      <ResponsiveContainer width="100%" height={300}>
        <LineChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis yAxisId="gap" />
          <YAxis yAxisId="pct" orientation="right" tickFormatter={(v) => `${v.toFixed(0)}%`} />
          <Tooltip labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`} />
          <Legend />
          <Line yAxisId="gap" type="monotone" dataKey="funding_gap" stroke="#ef4444" name="Funding Gap" strokeWidth={2} dot={false} />
          <Line yAxisId="pct" type="monotone" dataKey="required_rate" stroke="#f59e0b" name="Required Corp Tax %" strokeWidth={1} dot={false} />
          <Line yAxisId="pct" type="monotone" dataKey="debt_to_gdp" stroke="#8b5cf6" name="Debt/GDP %" strokeWidth={1} dot={false} />
        </LineChart>
      </ResponsiveContainer>
    </div>
  );
}

export function LaborShareChart({ data, title = 'Labor Share & Inequality' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    labor_share: ((d.labor_share_of_gdp ?? 0) * 100),
    gini: ((d.gini_coefficient ?? 0) * 100),
  }));

  return (
    <div className="bg-white rounded-lg shadow p-4">
      <h3 className="text-lg font-semibold mb-4">{title}</h3>
      <ResponsiveContainer width="100%" height={300}>
        <LineChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis tickFormatter={(v) => `${v.toFixed(0)}%`} />
          <Tooltip
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
            formatter={(value) => [`${Number(value).toFixed(1)}%`]}
          />
          <Legend />
          <Line type="monotone" dataKey="labor_share" stroke="#3b82f6" name="Labor Share %" strokeWidth={2} dot={false} />
          <Line type="monotone" dataKey="gini" stroke="#ef4444" name="Gini x100" strokeWidth={2} dot={false} />
        </LineChart>
      </ResponsiveContainer>
    </div>
  );
}

// ============================================================
// Wage Distribution Charts
// ============================================================

export function WageDistributionChart({ data, title = 'Wage Distribution' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    p90_p10: d.wage_p90_p10 ?? 1,
    median: d.median_income ?? 0,
    bottom_20: d.bottom_quintile_income ?? 0,
    top_20: d.top_quintile_income ?? 0,
  }));

  return (
    <div className="bg-white rounded-lg shadow p-4">
      <h3 className="text-lg font-semibold mb-4">{title}</h3>
      <ResponsiveContainer width="100%" height={300}>
        <LineChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis yAxisId="income" />
          <YAxis yAxisId="ratio" orientation="right" />
          <Tooltip labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`} />
          <Legend />
          <Line yAxisId="income" type="monotone" dataKey="top_20" stroke="#ef4444" name="Top 20% Income" strokeWidth={1} dot={false} />
          <Line yAxisId="income" type="monotone" dataKey="median" stroke="#3b82f6" name="Median Income" strokeWidth={2} dot={false} />
          <Line yAxisId="income" type="monotone" dataKey="bottom_20" stroke="#10b981" name="Bottom 20% Income" strokeWidth={1} dot={false} />
          <Line yAxisId="ratio" type="monotone" dataKey="p90_p10" stroke="#f59e0b" name="P90/P10 Ratio" strokeWidth={1} strokeDasharray="5 5" dot={false} />
        </LineChart>
      </ResponsiveContainer>
    </div>
  );
}
