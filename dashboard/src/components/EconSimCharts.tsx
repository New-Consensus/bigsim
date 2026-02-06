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
  ReferenceArea,
  ReferenceLine,
} from 'recharts';
import { StepMetrics } from '@/lib/econsim-api';
import { ChartCard } from './ChartCard';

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
    <ChartCard title={title} data={chartData} columns={['year', 'unemployment_pct']}>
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
    </ChartCard>
  );
}

export function GDPChart({ data, title = 'GDP Over Time' }: ChartProps) {
  const chartData = data.map((d) => ({
    ...d,
    year: d.step / 12,
    gdp_k: d.gdp / 1000,
  }));

  return (
    <ChartCard title={title} data={chartData} columns={['year', 'gdp_k']}>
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
    </ChartCard>
  );
}

export function WageChart({ data, title = 'Average Wages' }: ChartProps) {
  const chartData = data.map((d) => ({
    ...d,
    year: d.step / 12,
  }));

  return (
    <ChartCard title={title} data={chartData} columns={['year', 'avg_wage']}>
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
    </ChartCard>
  );
}

export function PriceChart({ data, title = 'Average Prices' }: ChartProps) {
  const chartData = data.map((d) => ({
    ...d,
    year: d.step / 12,
  }));

  return (
    <ChartCard title={title} data={chartData} columns={['year', 'avg_price']}>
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
    </ChartCard>
  );
}

export function InflationChart({ data, title = 'Monthly Inflation Rate' }: ChartProps) {
  const chartData = data.map((d) => ({
    ...d,
    year: d.step / 12,
    inflation_pct: d.inflation * 100,
  }));

  return (
    <ChartCard title={title} data={chartData} columns={['year', 'inflation_pct']}>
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
    </ChartCard>
  );
}

export function InventoryChart({ data, title = 'Total Inventory' }: ChartProps) {
  const chartData = data.map((d) => ({
    ...d,
    year: d.step / 12,
  }));

  return (
    <ChartCard title={title} data={chartData} columns={['year', 'total_inventory']}>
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
    </ChartCard>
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
    <ChartCard title={title} data={chartData} columns={['year', 'loans_k', 'bad_debt_k']}>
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
    </ChartCard>
  );
}

export function ProfitMarginChart({ data, title = 'Average Profit Margin' }: ChartProps) {
  const chartData = data.map((d) => ({
    ...d,
    year: d.step / 12,
    margin_pct: d.avg_profit_margin * 100,
  }));

  return (
    <ChartCard title={title} data={chartData} columns={['year', 'margin_pct']}>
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
    </ChartCard>
  );
}

export function ProductivityChart({ data, title = 'Average Productivity' }: ChartProps) {
  const chartData = data.map((d) => ({
    ...d,
    year: d.step / 12,
    productivity: d.avg_productivity || 1.0,
  }));

  return (
    <ChartCard title={title} data={chartData} columns={['year', 'productivity']}>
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
    </ChartCard>
  );
}

export function CapacityUtilChart({ data, title = 'Capacity Utilization' }: ChartProps) {
  const chartData = data.map((d) => ({
    ...d,
    year: d.step / 12,
    capacity_pct: (d.avg_capacity_utilization || 0) * 100,
  }));

  return (
    <ChartCard title={title} data={chartData} columns={['year', 'capacity_pct']}>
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
    </ChartCard>
  );
}

export function InventoryMonthsChart({ data, title = 'Inventory Coverage (Months)' }: ChartProps) {
  const chartData = data.map((d) => ({
    ...d,
    year: d.step / 12,
    months: d.inventory_months || 0,
  }));

  return (
    <ChartCard title={title} data={chartData} columns={['year', 'months']}>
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
    </ChartCard>
  );
}

export function MarkupChart({ data, title = 'Average Markup' }: ChartProps) {
  const chartData = data.map((d) => ({
    ...d,
    year: d.step / 12,
    markup_pct: (d.avg_markup || 0.2) * 100,
  }));

  return (
    <ChartCard title={title} data={chartData} columns={['year', 'markup_pct']}>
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
    </ChartCard>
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
    <ChartCard title={title} data={chartData} columns={['year', 'hh_wealth_k', 'firm_cash_k']}>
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
    </ChartCard>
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
    <ChartCard title={title} data={chartData} columns={['year', 'spending_k', 'revenue_k', 'debt_k']}>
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
    </ChartCard>
  );
}

export function ConsumptionRateChart({ data, title = 'Consumption Rate' }: ChartProps) {
  const chartData = data.map((d) => ({
    ...d,
    year: d.step / 12,
    rate_pct: (d.consumption_rate || 0) * 100,
  }));

  return (
    <ChartCard title={title} data={chartData} columns={['year', 'rate_pct']}>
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
    </ChartCard>
  );
}

// ============================================================================
// NEW CHARTS: Stock Market, Housing Market, Fed Policy, Banking, Govt Debt/GDP
// ============================================================================

// Helper: compute bubble/crash shading regions from boolean arrays
function computeShadingRegions(data: { year: number; isBubble: boolean; isCrashing: boolean }[]) {
  const bubbleRegions: { x1: number; x2: number }[] = [];
  const crashRegions: { x1: number; x2: number }[] = [];

  let bubbleStart: number | null = null;
  let crashStart: number | null = null;

  for (const d of data) {
    if (d.isBubble && bubbleStart === null) bubbleStart = d.year;
    if (!d.isBubble && bubbleStart !== null) {
      bubbleRegions.push({ x1: bubbleStart, x2: d.year });
      bubbleStart = null;
    }
    if (d.isCrashing && crashStart === null) crashStart = d.year;
    if (!d.isCrashing && crashStart !== null) {
      crashRegions.push({ x1: crashStart, x2: d.year });
      crashStart = null;
    }
  }
  // Close any open regions
  if (bubbleStart !== null && data.length > 0) bubbleRegions.push({ x1: bubbleStart, x2: data[data.length - 1].year });
  if (crashStart !== null && data.length > 0) crashRegions.push({ x1: crashStart, x2: data[data.length - 1].year });

  return { bubbleRegions, crashRegions };
}

export function StockMarketChart({ data, title = 'Stock Market: Index & P/E Ratio' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    stock_index: d.stock_index ?? 100,
    pe_ratio: d.stock_pe_ratio ?? 17,
    isBubble: !!d.stock_is_bubble,
    isCrashing: !!d.stock_is_crashing,
  }));

  const { bubbleRegions, crashRegions } = computeShadingRegions(chartData);

  return (
    <ChartCard title={title} data={chartData} columns={['year', 'stock_index', 'pe_ratio']}>
      <ResponsiveContainer width="100%" height={350}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis yAxisId="left" label={{ value: 'Stock Index', angle: -90, position: 'insideLeft' }} />
          <YAxis yAxisId="right" orientation="right" label={{ value: 'P/E Ratio', angle: 90, position: 'insideRight' }} />
          <Tooltip
            formatter={(value, name) => [
              `${Number(value).toFixed(1)}`,
              name,
            ]}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          {bubbleRegions.map((r, i) => (
            <ReferenceArea key={`bubble-${i}`} yAxisId="left" x1={r.x1} x2={r.x2} fill="#fbbf24" fillOpacity={0.15} label={{ value: '🫧', position: 'insideTop' }} />
          ))}
          {crashRegions.map((r, i) => (
            <ReferenceArea key={`crash-${i}`} yAxisId="left" x1={r.x1} x2={r.x2} fill="#ef4444" fillOpacity={0.15} label={{ value: '📉', position: 'insideTop' }} />
          ))}
          <Line yAxisId="left" type="monotone" dataKey="stock_index" stroke="#3b82f6" strokeWidth={2} dot={false} name="Stock Index" />
          <Line yAxisId="right" type="monotone" dataKey="pe_ratio" stroke="#f59e0b" strokeWidth={1.5} dot={false} name="P/E Ratio" />
          <ReferenceLine yAxisId="right" y={17} stroke="#94a3b8" strokeDasharray="5 5" label={{ value: 'Fair P/E', position: 'right' }} />
        </ComposedChart>
      </ResponsiveContainer>
    </ChartCard>
  );
}

export function HousingMarketChart({ data, title = 'Housing Market: Home Prices & Price-to-Income' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    home_price_index: d.home_price_index ?? 100,
    price_to_income: d.home_price_to_income ?? 3.5,
    homeownership_pct: (d.homeownership_rate ?? 0.65) * 100,
    isBubble: !!d.home_is_bubble,
    isCrashing: !!d.home_is_crashing,
  }));

  const { bubbleRegions, crashRegions } = computeShadingRegions(chartData);

  return (
    <ChartCard title={title} data={chartData} columns={['year', 'home_price_index', 'price_to_income', 'homeownership_pct']}>
      <ResponsiveContainer width="100%" height={350}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis yAxisId="left" label={{ value: 'Home Price Index', angle: -90, position: 'insideLeft' }} />
          <YAxis yAxisId="right" orientation="right" label={{ value: 'Price/Income', angle: 90, position: 'insideRight' }} />
          <Tooltip
            formatter={(value, name) => {
              if (name === 'Homeownership') return [`${Number(value).toFixed(1)}%`, name];
              return [Number(value).toFixed(2), name];
            }}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          {bubbleRegions.map((r, i) => (
            <ReferenceArea key={`hbubble-${i}`} yAxisId="left" x1={r.x1} x2={r.x2} fill="#fbbf24" fillOpacity={0.15} />
          ))}
          {crashRegions.map((r, i) => (
            <ReferenceArea key={`hcrash-${i}`} yAxisId="left" x1={r.x1} x2={r.x2} fill="#ef4444" fillOpacity={0.15} />
          ))}
          <Line yAxisId="left" type="monotone" dataKey="home_price_index" stroke="#10b981" strokeWidth={2} dot={false} name="Home Price Index" />
          <Line yAxisId="right" type="monotone" dataKey="price_to_income" stroke="#8b5cf6" strokeWidth={1.5} dot={false} name="Price-to-Income" />
          <ReferenceLine yAxisId="right" y={3.5} stroke="#94a3b8" strokeDasharray="5 5" label={{ value: 'Fair P/I', position: 'right' }} />
        </ComposedChart>
      </ResponsiveContainer>
    </ChartCard>
  );
}

export function FedPolicyChart({ data, title = 'Fed Policy: Interest Rates' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    fed_rate_pct: (d.fed_funds_rate ?? 0.05) * 100,
    mortgage_rate_pct: (d.mortgage_rate ?? 0.065) * 100,
    corporate_rate_pct: (d.corporate_rate ?? 0.07) * 100,
    isCrisis: !!d.fed_is_crisis_mode,
    isQE: !!d.fed_is_qe_active,
  }));

  // Crisis mode shading
  const crisisRegions: { x1: number; x2: number }[] = [];
  let crisisStart: number | null = null;
  for (const d of chartData) {
    if (d.isCrisis && crisisStart === null) crisisStart = d.year;
    if (!d.isCrisis && crisisStart !== null) {
      crisisRegions.push({ x1: crisisStart, x2: d.year });
      crisisStart = null;
    }
  }
  if (crisisStart !== null && chartData.length > 0) crisisRegions.push({ x1: crisisStart, x2: chartData[chartData.length - 1].year });

  return (
    <ChartCard title={title} data={chartData} columns={['year', 'fed_rate_pct', 'mortgage_rate_pct', 'corporate_rate_pct']}>
      <ResponsiveContainer width="100%" height={350}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis tickFormatter={(v) => `${v.toFixed(1)}%`} label={{ value: 'Rate %', angle: -90, position: 'insideLeft' }} />
          <Tooltip
            formatter={(value, name) => [`${Number(value).toFixed(2)}%`, name]}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          {crisisRegions.map((r, i) => (
            <ReferenceArea key={`crisis-${i}`} x1={r.x1} x2={r.x2} fill="#ef4444" fillOpacity={0.1} label={{ value: '🚨 Crisis', position: 'insideTop' }} />
          ))}
          <Line type="monotone" dataKey="fed_rate_pct" stroke="#ef4444" strokeWidth={2} dot={false} name="Fed Funds Rate" />
          <Line type="monotone" dataKey="mortgage_rate_pct" stroke="#3b82f6" strokeWidth={1.5} dot={false} name="Mortgage Rate" />
          <Line type="monotone" dataKey="corporate_rate_pct" stroke="#8b5cf6" strokeWidth={1.5} dot={false} name="Corporate Rate" />
        </ComposedChart>
      </ResponsiveContainer>
    </ChartCard>
  );
}

export function BankingHealthChart({ data, title = 'Banking: Capital Ratio & Credit Multiplier' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    capital_ratio_pct: (d.banking_avg_capital_ratio ?? 0.1) * 100,
    credit_multiplier: d.banking_credit_multiplier ?? 1.0,
    insolvent: d.banking_insolvent_count ?? 0,
    stressed: d.banking_stressed_count ?? 0,
  }));

  return (
    <ChartCard title={title} data={chartData} columns={['year', 'capital_ratio_pct', 'credit_multiplier']}>
      <ResponsiveContainer width="100%" height={350}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis yAxisId="left" tickFormatter={(v) => `${v.toFixed(0)}%`} label={{ value: 'Capital Ratio %', angle: -90, position: 'insideLeft' }} />
          <YAxis yAxisId="right" orientation="right" domain={[0, 'auto']} label={{ value: 'Credit Multiplier', angle: 90, position: 'insideRight' }} />
          <Tooltip
            formatter={(value, name) => {
              if (name === 'Capital Ratio') return [`${Number(value).toFixed(1)}%`, name];
              return [Number(value).toFixed(2), name];
            }}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          <ReferenceLine yAxisId="left" y={8} stroke="#ef4444" strokeDasharray="5 5" label={{ value: 'Min (8%)', position: 'right' }} />
          <Area yAxisId="left" type="monotone" dataKey="capital_ratio_pct" stroke="#10b981" fill="#d1fae5" strokeWidth={2} name="Capital Ratio" />
          <Line yAxisId="right" type="monotone" dataKey="credit_multiplier" stroke="#3b82f6" strokeWidth={2} dot={false} name="Credit Multiplier" />
        </ComposedChart>
      </ResponsiveContainer>
    </ChartCard>
  );
}

export function DebtGDPRatioChart({ data, title = 'Government Debt / GDP Ratio' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    debt_gdp_pct: d.gdp > 0 ? ((d.government_debt ?? 0) / (d.gdp * 12)) * 100 : 0,
    spending_k: (d.government_spending ?? 0) / 1000,
    revenue_k: (d.government_revenue ?? 0) / 1000,
  }));

  return (
    <ChartCard title={title} data={chartData} columns={['year', 'debt_gdp_pct']}>
      <ResponsiveContainer width="100%" height={300}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis tickFormatter={(v) => `${v.toFixed(0)}%`} label={{ value: 'Debt/GDP %', angle: -90, position: 'insideLeft' }} />
          <Tooltip
            formatter={(value) => [`${Number(value).toFixed(1)}%`, 'Debt/GDP']}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Area type="monotone" dataKey="debt_gdp_pct" stroke="#6b7280" fill="#e5e7eb" strokeWidth={2} name="Debt/GDP Ratio" />
          <ReferenceLine y={100} stroke="#ef4444" strokeDasharray="5 5" label={{ value: '100%', position: 'right' }} />
          <ReferenceLine y={60} stroke="#f59e0b" strokeDasharray="5 5" label={{ value: '60%', position: 'right' }} />
        </ComposedChart>
      </ResponsiveContainer>
    </ChartCard>
  );
}
