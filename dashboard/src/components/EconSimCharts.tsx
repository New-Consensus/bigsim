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

// Convert steps to years (12 months per year)
const formatYear = (step: number) => (step / 12).toFixed(1);

export function UnemploymentChart({ data, title = 'Unemployment Rate' }: ChartProps) {
  const chartData = data.map((d) => ({
    ...d,
    unemployment_pct: d.unemployment_rate * 100,
    year: d.step / 12,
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
            label={{ value: 'Years', position: 'insideBottom', offset: -5 }}
          />
          <YAxis 
            tickFormatter={(v) => `${v}%`}
            domain={[0, 'auto']}
            label={{ value: 'Unemployment %', angle: -90, position: 'insideLeft' }}
          />
          <Tooltip 
            formatter={(value) => [`${Number(value).toFixed(1)}%`, 'Unemployment']}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Area 
            type="monotone" 
            dataKey="unemployment_pct" 
            stroke="#ef4444" 
            fill="#fecaca" 
            name="Unemployment"
          />
        </AreaChart>
      </ResponsiveContainer>
    </div>
  );
}

export function GDPChart({ data, title = 'GDP Over Time' }: ChartProps) {
  const chartData = data.map((d) => ({
    ...d,
    year: d.step / 12,
    gdp_k: d.gdp / 1000,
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
            label={{ value: 'GDP (thousands)', angle: -90, position: 'insideLeft' }}
          />
          <Tooltip 
            formatter={(value) => [`${(Number(value) * 1000).toFixed(0)}`, 'GDP']}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Line 
            type="monotone" 
            dataKey="gdp_k" 
            stroke="#22c55e" 
            strokeWidth={2}
            dot={false}
            name="GDP"
          />
        </LineChart>
      </ResponsiveContainer>
    </div>
  );
}

export function WageChart({ data, title = 'Average Wages' }: ChartProps) {
  const chartData = data.map((d) => ({
    ...d,
    year: d.step / 12,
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
            domain={['auto', 'auto']}
            label={{ value: 'Wage', angle: -90, position: 'insideLeft' }}
          />
          <Tooltip 
            formatter={(value) => [`$${Number(value).toFixed(2)}`, 'Avg Wage']}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Line 
            type="monotone" 
            dataKey="avg_wage" 
            stroke="#3b82f6" 
            strokeWidth={2}
            dot={false}
            name="Avg Wage"
          />
        </LineChart>
      </ResponsiveContainer>
    </div>
  );
}

export function PriceChart({ data, title = 'Average Prices' }: ChartProps) {
  const chartData = data.map((d) => ({
    ...d,
    year: d.step / 12,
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
            domain={['auto', 'auto']}
            label={{ value: 'Price', angle: -90, position: 'insideLeft' }}
          />
          <Tooltip 
            formatter={(value) => [`$${Number(value).toFixed(2)}`, 'Avg Price']}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Line 
            type="monotone" 
            dataKey="avg_price" 
            stroke="#f59e0b" 
            strokeWidth={2}
            dot={false}
            name="Avg Price"
          />
        </LineChart>
      </ResponsiveContainer>
    </div>
  );
}

export function InflationChart({ data, title = 'Monthly Inflation Rate' }: ChartProps) {
  const chartData = data.map((d) => ({
    ...d,
    year: d.step / 12,
    inflation_pct: d.inflation * 100,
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
            tickFormatter={(v) => `${v.toFixed(1)}%`}
            label={{ value: 'Inflation %', angle: -90, position: 'insideLeft' }}
          />
          <Tooltip 
            formatter={(value) => [`${Number(value).toFixed(2)}%`, 'Inflation']}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Bar 
            dataKey="inflation_pct" 
            fill="#8b5cf6" 
            name="Inflation"
          />
        </ComposedChart>
      </ResponsiveContainer>
    </div>
  );
}

export function InventoryChart({ data, title = 'Total Inventory' }: ChartProps) {
  const chartData = data.map((d) => ({
    ...d,
    year: d.step / 12,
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
            label={{ value: 'Inventory', angle: -90, position: 'insideLeft' }}
          />
          <Tooltip 
            formatter={(value) => [Number(value ?? 0).toFixed(0), 'Inventory']}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Area 
            type="monotone" 
            dataKey="total_inventory" 
            stroke="#06b6d4" 
            fill="#cffafe" 
            name="Inventory"
          />
        </AreaChart>
      </ResponsiveContainer>
    </div>
  );
}

export function CreditChart({ data, title = 'Bank Loans & Bad Debt' }: ChartProps) {
  const chartData = data.map((d) => ({
    ...d,
    year: d.step / 12,
    loans_k: d.bank_loans / 1000,
    bad_debt_k: d.bad_debt / 1000,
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
            label={{ value: 'Amount (thousands)', angle: -90, position: 'insideLeft' }}
          />
          <Tooltip 
            formatter={(value) => [`${(Number(value) * 1000).toFixed(0)}`, '']}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          <Line 
            type="monotone" 
            dataKey="loans_k" 
            stroke="#3b82f6" 
            strokeWidth={2}
            dot={false}
            name="Outstanding Loans"
          />
          <Line 
            type="monotone" 
            dataKey="bad_debt_k" 
            stroke="#ef4444" 
            strokeWidth={2}
            dot={false}
            name="Bad Debt"
          />
        </LineChart>
      </ResponsiveContainer>
    </div>
  );
}

export function ProfitMarginChart({ data, title = 'Average Profit Margin' }: ChartProps) {
  const chartData = data.map((d) => ({
    ...d,
    year: d.step / 12,
    margin_pct: d.avg_profit_margin * 100,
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
            tickFormatter={(v) => `${v.toFixed(0)}%`}
            label={{ value: 'Profit Margin %', angle: -90, position: 'insideLeft' }}
          />
          <Tooltip 
            formatter={(value) => [`${Number(value).toFixed(1)}%`, 'Margin']}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Line 
            type="monotone" 
            dataKey="margin_pct" 
            stroke="#10b981" 
            strokeWidth={2}
            dot={false}
            name="Profit Margin"
          />
        </LineChart>
      </ResponsiveContainer>
    </div>
  );
}

export function ProductivityChart({ data, title = 'Average Productivity' }: ChartProps) {
  const chartData = data.map((d) => ({
    ...d,
    year: d.step / 12,
    productivity: d.avg_productivity || 1.0,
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
            domain={['auto', 'auto']}
            label={{ value: 'Productivity', angle: -90, position: 'insideLeft' }}
          />
          <Tooltip 
            formatter={(value) => [`${Number(value).toFixed(3)}`, 'Productivity']}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Line 
            type="monotone" 
            dataKey="productivity" 
            stroke="#8b5cf6" 
            strokeWidth={2}
            dot={false}
            name="Productivity"
          />
        </LineChart>
      </ResponsiveContainer>
    </div>
  );
}

export function CapacityUtilChart({ data, title = 'Capacity Utilization' }: ChartProps) {
  const chartData = data.map((d) => ({
    ...d,
    year: d.step / 12,
    capacity_pct: (d.avg_capacity_utilization || 0) * 100,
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
            tickFormatter={(v) => `${v}%`}
            domain={[0, 100]}
            label={{ value: 'Utilization %', angle: -90, position: 'insideLeft' }}
          />
          <Tooltip 
            formatter={(value) => [`${Number(value).toFixed(1)}%`, 'Capacity']}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Area 
            type="monotone" 
            dataKey="capacity_pct" 
            stroke="#f59e0b" 
            fill="#fef3c7"
            strokeWidth={2}
            name="Capacity Utilization"
          />
        </AreaChart>
      </ResponsiveContainer>
    </div>
  );
}

export function InventoryMonthsChart({ data, title = 'Inventory Coverage (Months)' }: ChartProps) {
  const chartData = data.map((d) => ({
    ...d,
    year: d.step / 12,
    months: d.inventory_months || 0,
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
            domain={[0, 'auto']}
            label={{ value: 'Months', angle: -90, position: 'insideLeft' }}
          />
          <Tooltip 
            formatter={(value) => [`${Number(value).toFixed(1)} months`, 'Inventory']}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Area 
            type="monotone" 
            dataKey="months" 
            stroke="#06b6d4" 
            fill="#cffafe"
            strokeWidth={2}
            name="Inventory Coverage"
          />
          {/* Reference line at 2 months (target) */}
          <Line 
            type="monotone"
            dataKey={() => 2}
            stroke="#94a3b8"
            strokeDasharray="5 5"
            dot={false}
            name="Target (2mo)"
          />
        </ComposedChart>
      </ResponsiveContainer>
    </div>
  );
}

export function MarkupChart({ data, title = 'Average Markup' }: ChartProps) {
  const chartData = data.map((d) => ({
    ...d,
    year: d.step / 12,
    markup_pct: (d.avg_markup || 0.2) * 100,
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
            tickFormatter={(v) => `${v}%`}
            domain={[0, 50]}
            label={{ value: 'Markup %', angle: -90, position: 'insideLeft' }}
          />
          <Tooltip 
            formatter={(value) => [`${Number(value).toFixed(1)}%`, 'Markup']}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Line 
            type="monotone" 
            dataKey="markup_pct" 
            stroke="#ec4899" 
            strokeWidth={2}
            dot={false}
            name="Avg Markup"
          />
        </LineChart>
      </ResponsiveContainer>
    </div>
  );
}

export function WealthChart({ data, title = 'Wealth & Cash' }: ChartProps) {
  const chartData = data.map((d) => ({
    ...d,
    year: d.step / 12,
    hh_wealth_k: (d.total_household_wealth || 0) / 1000,
    firm_cash_k: (d.total_firm_cash || 0) / 1000,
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
            label={{ value: 'Amount (thousands)', angle: -90, position: 'insideLeft' }}
          />
          <Tooltip 
            formatter={(value) => [`${Number(value).toFixed(0)}k`, '']}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          <Line 
            type="monotone" 
            dataKey="hh_wealth_k" 
            stroke="#3b82f6" 
            strokeWidth={2}
            dot={false}
            name="Household Wealth"
          />
          <Line 
            type="monotone" 
            dataKey="firm_cash_k" 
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

export function GovernmentChart({ data, title = 'Government Finances' }: ChartProps) {
  const chartData = data.map((d) => ({
    ...d,
    year: d.step / 12,
    spending_k: (d.government_spending || 0) / 1000,
    revenue_k: (d.government_revenue || 0) / 1000,
    debt_k: (d.government_debt || 0) / 1000,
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
            label={{ value: 'Amount (thousands)', angle: -90, position: 'insideLeft' }}
          />
          <Tooltip 
            formatter={(value) => [`${Number(value).toFixed(1)}k`, '']}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          <Line 
            type="monotone" 
            dataKey="spending_k" 
            stroke="#ef4444" 
            strokeWidth={2}
            dot={false}
            name="Spending"
          />
          <Line 
            type="monotone" 
            dataKey="revenue_k" 
            stroke="#22c55e" 
            strokeWidth={2}
            dot={false}
            name="Revenue"
          />
          <Line 
            type="monotone" 
            dataKey="debt_k" 
            stroke="#6b7280" 
            strokeWidth={2}
            dot={false}
            name="Debt"
          />
        </LineChart>
      </ResponsiveContainer>
    </div>
  );
}

export function ConsumptionRateChart({ data, title = 'Consumption Rate' }: ChartProps) {
  const chartData = data.map((d) => ({
    ...d,
    year: d.step / 12,
    rate_pct: (d.consumption_rate || 0) * 100,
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
            tickFormatter={(v) => `${v}%`}
            domain={[0, 150]}
            label={{ value: 'Consumption/Income %', angle: -90, position: 'insideLeft' }}
          />
          <Tooltip 
            formatter={(value) => [`${Number(value).toFixed(1)}%`, 'Consumption Rate']}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Line 
            type="monotone" 
            dataKey="rate_pct" 
            stroke="#f97316" 
            strokeWidth={2}
            dot={false}
            name="Consumption Rate"
          />
        </LineChart>
      </ResponsiveContainer>
    </div>
  );
}
