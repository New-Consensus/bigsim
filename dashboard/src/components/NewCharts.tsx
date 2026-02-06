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

// ============================================================================
// Chart 1: HomeownershipChart
// ============================================================================
export function HomeownershipChart({ data, title = 'Homeownership Rate' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    homeownership_pct: (d.homeownership_rate ?? 0) * 100,
  }));

  return (
    <ChartCard title={title} data={chartData} columns={['year', 'homeownership_pct']}>
      <ResponsiveContainer width="100%" height={300}>
        <LineChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis
            dataKey="year"
            tickFormatter={(v) => `${v.toFixed(0)}y`}
          />
          <YAxis
            tickFormatter={(v) => `${v}%`}
            domain={[0, 100]}
            label={{ value: 'Homeownership %', angle: -90, position: 'insideLeft' }}
          />
          <Tooltip
            formatter={(value) => [`${Number(value).toFixed(1)}%`, 'Homeownership']}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <ReferenceLine y={65} stroke="#94a3b8" strokeDasharray="5 5" label={{ value: 'US Average', position: 'right' }} />
          <Line
            type="monotone"
            dataKey="homeownership_pct"
            stroke="#3b82f6"
            strokeWidth={2}
            dot={false}
            name="Homeownership"
          />
        </LineChart>
      </ResponsiveContainer>
    </ChartCard>
  );
}

// ============================================================================
// Chart 2: MortgageHealthChart
// ============================================================================
export function MortgageHealthChart({ data, title = 'Mortgage Health' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    avg_ltv_pct: (d.avg_ltv ?? 0) * 100,
    mortgage_rate_pct: (d.mortgage_rate ?? 0) * 100,
    foreclosures: d.foreclosures_this_month ?? 0,
  }));

  return (
    <ChartCard title={title} data={chartData} columns={['year', 'avg_ltv_pct', 'mortgage_rate_pct', 'foreclosures']}>
      <ResponsiveContainer width="100%" height={300}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis
            yAxisId="left"
            tickFormatter={(v) => `${v}%`}
            label={{ value: 'LTV / Rate %', angle: -90, position: 'insideLeft' }}
          />
          <YAxis
            yAxisId="right"
            orientation="right"
            label={{ value: 'Foreclosures', angle: 90, position: 'insideRight' }}
          />
          <Tooltip
            formatter={(value, name) => {
              if (name === 'Foreclosures') return [Number(value).toFixed(0), name];
              return [`${Number(value).toFixed(1)}%`, name];
            }}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          <Line
            yAxisId="left"
            type="monotone"
            dataKey="avg_ltv_pct"
            stroke="#3b82f6"
            strokeWidth={2}
            dot={false}
            name="Avg LTV"
          />
          <Line
            yAxisId="left"
            type="monotone"
            dataKey="mortgage_rate_pct"
            stroke="#8b5cf6"
            strokeWidth={1.5}
            strokeDasharray="5 5"
            dot={false}
            name="Mortgage Rate"
          />
          <Bar
            yAxisId="right"
            dataKey="foreclosures"
            fill="#ef4444"
            name="Foreclosures"
          />
        </ComposedChart>
      </ResponsiveContainer>
    </ChartCard>
  );
}

// ============================================================================
// Chart 3: HomePriceToIncomeChart
// ============================================================================

// Helper: compute bubble shading regions from boolean flag
function computeBubbleRegions(data: { year: number; isBubble: boolean }[]) {
  const regions: { x1: number; x2: number }[] = [];
  let start: number | null = null;
  for (const d of data) {
    if (d.isBubble && start === null) start = d.year;
    if (!d.isBubble && start !== null) {
      regions.push({ x1: start, x2: d.year });
      start = null;
    }
  }
  if (start !== null && data.length > 0) {
    regions.push({ x1: start, x2: data[data.length - 1].year });
  }
  return regions;
}

export function HomePriceToIncomeChart({ data, title = 'Home Price-to-Income Ratio' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    price_to_income: d.home_price_to_income ?? 3.5,
    isBubble: !!d.home_is_bubble,
  }));

  const bubbleRegions = computeBubbleRegions(chartData);

  // Find Y domain max for the ReferenceArea ceiling
  const maxY = Math.max(10, ...chartData.map((d) => d.price_to_income));

  return (
    <ChartCard title={title} data={chartData} columns={['year', 'price_to_income']}>
      <ResponsiveContainer width="100%" height={300}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis
            domain={[0, 'auto']}
            label={{ value: 'Price / Income', angle: -90, position: 'insideLeft' }}
          />
          <Tooltip
            formatter={(value) => [Number(value).toFixed(2), 'Price/Income']}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          {/* Bubble risk zone above 5.0 */}
          <ReferenceArea y1={5.0} y2={maxY} fill="#ef4444" fillOpacity={0.08} label={{ value: 'Bubble Risk', position: 'insideTopRight' }} />
          {/* Shade home_is_bubble periods */}
          {bubbleRegions.map((r, i) => (
            <ReferenceArea key={`hbubble-${i}`} x1={r.x1} x2={r.x2} fill="#fbbf24" fillOpacity={0.15} label={{ value: '🫧', position: 'insideTop' }} />
          ))}
          <ReferenceLine y={3.5} stroke="#94a3b8" strokeDasharray="5 5" label={{ value: 'Historical Average', position: 'right' }} />
          <Line
            type="monotone"
            dataKey="price_to_income"
            stroke="#8b5cf6"
            strokeWidth={2}
            dot={false}
            name="Price/Income"
          />
        </ComposedChart>
      </ResponsiveContainer>
    </ChartCard>
  );
}

// ============================================================================
// Chart 4: FirmDistressChart
// ============================================================================
export function FirmDistressChart({ data, title = 'Firm Distress & Insolvencies' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    insolvencies: d.insolvencies_this_month ?? 0,
    firms_in_distress: d.firms_in_distress ?? 0,
    debt_defaults: d.debt_defaults_this_month ?? 0,
  }));

  return (
    <ChartCard title={title} data={chartData} columns={['year', 'insolvencies', 'firms_in_distress', 'debt_defaults']}>
      <ResponsiveContainer width="100%" height={300}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis label={{ value: 'Count', angle: -90, position: 'insideLeft' }} />
          <Tooltip
            formatter={(value, name) => [Number(value).toFixed(0), name]}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          <Bar
            dataKey="insolvencies"
            fill="#ef4444"
            stackId="distress"
            name="Insolvencies"
          />
          <Bar
            dataKey="debt_defaults"
            fill="#991b1b"
            stackId="distress"
            name="Debt Defaults"
          />
          <Line
            type="monotone"
            dataKey="firms_in_distress"
            stroke="#f97316"
            strokeWidth={2}
            dot={false}
            name="Firms in Distress"
          />
        </ComposedChart>
      </ResponsiveContainer>
    </ChartCard>
  );
}

// ============================================================================
// Chart 5: FirmDebtHealthChart
// ============================================================================
export function FirmDebtHealthChart({ data, title = 'Firm Debt Health' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    avg_debt_to_revenue: d.avg_debt_to_revenue ?? 0,
    total_firm_debt_k: (d.total_firm_debt ?? 0) / 1000,
  }));

  return (
    <ChartCard title={title} data={chartData} columns={['year', 'avg_debt_to_revenue', 'total_firm_debt_k']}>
      <ResponsiveContainer width="100%" height={300}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis
            yAxisId="left"
            label={{ value: 'Debt/Revenue', angle: -90, position: 'insideLeft' }}
          />
          <YAxis
            yAxisId="right"
            orientation="right"
            tickFormatter={(v) => `${v.toFixed(0)}k`}
            label={{ value: 'Total Debt (k)', angle: 90, position: 'insideRight' }}
          />
          <Tooltip
            formatter={(value, name) => {
              if (name === 'Total Firm Debt') return [`${Number(value).toFixed(0)}k`, name];
              return [Number(value).toFixed(2), name];
            }}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          <Line
            yAxisId="left"
            type="monotone"
            dataKey="avg_debt_to_revenue"
            stroke="#3b82f6"
            strokeWidth={2}
            dot={false}
            name="Avg Debt/Revenue"
          />
          <Area
            yAxisId="right"
            type="monotone"
            dataKey="total_firm_debt_k"
            stroke="#06b6d4"
            fill="#cffafe"
            strokeWidth={1.5}
            name="Total Firm Debt"
          />
        </ComposedChart>
      </ResponsiveContainer>
    </ChartCard>
  );
}

// ============================================================================
// Chart 6: WealthInequalityChart
// ============================================================================
export function WealthInequalityChart({ data, title = 'Investment Wealth: Rich vs Poor' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    avg_gain_q5: d.avg_gain_q5 ?? 0,
    avg_gain_q1: d.avg_gain_q1 ?? 0,
    pct_underwater: (d.pct_underwater ?? 0) * 100,
  }));

  return (
    <ChartCard title={title} data={chartData} columns={['year', 'avg_gain_q5', 'avg_gain_q1', 'pct_underwater']}>
      <ResponsiveContainer width="100%" height={300}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis
            yAxisId="left"
            label={{ value: 'Avg Gain ($)', angle: -90, position: 'insideLeft' }}
          />
          <YAxis
            yAxisId="right"
            orientation="right"
            tickFormatter={(v) => `${v}%`}
            label={{ value: '% Underwater', angle: 90, position: 'insideRight' }}
          />
          <Tooltip
            formatter={(value, name) => {
              if (name === '% Underwater') return [`${Number(value).toFixed(1)}%`, name];
              return [`$${Number(value).toFixed(0)}`, name];
            }}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          <Area
            yAxisId="right"
            type="monotone"
            dataKey="pct_underwater"
            stroke="#ef4444"
            fill="#ef4444"
            fillOpacity={0.15}
            strokeWidth={1}
            name="% Underwater"
          />
          <Line
            yAxisId="left"
            type="monotone"
            dataKey="avg_gain_q5"
            stroke="#eab308"
            strokeWidth={2}
            dot={false}
            name="Top 20%"
          />
          <Line
            yAxisId="left"
            type="monotone"
            dataKey="avg_gain_q1"
            stroke="#3b82f6"
            strokeWidth={2}
            dot={false}
            name="Bottom 20%"
          />
        </ComposedChart>
      </ResponsiveContainer>
    </ChartCard>
  );
}

// ============================================================================
// Chart 7: ShareholderChart
// ============================================================================
export function ShareholderChart({ data, title = 'Shareholders & Unrealized Gains' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    n_shareholders: d.n_shareholders ?? 0,
    total_unrealized_gain_k: (d.total_unrealized_gain ?? 0) / 1000,
  }));

  return (
    <ChartCard title={title} data={chartData} columns={['year', 'n_shareholders', 'total_unrealized_gain_k']}>
      <ResponsiveContainer width="100%" height={300}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis
            yAxisId="left"
            label={{ value: 'Shareholders', angle: -90, position: 'insideLeft' }}
          />
          <YAxis
            yAxisId="right"
            orientation="right"
            tickFormatter={(v) => `${v.toFixed(0)}k`}
            label={{ value: 'Unrealized Gain (k)', angle: 90, position: 'insideRight' }}
          />
          <Tooltip
            formatter={(value, name) => {
              if (name === 'Unrealized Gain') return [`${Number(value).toFixed(1)}k`, name];
              return [Number(value).toFixed(0), name];
            }}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          <Area
            yAxisId="left"
            type="monotone"
            dataKey="n_shareholders"
            stroke="#3b82f6"
            fill="#93c5fd"
            fillOpacity={0.4}
            strokeWidth={1.5}
            name="Shareholders"
          />
          <Line
            yAxisId="right"
            type="monotone"
            dataKey="total_unrealized_gain_k"
            stroke="#10b981"
            strokeWidth={2}
            dot={false}
            name="Unrealized Gain"
          />
        </ComposedChart>
      </ResponsiveContainer>
    </ChartCard>
  );
}
