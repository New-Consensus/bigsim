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
  ComposedChart,
  Bar,
} from 'recharts';
import { StepMetrics } from '@/lib/econsim-api';

interface ChartProps {
  data: StepMetrics[];
  title?: string;
}

// Debt to GDP Ratio Chart
export function DebtGDPChart({ data, title = 'Government Debt/GDP Ratio' }: ChartProps) {
  const chartData = data.map((d) => ({
    ...d,
    year: d.step / 12,
    debt_gdp_ratio: d.gdp > 0 ? (d.government_debt / d.gdp) * 100 : 0,
  }));

  return (
    <div className="bg-white rounded-lg shadow p-4">
      <h3 className="text-lg font-semibold mb-4">{title}</h3>
      <ResponsiveContainer width="100%" height={300}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis 
            dataKey="year" 
            tickFormatter={(v) => `${v.toFixed(0)}y`}
          />
          <YAxis 
            tickFormatter={(v) => `${v.toFixed(0)}%`}
            label={{ value: 'Debt/GDP %', angle: -90, position: 'insideLeft' }}
          />
          <Tooltip 
            formatter={(value) => [`${Number(value).toFixed(1)}%`, 'Debt/GDP']}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Area 
            type="monotone" 
            dataKey="debt_gdp_ratio" 
            stroke="#f59e0b" 
            fill="#fef3c7"
            strokeWidth={2}
            name="Debt/GDP Ratio"
          />
          {/* Warning thresholds */}
          <Line 
            type="monotone"
            dataKey={() => 100}
            stroke="#ef4444"
            strokeDasharray="5 5"
            dot={false}
            name="100% threshold"
          />
        </ComposedChart>
      </ResponsiveContainer>
      <p className="text-xs text-gray-600 mt-2">
        Red dashed line: 100% debt/GDP threshold
      </p>
    </div>
  );
}

// Firm Birth/Death Chart
export function FirmBirthDeathChart({ data, title = 'Firm Dynamics' }: ChartProps) {
  // Calculate firm births/deaths from active_firm_count changes
  const chartData = data.map((d, i) => {
    const prevCount = i > 0 ? data[i - 1].active_firm_count : d.active_firm_count;
    const change = d.active_firm_count - prevCount;
    return {
      ...d,
      year: d.step / 12,
      firm_count: d.active_firm_count,
      change: change,
      births: change > 0 ? change : 0,
      deaths: change < 0 ? -change : 0,
    };
  });

  return (
    <div className="bg-white rounded-lg shadow p-4">
      <h3 className="text-lg font-semibold mb-4">{title}</h3>
      <ResponsiveContainer width="100%" height={300}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis 
            dataKey="year" 
            tickFormatter={(v) => `${v.toFixed(0)}y`}
          />
          <YAxis 
            yAxisId="left"
            label={{ value: 'Active Firms', angle: -90, position: 'insideLeft' }}
          />
          <YAxis 
            yAxisId="right"
            orientation="right"
            label={{ value: 'Change', angle: 90, position: 'insideRight' }}
          />
          <Tooltip 
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          <Line 
            type="monotone" 
            dataKey="firm_count" 
            stroke="#3b82f6" 
            strokeWidth={2}
            dot={false}
            yAxisId="left"
            name="Active Firms"
          />
          <Bar 
            dataKey="births" 
            fill="#22c55e"
            yAxisId="right"
            name="Births"
          />
          <Bar 
            dataKey="deaths" 
            fill="#ef4444"
            yAxisId="right"
            name="Deaths"
          />
        </ComposedChart>
      </ResponsiveContainer>
    </div>
  );
}

// Wealth Distribution (Gini-like) Chart
export function GiniWealthChart({ data, title = 'Wealth Concentration' }: ChartProps) {
  // Since we don't have individual wealth data, show total vs firm cash
  const chartData = data.map((d) => ({
    ...d,
    year: d.step / 12,
    hh_wealth: d.total_household_wealth / 1000,
    firm_cash: d.total_firm_cash / 1000,
    ratio: d.total_household_wealth > 0 
      ? d.total_firm_cash / d.total_household_wealth 
      : 0,
  }));

  return (
    <div className="bg-white rounded-lg shadow p-4">
      <h3 className="text-lg font-semibold mb-4">{title}</h3>
      <ResponsiveContainer width="100%" height={300}>
        <LineChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis 
            dataKey="year" 
            tickFormatter={(v) => `${v.toFixed(0)}y`}
          />
          <YAxis 
            tickFormatter={(v) => `${v.toFixed(0)}k`}
            label={{ value: 'Wealth (thousands)', angle: -90, position: 'insideLeft' }}
          />
          <Tooltip 
            formatter={(value) => [`${Number(value).toFixed(1)}k`, '']}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          <Line 
            type="monotone" 
            dataKey="hh_wealth" 
            stroke="#3b82f6" 
            strokeWidth={2}
            dot={false}
            name="Household Wealth"
          />
          <Line 
            type="monotone" 
            dataKey="firm_cash" 
            stroke="#10b981" 
            strokeWidth={2}
            dot={false}
            name="Firm Cash"
          />
        </LineChart>
      </ResponsiveContainer>
    </div>
  );
}

// Real Wage Chart (wage adjusted for prices)
export function RealWageChart({ data, title = 'Real Wages' }: ChartProps) {
  // Calculate real wage: nominal wage / price level
  const basePrice = data[0]?.avg_price || 1;
  const chartData = data.map((d) => ({
    ...d,
    year: d.step / 12,
    nominal_wage: d.avg_wage,
    real_wage: d.avg_price > 0 ? d.avg_wage / (d.avg_price / basePrice) : d.avg_wage,
    price_index: (d.avg_price / basePrice) * 100,
  }));

  return (
    <div className="bg-white rounded-lg shadow p-4">
      <h3 className="text-lg font-semibold mb-4">{title}</h3>
      <ResponsiveContainer width="100%" height={300}>
        <LineChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis 
            dataKey="year" 
            tickFormatter={(v) => `${v.toFixed(0)}y`}
          />
          <YAxis 
            yAxisId="left"
            domain={['auto', 'auto']}
            label={{ value: 'Wage', angle: -90, position: 'insideLeft' }}
          />
          <Tooltip 
            formatter={(value) => [`$${Number(value).toFixed(2)}`, '']}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          <Line 
            type="monotone" 
            dataKey="nominal_wage" 
            stroke="#94a3b8" 
            strokeWidth={1}
            strokeDasharray="5 5"
            dot={false}
            yAxisId="left"
            name="Nominal Wage"
          />
          <Line 
            type="monotone" 
            dataKey="real_wage" 
            stroke="#3b82f6" 
            strokeWidth={2}
            dot={false}
            yAxisId="left"
            name="Real Wage"
          />
        </LineChart>
      </ResponsiveContainer>
      <p className="text-xs text-gray-600 mt-2">
        Real wage = Nominal wage adjusted for price changes (base period = start)
      </p>
    </div>
  );
}

// Housing sector chart (if housing data exists)
export function HousingChart({ data, title = 'Housing Sector' }: ChartProps) {
  // Check if housing data exists
  const hasHousing = data.some((d: StepMetrics & { housing_rent?: number }) => d.housing_rent !== undefined);
  if (!hasHousing) {
    return null;
  }

  const chartData = data.map((d: StepMetrics & { housing_rent?: number; vacancy_rate?: number }) => ({
    ...d,
    year: d.step / 12,
    rent: d.housing_rent || 0,
    vacancy: (d.vacancy_rate || 0) * 100,
  }));

  return (
    <div className="bg-white rounded-lg shadow p-4">
      <h3 className="text-lg font-semibold mb-4">{title}</h3>
      <ResponsiveContainer width="100%" height={300}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis 
            dataKey="year" 
            tickFormatter={(v) => `${v.toFixed(0)}y`}
          />
          <YAxis 
            yAxisId="left"
            label={{ value: 'Rent', angle: -90, position: 'insideLeft' }}
          />
          <YAxis 
            yAxisId="right"
            orientation="right"
            tickFormatter={(v) => `${v}%`}
            label={{ value: 'Vacancy %', angle: 90, position: 'insideRight' }}
          />
          <Tooltip 
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          <Line 
            type="monotone" 
            dataKey="rent" 
            stroke="#8b5cf6" 
            strokeWidth={2}
            dot={false}
            yAxisId="left"
            name="Housing Rent"
          />
          <Area 
            type="monotone" 
            dataKey="vacancy" 
            stroke="#f59e0b" 
            fill="#fef3c7"
            yAxisId="right"
            name="Vacancy Rate"
          />
        </ComposedChart>
      </ResponsiveContainer>
    </div>
  );
}

// Labor Market Tightness Chart
export function LaborTightnessChart({ data, title = 'Labor Market Tightness' }: ChartProps) {
  const chartData = data.map((d) => {
    const employed = Math.round((1 - d.unemployment_rate) * 1000);
    const unemployed = 1000 - employed;
    return {
      ...d,
      year: d.step / 12,
      employed,
      unemployed,
      unemployment_pct: d.unemployment_rate * 100,
    };
  });

  return (
    <div className="bg-white rounded-lg shadow p-4">
      <h3 className="text-lg font-semibold mb-4">{title}</h3>
      <ResponsiveContainer width="100%" height={300}>
        <AreaChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis 
            dataKey="year" 
            tickFormatter={(v) => `${v.toFixed(0)}y`}
          />
          <YAxis 
            label={{ value: 'Workers', angle: -90, position: 'insideLeft' }}
          />
          <Tooltip 
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          <Area 
            type="monotone" 
            dataKey="employed" 
            stackId="1"
            stroke="#22c55e" 
            fill="#bbf7d0"
            name="Employed"
          />
          <Area 
            type="monotone" 
            dataKey="unemployed" 
            stackId="1"
            stroke="#ef4444" 
            fill="#fecaca"
            name="Unemployed"
          />
        </AreaChart>
      </ResponsiveContainer>
    </div>
  );
}

// GDP Components Chart
export function GDPComponentsChart({ data, title = 'GDP Components' }: ChartProps) {
  const chartData = data.map((d) => ({
    ...d,
    year: d.step / 12,
    consumption: d.total_consumption / 1000,
    govt_spending: d.government_spending / 1000,
    gdp: d.gdp / 1000,
  }));

  return (
    <div className="bg-white rounded-lg shadow p-4">
      <h3 className="text-lg font-semibold mb-4">{title}</h3>
      <ResponsiveContainer width="100%" height={300}>
        <AreaChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis 
            dataKey="year" 
            tickFormatter={(v) => `${v.toFixed(0)}y`}
          />
          <YAxis 
            tickFormatter={(v) => `${v.toFixed(0)}k`}
            label={{ value: 'Amount (thousands)', angle: -90, position: 'insideLeft' }}
          />
          <Tooltip 
            formatter={(value) => [`${Number(value).toFixed(1)}k`, '']}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          <Area 
            type="monotone" 
            dataKey="consumption" 
            stackId="1"
            stroke="#3b82f6" 
            fill="#93c5fd"
            name="Consumption"
          />
          <Area 
            type="monotone" 
            dataKey="govt_spending" 
            stackId="1"
            stroke="#8b5cf6" 
            fill="#c4b5fd"
            name="Gov't Spending"
          />
        </AreaChart>
      </ResponsiveContainer>
    </div>
  );
}
