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

// ===== MERGE 2: Wealth Overview (Real HH Wealth + Nominal HH Wealth + Firm Cash) =====
export function WealthOverviewChart({ data, title = 'Wealth Overview' }: ChartProps) {
  const basePrice = data[0]?.avg_price || 1;
  const chartData = data.map((d) => {
    const priceIndex = d.avg_price / basePrice;
    return {
      year: d.step / 12,
      real_wealth_k: priceIndex > 0 ? (d.total_household_wealth / priceIndex) / 1000 : 0,
      nominal_wealth_k: d.total_household_wealth / 1000,
      firm_cash_k: (d.total_firm_cash || 0) / 1000,
    };
  });

  return (
    <ChartCard title={title} data={chartData} columns={['year', 'real_wealth_k', 'nominal_wealth_k', 'firm_cash_k']} subtitle="Real wealth deflated by price index (base = start). All values in thousands.">
      <ResponsiveContainer width="100%" height={300}>
        <LineChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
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
            dataKey="real_wealth_k"
            stroke="#3b82f6"
            strokeWidth={2}
            dot={false}
            name="Real HH Wealth"
          />
          <Line
            type="monotone"
            dataKey="nominal_wealth_k"
            stroke="#94a3b8"
            strokeWidth={1}
            strokeDasharray="5 5"
            dot={false}
            name="Nominal HH Wealth"
          />
          <Line
            type="monotone"
            dataKey="firm_cash_k"
            stroke="#22c55e"
            strokeWidth={2}
            dot={false}
            name="Firm Cash"
          />
        </LineChart>
      </ResponsiveContainer>
    </ChartCard>
  );
}

// ===== MERGE 3: Credit Overview (Loans + Bad Debt + Loans/GDP dual axis) =====
export function CreditOverviewChart({ data, title = 'Credit Overview' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    loans_k: d.bank_loans / 1000,
    bad_debt_k: d.bad_debt / 1000,
    loans_gdp: d.gdp > 0 ? (d.bank_loans / (d.gdp * 12)) * 100 : 0,
  }));

  return (
    <ChartCard title={title} data={chartData} columns={['year', 'loans_k', 'bad_debt_k', 'loans_gdp']} subtitle="Left axis: absolute amounts (thousands). Right axis: Loans as % of annual GDP.">
      <ResponsiveContainer width="100%" height={300}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis
            yAxisId="left"
            tickFormatter={(v) => `${v.toFixed(0)}k`}
            label={{ value: 'Amount (thousands)', angle: -90, position: 'insideLeft' }}
          />
          <YAxis
            yAxisId="right"
            orientation="right"
            tickFormatter={(v) => `${v.toFixed(0)}%`}
            label={{ value: 'Loans/GDP %', angle: 90, position: 'insideRight' }}
          />
          <Tooltip
            formatter={(value, name) => {
              if (name === 'Loans/GDP %') return [`${Number(value).toFixed(1)}%`, name];
              return [`${Number(value).toFixed(1)}k`, name];
            }}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          <Area
            type="monotone"
            dataKey="loans_gdp"
            stroke="#93c5fd"
            fill="#dbeafe"
            fillOpacity={0.4}
            strokeWidth={1}
            yAxisId="right"
            name="Loans/GDP %"
          />
          <Line
            type="monotone"
            dataKey="loans_k"
            stroke="#3b82f6"
            strokeWidth={2}
            dot={false}
            yAxisId="left"
            name="Outstanding Loans"
          />
          <Line
            type="monotone"
            dataKey="bad_debt_k"
            stroke="#ef4444"
            strokeWidth={2}
            dot={false}
            yAxisId="left"
            name="Bad Debt"
          />
        </ComposedChart>
      </ResponsiveContainer>
    </ChartCard>
  );
}

// ===== MERGE 4: Inflation Overview (Monthly bars + Annual rolling line + 2% target) =====
export function InflationOverviewChart({ data, title = 'Inflation' }: ChartProps) {
  const chartData = data.map((d, i) => {
    // Monthly inflation
    const monthly_pct = d.inflation * 100;

    // 12-month rolling annual inflation (compounded)
    let compounded = 1;
    for (let j = Math.max(0, i - 11); j <= i; j++) {
      compounded *= 1 + data[j].inflation;
    }
    const annual_inflation = (compounded - 1) * 100;

    return {
      year: d.step / 12,
      monthly_pct,
      annual_inflation,
    };
  });

  return (
    <ChartCard title={title} data={chartData} columns={['year', 'monthly_pct', 'annual_inflation']} subtitle="Bars: monthly rate. Bold line: 12-month rolling annual. Dashed green: 2% target.">
      <ResponsiveContainer width="100%" height={300}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis tickFormatter={(v) => `${v.toFixed(1)}%`} />
          <Tooltip
            formatter={(value, name) => [`${Number(value).toFixed(2)}%`, name]}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          <ReferenceLine y={2} stroke="#22c55e" strokeDasharray="5 5" label="2% target" />
          <ReferenceLine y={0} stroke="#94a3b8" strokeDasharray="3 3" />
          <Bar
            dataKey="monthly_pct"
            fill="#c4b5fd"
            name="Monthly Inflation"
            opacity={0.7}
          />
          <Line
            type="monotone"
            dataKey="annual_inflation"
            stroke="#8b5cf6"
            strokeWidth={2}
            dot={false}
            name="Annual (12-mo Rolling)"
          />
        </ComposedChart>
      </ResponsiveContainer>
    </ChartCard>
  );
}

// ===== MERGE 5: Fiscal Ratios (Spending/GDP + Revenue/GDP + Deficit/GDP) =====
export function FiscalRatiosChart({ data, title = 'Fiscal Ratios (% of GDP)' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    spending_gdp: d.gdp > 0 ? (d.government_spending / d.gdp) * 100 : 0,
    revenue_gdp: d.gdp > 0 ? (d.government_revenue / d.gdp) * 100 : 0,
    deficit_gdp: d.gdp > 0 ? ((d.government_spending - d.government_revenue) / d.gdp) * 100 : 0,
  }));

  return (
    <ChartCard title={title} data={chartData} columns={['year', 'spending_gdp', 'revenue_gdp', 'deficit_gdp']} subtitle="Green band: 20-30% spending target. Red dashed: ±3% deficit targets.">
      <ResponsiveContainer width="100%" height={300}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis tickFormatter={(v) => `${v.toFixed(0)}%`} />
          <Tooltip
            formatter={(value, name) => [`${Number(value).toFixed(1)}%`, name]}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          <ReferenceArea y1={20} y2={30} fill="#22c55e" fillOpacity={0.08} />
          <ReferenceLine y={3} stroke="#ef4444" strokeDasharray="5 5" />
          <ReferenceLine y={-3} stroke="#ef4444" strokeDasharray="5 5" />
          <ReferenceLine y={0} stroke="#94a3b8" strokeDasharray="3 3" />
          <Line
            type="monotone"
            dataKey="spending_gdp"
            stroke="#ef4444"
            strokeWidth={2}
            dot={false}
            name="Spending/GDP %"
          />
          <Line
            type="monotone"
            dataKey="revenue_gdp"
            stroke="#22c55e"
            strokeWidth={2}
            dot={false}
            name="Revenue/GDP %"
          />
          <Line
            type="monotone"
            dataKey="deficit_gdp"
            stroke="#f59e0b"
            strokeWidth={2}
            strokeDasharray="5 5"
            dot={false}
            name="Deficit/GDP %"
          />
        </ComposedChart>
      </ResponsiveContainer>
    </ChartCard>
  );
}

// ===== MERGE 6: Inventory Overview (Volume + Months coverage, dual axis) =====
export function InventoryOverviewChart({ data, title = 'Inventory Overview' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    total_inventory: d.total_inventory,
    months: d.inventory_months || 0,
  }));

  return (
    <ChartCard title={title} data={chartData} columns={['year', 'total_inventory', 'months']} subtitle="Left axis: total inventory volume. Right axis: months of coverage. Dashed line: 2-month target.">
      <ResponsiveContainer width="100%" height={300}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis
            yAxisId="left"
            label={{ value: 'Inventory', angle: -90, position: 'insideLeft' }}
          />
          <YAxis
            yAxisId="right"
            orientation="right"
            domain={[0, 'auto']}
            label={{ value: 'Months', angle: 90, position: 'insideRight' }}
          />
          <Tooltip
            formatter={(value, name) => {
              if (name === 'Coverage (months)') return [`${Number(value).toFixed(1)} mo`, name];
              return [Number(value).toFixed(0), name];
            }}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          <Area
            type="monotone"
            dataKey="total_inventory"
            stroke="#06b6d4"
            fill="#cffafe"
            strokeWidth={2}
            yAxisId="left"
            name="Total Inventory"
          />
          <Line
            type="monotone"
            dataKey="months"
            stroke="#f59e0b"
            strokeWidth={2}
            dot={false}
            yAxisId="right"
            name="Coverage (months)"
          />
          {/* 2-month target reference line on right axis */}
          <ReferenceLine
            y={2}
            yAxisId="right"
            stroke="#94a3b8"
            strokeDasharray="5 5"
            label="2mo target"
          />
        </ComposedChart>
      </ResponsiveContainer>
    </ChartCard>
  );
}

// ===== MERGE 7: Markup & Margin (both % on same axis) =====
export function MarkupMarginChart({ data, title = 'Markup & Profit Margin' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    markup_pct: (d.avg_markup || 0.2) * 100,
    margin_pct: d.avg_profit_margin * 100,
  }));

  return (
    <ChartCard title={title} data={chartData} columns={['year', 'markup_pct', 'margin_pct']}>
      <ResponsiveContainer width="100%" height={300}>
        <LineChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis
            tickFormatter={(v) => `${v.toFixed(0)}%`}
            label={{ value: '%', angle: -90, position: 'insideLeft' }}
          />
          <Tooltip
            formatter={(value) => [`${Number(value).toFixed(1)}%`, '']}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          <Line
            type="monotone"
            dataKey="markup_pct"
            stroke="#ec4899"
            strokeWidth={2}
            dot={false}
            name="Avg Markup"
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

// ===== MERGE 8: Price Overview (Price level + Price/Wage ratio, dual axis) =====
export function PriceOverviewChart({ data, title = 'Prices & Price/Wage Ratio' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    avg_price: d.avg_price,
    price_wage: d.avg_wage > 0 ? d.avg_price / d.avg_wage : 0,
  }));

  return (
    <ChartCard title={title} data={chartData} columns={['year', 'avg_price', 'price_wage']} subtitle="Left axis: price level. Right axis: price/wage ratio. Green band: 0.5-1.0 target.">
      <ResponsiveContainer width="100%" height={300}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis
            yAxisId="left"
            domain={['auto', 'auto']}
            label={{ value: 'Price', angle: -90, position: 'insideLeft' }}
          />
          <YAxis
            yAxisId="right"
            orientation="right"
            domain={[0, 'auto']}
            label={{ value: 'Price/Wage', angle: 90, position: 'insideRight' }}
          />
          <Tooltip
            formatter={(value, name) => {
              if (name === 'Price/Wage Ratio') return [Number(value).toFixed(3), name];
              return [`$${Number(value).toFixed(2)}`, name];
            }}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          <ReferenceArea y1={0.5} y2={1.0} yAxisId="right" fill="#22c55e" fillOpacity={0.08} />
          <Line
            type="monotone"
            dataKey="avg_price"
            stroke="#f59e0b"
            strokeWidth={2}
            dot={false}
            yAxisId="left"
            name="Avg Price"
          />
          <Line
            type="monotone"
            dataKey="price_wage"
            stroke="#8b5cf6"
            strokeWidth={2}
            dot={false}
            yAxisId="right"
            name="Price/Wage Ratio"
          />
        </ComposedChart>
      </ResponsiveContainer>
    </ChartCard>
  );
}

// ===== GDP Overview (Nominal GDP + Real GDP as total_production on same chart) =====
export function GDPOverviewChart({ data, title = 'GDP Overview' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    nominal_gdp_k: d.gdp / 1000,
    real_output_k: d.total_production / 1000,
  }));

  return (
    <ChartCard title={title} data={chartData} columns={['year', 'nominal_gdp_k', 'real_output_k']} subtitle="Nominal GDP (monetary value) vs Real Output (production volume). Both in thousands.">
      <ResponsiveContainer width="100%" height={300}>
        <LineChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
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
            dataKey="nominal_gdp_k"
            stroke="#3b82f6"
            strokeWidth={2}
            dot={false}
            name="Nominal GDP"
          />
          <Line
            type="monotone"
            dataKey="real_output_k"
            stroke="#22c55e"
            strokeWidth={2}
            dot={false}
            name="Real Output"
          />
        </LineChart>
      </ResponsiveContainer>
    </ChartCard>
  );
}

// ===== Government Debt Overview (Debt + Spending/Revenue on left axis, Debt/GDP ratio on right) =====
export function GovDebtOverviewChart({ data, title = 'Government Debt Overview' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    debt_k: (d.government_debt ?? 0) / 1000,
    spending_k: (d.government_spending ?? 0) / 1000,
    revenue_k: (d.government_revenue ?? 0) / 1000,
    debt_gdp_pct: d.gdp > 0 ? ((d.government_debt ?? 0) / (d.gdp * 12)) * 100 : 0,
  }));

  return (
    <ChartCard title={title} data={chartData} columns={['year', 'debt_k', 'spending_k', 'revenue_k', 'debt_gdp_pct']} subtitle="Left axis: absolute amounts (thousands). Right axis: Debt-to-GDP ratio (%).">
      <ResponsiveContainer width="100%" height={350}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis
            yAxisId="left"
            tickFormatter={(v) => `${v.toFixed(0)}k`}
            label={{ value: 'Amount (thousands)', angle: -90, position: 'insideLeft' }}
          />
          <YAxis
            yAxisId="right"
            orientation="right"
            tickFormatter={(v) => `${v.toFixed(0)}%`}
            label={{ value: 'Debt/GDP %', angle: 90, position: 'insideRight' }}
          />
          <Tooltip
            formatter={(value, name) => {
              if (name === 'Debt/GDP %') return [`${Number(value).toFixed(1)}%`, name];
              return [`${Number(value).toFixed(1)}k`, name];
            }}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          <ReferenceLine yAxisId="right" y={100} stroke="#ef4444" strokeDasharray="5 5" label={{ value: '100%', position: 'right' }} />
          <ReferenceLine yAxisId="right" y={60} stroke="#f59e0b" strokeDasharray="5 5" label={{ value: '60%', position: 'right' }} />
          <Line
            yAxisId="left"
            type="monotone"
            dataKey="debt_k"
            stroke="#6b7280"
            strokeWidth={2}
            dot={false}
            name="Total Debt"
          />
          <Line
            yAxisId="left"
            type="monotone"
            dataKey="spending_k"
            stroke="#ef4444"
            strokeWidth={1.5}
            dot={false}
            name="Spending"
          />
          <Line
            yAxisId="left"
            type="monotone"
            dataKey="revenue_k"
            stroke="#22c55e"
            strokeWidth={1.5}
            dot={false}
            name="Revenue"
          />
          <Area
            yAxisId="right"
            type="monotone"
            dataKey="debt_gdp_pct"
            stroke="#93c5fd"
            fill="#dbeafe"
            fillOpacity={0.3}
            strokeWidth={1}
            name="Debt/GDP %"
          />
        </ComposedChart>
      </ResponsiveContainer>
    </ChartCard>
  );
}

// ===== Buffett Indicator (Market Cap / GDP) =====
function computeBubbleRegionsFromData(data: { year: number; isBubble: boolean }[]) {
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

export function BuffettIndicatorChart({ data, title = 'Buffett Indicator (Market Cap / GDP)' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    buffett_pct: d.gdp > 0 ? ((d.total_investment_wealth ?? 0) / (d.gdp * 12)) * 100 : 0,
    isBubble: !!d.stock_is_bubble,
  }));

  const bubbleRegions = computeBubbleRegionsFromData(chartData);
  const maxY = Math.max(250, ...chartData.map((d) => d.buffett_pct));

  return (
    <ChartCard title={title} data={chartData} columns={['year', 'buffett_pct']} subtitle="Total investment wealth as % of annual GDP. Reference lines at 100% (fair), 150% (overvalued), 190% (extreme).">
      <ResponsiveContainer width="100%" height={350}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis
            tickFormatter={(v) => `${v.toFixed(0)}%`}
            domain={[0, 'auto']}
            label={{ value: 'Market Cap / GDP %', angle: -90, position: 'insideLeft' }}
          />
          <Tooltip
            formatter={(value) => [`${Number(value).toFixed(1)}%`, 'Buffett Indicator']}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          {/* Overvalued zone: light yellow 150-190 */}
          <ReferenceArea y1={150} y2={190} fill="#fbbf24" fillOpacity={0.1} />
          {/* Extreme bubble zone: light red above 190 */}
          <ReferenceArea y1={190} y2={maxY} fill="#ef4444" fillOpacity={0.1} />
          {/* Shade stock_is_bubble periods */}
          {bubbleRegions.map((r, i) => (
            <ReferenceArea key={`bubble-${i}`} x1={r.x1} x2={r.x2} fill="#fbbf24" fillOpacity={0.15} label={i === 0 ? { value: '🫧', position: 'insideTop' } : undefined} />
          ))}
          <ReferenceLine y={100} stroke="#22c55e" strokeDasharray="5 5" label={{ value: 'Fair Value', position: 'right' }} />
          <ReferenceLine y={150} stroke="#f59e0b" strokeDasharray="5 5" label={{ value: 'Overvalued', position: 'right' }} />
          <ReferenceLine y={190} stroke="#ef4444" strokeDasharray="5 5" label={{ value: 'Extreme Bubble', position: 'right' }} />
          <Line
            type="monotone"
            dataKey="buffett_pct"
            stroke="#3b82f6"
            strokeWidth={2}
            dot={false}
            name="Buffett Indicator"
          />
        </ComposedChart>
      </ResponsiveContainer>
    </ChartCard>
  );
}

// ===== Consumption vs Production Chart =====
export function ConsumptionVsProductionChart({ data, title = 'Consumption vs Production' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    consumption_k: d.total_consumption / 1000,
    production_k: d.total_production / 1000,
  }));

  return (
    <ChartCard title={title} data={chartData} columns={['year', 'consumption_k', 'production_k']} subtitle="Supply-demand balance. Gap indicates excess inventory buildup or shortages.">
      <ResponsiveContainer width="100%" height={300}>
        <LineChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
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
            dataKey="consumption_k"
            stroke="#3b82f6"
            strokeWidth={2}
            dot={false}
            name="Total Consumption"
          />
          <Line
            type="monotone"
            dataKey="production_k"
            stroke="#22c55e"
            strokeWidth={2}
            dot={false}
            name="Total Production"
          />
        </LineChart>
      </ResponsiveContainer>
    </ChartCard>
  );
}

// ===== Mortgage Affordability Chart =====
export function MortgageAffordabilityChart({ data, title = 'Mortgage Affordability' }: ChartProps) {
  const chartData = data.map((d) => {
    const monthlyRate = (d.mortgage_rate ?? 0.065) / 12;
    const annualIncome = d.avg_wage * 12;
    const homePrice = annualIncome * (d.home_price_to_income ?? 3.5);
    const loanAmount = homePrice * 0.8; // 80% LTV
    // Monthly payment approximation (interest-only simplification for display)
    const monthlyPayment = loanAmount * monthlyRate;
    const paymentPctIncome = d.avg_wage > 0 ? (monthlyPayment / d.avg_wage) * 100 : 0;

    return {
      year: d.step / 12,
      mortgage_rate_pct: (d.mortgage_rate ?? 0.065) * 100,
      payment_pct_income: paymentPctIncome,
      homeownership_pct: (d.homeownership_rate ?? 0) * 100,
    };
  });

  return (
    <ChartCard title={title} data={chartData} columns={['year', 'mortgage_rate_pct', 'payment_pct_income', 'homeownership_pct']} subtitle="Left: mortgage rate & payment as % of monthly income. Right: homeownership rate.">
      <ResponsiveContainer width="100%" height={300}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis
            yAxisId="left"
            tickFormatter={(v) => `${v.toFixed(0)}%`}
            label={{ value: 'Rate / Payment %', angle: -90, position: 'insideLeft' }}
          />
          <YAxis
            yAxisId="right"
            orientation="right"
            tickFormatter={(v) => `${v.toFixed(0)}%`}
            domain={[0, 100]}
            label={{ value: 'Homeownership %', angle: 90, position: 'insideRight' }}
          />
          <Tooltip
            formatter={(value, name) => [`${Number(value).toFixed(1)}%`, name]}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          <ReferenceLine yAxisId="left" y={30} stroke="#ef4444" strokeDasharray="5 5" label={{ value: '30% threshold', position: 'right' }} />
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
          <Line
            yAxisId="left"
            type="monotone"
            dataKey="payment_pct_income"
            stroke="#ef4444"
            strokeWidth={2}
            dot={false}
            name="Payment % of Income"
          />
          <Area
            yAxisId="right"
            type="monotone"
            dataKey="homeownership_pct"
            stroke="#3b82f6"
            fill="#dbeafe"
            fillOpacity={0.3}
            strokeWidth={1.5}
            name="Homeownership Rate"
          />
        </ComposedChart>
      </ResponsiveContainer>
    </ChartCard>
  );
}
