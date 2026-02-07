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
  AreaChart,
  ComposedChart,
  Bar,
  ReferenceLine,
  ReferenceArea,
} from 'recharts';
import { StepMetrics } from '@/lib/econsim-api';
import { ChartCard } from './ChartCard';

interface ChartProps {
  data: StepMetrics[];
  title?: string;
}

// ============================================================================
// 1. LABOR FORCE STATUS CHART
//    U-3 and U-6 as lines, caregivers and discouraged as stacked areas,
//    labor force participation as a secondary line on the right axis.
// ============================================================================

export function LaborForceStatusChart({ data, title = 'Labor Force Status' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    u3_pct: (d.unemployment_rate_u3 ?? 0) * 100,
    u6_pct: (d.unemployment_rate_u6 ?? 0) * 100,
    lfpr_pct: (d.labor_force_participation ?? 0) * 100,
    n_caregivers: d.n_caregivers ?? 0,
    n_discouraged: d.n_discouraged ?? 0,
  }));

  return (
    <ChartCard
      title={title}
      data={chartData}
      columns={['year', 'u3_pct', 'u6_pct', 'lfpr_pct', 'n_caregivers', 'n_discouraged']}
      subtitle="U-3 (official) and U-6 (broad) unemployment rates. Right axis: labor force participation. Stacked areas: non-participants."
    >
      <ResponsiveContainer width="100%" height={350}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis
            yAxisId="left"
            tickFormatter={(v) => `${v.toFixed(0)}%`}
            label={{ value: 'Unemployment %', angle: -90, position: 'insideLeft' }}
          />
          <YAxis
            yAxisId="right"
            orientation="right"
            tickFormatter={(v) => `${v.toFixed(0)}%`}
            domain={[0, 100]}
            label={{ value: 'LFPR %', angle: 90, position: 'insideRight' }}
          />
          <Tooltip
            formatter={(value, name) => {
              if (name === 'Caregivers' || name === 'Discouraged Workers') {
                return [Number(value).toFixed(0), name];
              }
              return [`${Number(value).toFixed(1)}%`, name];
            }}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          {/* Stacked areas for non-participants (on left axis, but count-based) */}
          <Area
            yAxisId="left"
            type="monotone"
            dataKey="n_discouraged"
            stackId="nonparticipants"
            stroke="#f97316"
            fill="#fed7aa"
            fillOpacity={0.6}
            name="Discouraged Workers"
            dot={false}
          />
          <Area
            yAxisId="left"
            type="monotone"
            dataKey="n_caregivers"
            stackId="nonparticipants"
            stroke="#a78bfa"
            fill="#ddd6fe"
            fillOpacity={0.5}
            name="Caregivers"
            dot={false}
          />
          {/* U-6 line (broader, behind U-3) */}
          <Line
            yAxisId="left"
            type="monotone"
            dataKey="u6_pct"
            stroke="#f59e0b"
            strokeWidth={2}
            strokeDasharray="5 5"
            dot={false}
            name="U-6 (Broad)"
          />
          {/* U-3 line (official) */}
          <Line
            yAxisId="left"
            type="monotone"
            dataKey="u3_pct"
            stroke="#ef4444"
            strokeWidth={2}
            dot={false}
            name="U-3 (Official)"
          />
          {/* LFPR on right axis */}
          <Line
            yAxisId="right"
            type="monotone"
            dataKey="lfpr_pct"
            stroke="#3b82f6"
            strokeWidth={2}
            dot={false}
            name="Labor Force Participation"
          />
        </ComposedChart>
      </ResponsiveContainer>
    </ChartCard>
  );
}

// ============================================================================
// 2. BUBBLE DYNAMICS CHART
//    Stock P/E ratio (left axis) and Home price-to-income (right axis),
//    with background shading for bubble and crash periods from both markets.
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
  if (bubbleStart !== null && data.length > 0) bubbleRegions.push({ x1: bubbleStart, x2: data[data.length - 1].year });
  if (crashStart !== null && data.length > 0) crashRegions.push({ x1: crashStart, x2: data[data.length - 1].year });

  return { bubbleRegions, crashRegions };
}

export function BubbleDynamicsChart({ data, title = 'Bubble Dynamics: Stocks & Housing' }: ChartProps) {
  // Prepare data with combined bubble/crash flags from both markets
  const chartData = data.map((d) => ({
    year: d.step / 12,
    stock_pe: d.stock_pe_ratio ?? 17,
    home_price_income: d.home_price_to_income ?? 3.5,
    // Combine flags: bubble in EITHER market
    isBubble: !!(d.stock_is_bubble || d.home_is_bubble),
    isCrashing: !!(d.stock_is_crashing || d.home_is_crashing),
    // Individual flags for tooltip
    stockBubble: !!d.stock_is_bubble,
    stockCrash: !!d.stock_is_crashing,
    homeBubble: !!d.home_is_bubble,
    homeCrash: !!d.home_is_crashing,
  }));

  // Stock-specific regions
  const stockData = data.map((d) => ({
    year: d.step / 12,
    isBubble: !!d.stock_is_bubble,
    isCrashing: !!d.stock_is_crashing,
  }));
  const stockRegions = computeShadingRegions(stockData);

  // Housing-specific regions
  const homeData = data.map((d) => ({
    year: d.step / 12,
    isBubble: !!d.home_is_bubble,
    isCrashing: !!d.home_is_crashing,
  }));
  const homeRegions = computeShadingRegions(homeData);

  return (
    <ChartCard
      title={title}
      data={chartData}
      columns={['year', 'stock_pe', 'home_price_income']}
      subtitle="Left: Stock P/E ratio. Right: Home price-to-income. Yellow shading: stock bubbles. Green shading: housing bubbles. Red: crashes."
    >
      <ResponsiveContainer width="100%" height={350}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis
            yAxisId="left"
            label={{ value: 'Stock P/E Ratio', angle: -90, position: 'insideLeft' }}
          />
          <YAxis
            yAxisId="right"
            orientation="right"
            label={{ value: 'Home Price / Income', angle: 90, position: 'insideRight' }}
          />
          <Tooltip
            formatter={(value, name) => [Number(value).toFixed(2), name]}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          {/* Stock bubble shading (yellow) */}
          {stockRegions.bubbleRegions.map((r, i) => (
            <ReferenceArea
              key={`sb-${i}`}
              yAxisId="left"
              x1={r.x1}
              x2={r.x2}
              fill="#fbbf24"
              fillOpacity={0.15}
              label={i === 0 ? { value: '📈 Stock Bubble', position: 'insideTop', fontSize: 10 } : undefined}
            />
          ))}
          {/* Stock crash shading (red) */}
          {stockRegions.crashRegions.map((r, i) => (
            <ReferenceArea
              key={`sc-${i}`}
              yAxisId="left"
              x1={r.x1}
              x2={r.x2}
              fill="#ef4444"
              fillOpacity={0.15}
              label={i === 0 ? { value: '📉 Crash', position: 'insideTop', fontSize: 10 } : undefined}
            />
          ))}
          {/* Housing bubble shading (teal) */}
          {homeRegions.bubbleRegions.map((r, i) => (
            <ReferenceArea
              key={`hb-${i}`}
              yAxisId="left"
              x1={r.x1}
              x2={r.x2}
              fill="#14b8a6"
              fillOpacity={0.1}
              label={i === 0 ? { value: '🏠 Housing Bubble', position: 'insideBottom', fontSize: 10 } : undefined}
            />
          ))}
          {/* Housing crash shading (dark red) */}
          {homeRegions.crashRegions.map((r, i) => (
            <ReferenceArea
              key={`hc-${i}`}
              yAxisId="left"
              x1={r.x1}
              x2={r.x2}
              fill="#dc2626"
              fillOpacity={0.1}
            />
          ))}
          {/* Reference lines for "fair" levels */}
          <ReferenceLine yAxisId="left" y={17} stroke="#94a3b8" strokeDasharray="5 5" label={{ value: 'Fair P/E', position: 'right' }} />
          <ReferenceLine yAxisId="right" y={3.5} stroke="#94a3b8" strokeDasharray="5 5" label={{ value: 'Fair P/I', position: 'left' }} />
          {/* Main data lines */}
          <Line
            yAxisId="left"
            type="monotone"
            dataKey="stock_pe"
            stroke="#f59e0b"
            strokeWidth={2}
            dot={false}
            name="Stock P/E Ratio"
          />
          <Line
            yAxisId="right"
            type="monotone"
            dataKey="home_price_income"
            stroke="#10b981"
            strokeWidth={2}
            dot={false}
            name="Home Price/Income"
          />
        </ComposedChart>
      </ResponsiveContainer>
    </ChartCard>
  );
}

// ============================================================================
// 3. BANK EXPOSURE / SYSTEMIC RISK CHART
//    Capital ratio and credit multiplier as lines (dual axis),
//    stressed/insolvent banks as stacked bars, bad debt as area.
// ============================================================================

export function BankSystemicRiskChart({ data, title = 'Banking: Systemic Risk' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    capital_ratio_pct: (d.banking_avg_capital_ratio ?? 0.1) * 100,
    credit_multiplier: d.banking_credit_multiplier ?? 1.0,
    stressed: d.banking_stressed_count ?? 0,
    insolvent: d.banking_insolvent_count ?? 0,
    bad_debt_month: d.banking_bad_debt_month ?? 0,
  }));

  return (
    <ChartCard
      title={title}
      data={chartData}
      columns={['year', 'capital_ratio_pct', 'credit_multiplier', 'stressed', 'insolvent', 'bad_debt_month']}
      subtitle="Capital ratio & credit multiplier (lines). Stressed/insolvent banks (bars). Red dashed: 8% minimum capital. Bad debt flow shown as area."
    >
      <ResponsiveContainer width="100%" height={350}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis
            yAxisId="left"
            tickFormatter={(v) => `${v.toFixed(0)}%`}
            label={{ value: 'Capital Ratio %', angle: -90, position: 'insideLeft' }}
          />
          <YAxis
            yAxisId="right"
            orientation="right"
            domain={[0, 'auto']}
            label={{ value: 'Credit Mult / Count', angle: 90, position: 'insideRight' }}
          />
          <Tooltip
            formatter={(value, name) => {
              if (name === 'Capital Ratio') return [`${Number(value).toFixed(1)}%`, name];
              if (name === 'Credit Multiplier') return [Number(value).toFixed(2), name];
              if (name === 'Monthly Bad Debt') return [`$${Number(value).toFixed(0)}`, name];
              return [Number(value).toFixed(0), name];
            }}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          {/* Minimum capital ratio reference */}
          <ReferenceLine yAxisId="left" y={8} stroke="#ef4444" strokeDasharray="5 5" label={{ value: 'Min 8%', position: 'right' }} />
          {/* Stressed & insolvent banks as stacked bars */}
          <Bar
            yAxisId="right"
            dataKey="stressed"
            stackId="banks"
            fill="#fbbf24"
            fillOpacity={0.7}
            name="Stressed Banks"
          />
          <Bar
            yAxisId="right"
            dataKey="insolvent"
            stackId="banks"
            fill="#ef4444"
            fillOpacity={0.7}
            name="Insolvent Banks"
          />
          {/* Bad debt as subtle area */}
          <Area
            yAxisId="right"
            type="monotone"
            dataKey="bad_debt_month"
            stroke="#dc2626"
            fill="#fecaca"
            fillOpacity={0.3}
            strokeWidth={1}
            name="Monthly Bad Debt"
          />
          {/* Capital ratio line */}
          <Line
            yAxisId="left"
            type="monotone"
            dataKey="capital_ratio_pct"
            stroke="#10b981"
            strokeWidth={2}
            dot={false}
            name="Capital Ratio"
          />
          {/* Credit multiplier line */}
          <Line
            yAxisId="right"
            type="monotone"
            dataKey="credit_multiplier"
            stroke="#3b82f6"
            strokeWidth={2}
            dot={false}
            name="Credit Multiplier"
          />
        </ComposedChart>
      </ResponsiveContainer>
    </ChartCard>
  );
}

// ============================================================================
// 4. GOVERNMENT TRANSFERS CHART
//    Stacked area for EITC, SNAP, Medicaid, UI payments.
//    Total transfers as a bold line on top.
// ============================================================================

export function GovernmentTransfersChart({ data, title = 'Government Transfer Programs' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    eitc: d.govt_transfer_eitc ?? 0,
    snap: d.govt_transfer_snap ?? 0,
    medicaid: d.govt_transfer_medicaid ?? 0,
    ui: d.ui_payments_this_month ?? 0,
    total: d.govt_transfers_total ?? 0,
  }));

  return (
    <ChartCard
      title={title}
      data={chartData}
      columns={['year', 'eitc', 'snap', 'medicaid', 'ui', 'total']}
      subtitle="Stacked breakdown of government transfer programs. Bold line: total transfers including UI."
    >
      <ResponsiveContainer width="100%" height={350}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis
            tickFormatter={(v) => `$${v.toFixed(0)}`}
            label={{ value: 'Monthly Spending ($)', angle: -90, position: 'insideLeft' }}
          />
          <Tooltip
            formatter={(value, name) => [`$${Number(value).toFixed(0)}`, name]}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          {/* Stacked areas for each program */}
          <Area
            type="monotone"
            dataKey="eitc"
            stackId="transfers"
            stroke="#22c55e"
            fill="#bbf7d0"
            fillOpacity={0.7}
            name="EITC"
          />
          <Area
            type="monotone"
            dataKey="snap"
            stackId="transfers"
            stroke="#f59e0b"
            fill="#fef3c7"
            fillOpacity={0.7}
            name="SNAP"
          />
          <Area
            type="monotone"
            dataKey="medicaid"
            stackId="transfers"
            stroke="#3b82f6"
            fill="#dbeafe"
            fillOpacity={0.7}
            name="Medicaid"
          />
          <Area
            type="monotone"
            dataKey="ui"
            stackId="transfers"
            stroke="#8b5cf6"
            fill="#ddd6fe"
            fillOpacity={0.7}
            name="Unemployment Insurance"
          />
          {/* Total as bold line */}
          <Line
            type="monotone"
            dataKey="total"
            stroke="#1e293b"
            strokeWidth={2.5}
            dot={false}
            name="Total Transfers"
          />
        </ComposedChart>
      </ResponsiveContainer>
    </ChartCard>
  );
}

// ============================================================================
// 5. FISCAL RATIOS CHART (ENHANCED)
//    Revenue/GDP, Spending/GDP, Deficit/GDP, Debt/GDP all combined.
//    Debt/GDP on right axis since it can be much larger (100%+).
// ============================================================================

export function FiscalRatiosEnhancedChart({ data, title = 'Fiscal Ratios (% of GDP)' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    spending_gdp: d.gdp > 0 ? (d.government_spending / d.gdp) * 100 : 0,
    revenue_gdp: d.gdp > 0 ? (d.government_revenue / d.gdp) * 100 : 0,
    deficit_gdp: d.gdp > 0 ? ((d.government_spending - d.government_revenue) / d.gdp) * 100 : 0,
    debt_gdp: d.gdp > 0 ? ((d.government_debt ?? 0) / (d.gdp * 12)) * 100 : 0,
  }));

  return (
    <ChartCard
      title={title}
      data={chartData}
      columns={['year', 'spending_gdp', 'revenue_gdp', 'deficit_gdp', 'debt_gdp']}
      subtitle="Left: revenue, spending & deficit as % of monthly GDP. Right: debt as % of annual GDP. Green band: 20-30% spending target."
    >
      <ResponsiveContainer width="100%" height={350}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis
            yAxisId="left"
            tickFormatter={(v) => `${v.toFixed(0)}%`}
            label={{ value: 'Flow / GDP %', angle: -90, position: 'insideLeft' }}
          />
          <YAxis
            yAxisId="right"
            orientation="right"
            tickFormatter={(v) => `${v.toFixed(0)}%`}
            label={{ value: 'Debt / GDP %', angle: 90, position: 'insideRight' }}
          />
          <Tooltip
            formatter={(value, name) => [`${Number(value).toFixed(1)}%`, name]}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          {/* Target bands */}
          <ReferenceArea yAxisId="left" y1={20} y2={30} fill="#22c55e" fillOpacity={0.06} />
          <ReferenceLine yAxisId="left" y={0} stroke="#94a3b8" strokeDasharray="3 3" />
          <ReferenceLine yAxisId="right" y={100} stroke="#ef4444" strokeDasharray="5 5" label={{ value: '100%', position: 'right' }} />
          <ReferenceLine yAxisId="right" y={60} stroke="#f59e0b" strokeDasharray="5 5" label={{ value: '60%', position: 'right' }} />
          {/* Debt/GDP as area on right axis */}
          <Area
            yAxisId="right"
            type="monotone"
            dataKey="debt_gdp"
            stroke="#93c5fd"
            fill="#dbeafe"
            fillOpacity={0.3}
            strokeWidth={1.5}
            name="Debt / Annual GDP"
          />
          {/* Revenue, spending, deficit on left axis */}
          <Line
            yAxisId="left"
            type="monotone"
            dataKey="spending_gdp"
            stroke="#ef4444"
            strokeWidth={2}
            dot={false}
            name="Spending / GDP"
          />
          <Line
            yAxisId="left"
            type="monotone"
            dataKey="revenue_gdp"
            stroke="#22c55e"
            strokeWidth={2}
            dot={false}
            name="Revenue / GDP"
          />
          <Line
            yAxisId="left"
            type="monotone"
            dataKey="deficit_gdp"
            stroke="#f59e0b"
            strokeWidth={2}
            strokeDasharray="5 5"
            dot={false}
            name="Deficit / GDP"
          />
        </ComposedChart>
      </ResponsiveContainer>
    </ChartCard>
  );
}
