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
