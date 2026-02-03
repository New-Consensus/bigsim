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
  ReferenceLine,
  ReferenceArea,
} from 'recharts';
import { StepMetrics } from '@/lib/econsim-api';

interface ChartProps {
  data: StepMetrics[];
  title?: string;
}

// ===== MACROECONOMIC =====

// 1. GDP Growth Rate — period-over-period % change with 12-month rolling average
export function GDPGrowthRateChart({ data, title = 'GDP Growth Rate' }: ChartProps) {
  const chartData = data.map((d, i) => {
    const prevGDP = i > 0 ? data[i - 1].gdp : d.gdp;
    const growth = prevGDP > 0 ? ((d.gdp - prevGDP) / prevGDP) * 100 : 0;

    // 12-month rolling average
    let rollingSum = 0;
    let rollingCount = 0;
    for (let j = Math.max(0, i - 11); j <= i; j++) {
      const pGDP = j > 0 ? data[j - 1].gdp : data[j].gdp;
      if (pGDP > 0) {
        rollingSum += ((data[j].gdp - pGDP) / pGDP) * 100;
        rollingCount++;
      }
    }
    const rollingAvg = rollingCount > 0 ? rollingSum / rollingCount : 0;

    return {
      year: d.step / 12,
      growth,
      rolling_avg: rollingAvg,
    };
  });

  return (
    <div className="bg-white rounded-lg shadow p-4">
      <h3 className="text-lg font-semibold mb-4">{title}</h3>
      <ResponsiveContainer width="100%" height={300}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis tickFormatter={(v) => `${v.toFixed(1)}%`} />
          <Tooltip
            formatter={(value) => [`${Number(value).toFixed(2)}%`, '']}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          <ReferenceLine y={0} stroke="#94a3b8" strokeDasharray="3 3" />
          <Bar dataKey="growth" fill="#93c5fd" name="Monthly Growth" />
          <Line
            type="monotone"
            dataKey="rolling_avg"
            stroke="#ef4444"
            strokeWidth={2}
            dot={false}
            name="12-mo Rolling Avg"
          />
        </ComposedChart>
      </ResponsiveContainer>
    </div>
  );
}

// 2. Real GDP (Total Production) alongside nominal GDP
export function RealGDPChart({ data, title = 'Real GDP vs Nominal GDP' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    nominal_gdp: d.gdp / 1000,
    total_production: d.total_production / 1000,
  }));

  return (
    <div className="bg-white rounded-lg shadow p-4">
      <h3 className="text-lg font-semibold mb-4">{title}</h3>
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
            dataKey="nominal_gdp"
            stroke="#3b82f6"
            strokeWidth={2}
            dot={false}
            name="Nominal GDP"
          />
          <Line
            type="monotone"
            dataKey="total_production"
            stroke="#22c55e"
            strokeWidth={2}
            dot={false}
            name="Total Production"
          />
        </LineChart>
      </ResponsiveContainer>
      <p className="text-xs text-gray-600 mt-2">
        Nominal GDP = monetary value; Total Production = real output volume
      </p>
    </div>
  );
}

// 3. Annual Inflation — 12-month rolling compound inflation
export function AnnualInflationChart({ data, title = 'Annual Inflation (12-mo Rolling)' }: ChartProps) {
  const chartData = data.map((d, i) => {
    // Compound monthly inflation over trailing 12 months
    let compounded = 1;
    for (let j = Math.max(0, i - 11); j <= i; j++) {
      compounded *= 1 + data[j].inflation;
    }
    const annualInflation = (compounded - 1) * 100;

    return {
      year: d.step / 12,
      annual_inflation: annualInflation,
    };
  });

  return (
    <div className="bg-white rounded-lg shadow p-4">
      <h3 className="text-lg font-semibold mb-4">{title}</h3>
      <ResponsiveContainer width="100%" height={300}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis tickFormatter={(v) => `${v.toFixed(1)}%`} />
          <Tooltip
            formatter={(value) => [`${Number(value).toFixed(2)}%`, 'Annual Inflation']}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <ReferenceLine y={2} stroke="#22c55e" strokeDasharray="5 5" label="2% target" />
          <ReferenceLine y={0} stroke="#94a3b8" strokeDasharray="3 3" />
          <Area
            type="monotone"
            dataKey="annual_inflation"
            stroke="#8b5cf6"
            fill="#ede9fe"
            strokeWidth={2}
            name="Annual Inflation"
          />
        </ComposedChart>
      </ResponsiveContainer>
    </div>
  );
}

// ===== GOVERNMENT =====

// 4. Spending/GDP Ratio
export function SpendingGDPChart({ data, title = 'Government Spending / GDP' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    spending_gdp: d.gdp > 0 ? (d.government_spending / d.gdp) * 100 : 0,
  }));

  return (
    <div className="bg-white rounded-lg shadow p-4">
      <h3 className="text-lg font-semibold mb-4">{title}</h3>
      <ResponsiveContainer width="100%" height={300}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis tickFormatter={(v) => `${v.toFixed(0)}%`} />
          <Tooltip
            formatter={(value) => [`${Number(value).toFixed(1)}%`, 'Spending/GDP']}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <ReferenceArea y1={20} y2={30} fill="#22c55e" fillOpacity={0.1} label="Target 20-30%" />
          <Area
            type="monotone"
            dataKey="spending_gdp"
            stroke="#ef4444"
            fill="#fecaca"
            strokeWidth={2}
            name="Spending/GDP %"
          />
        </ComposedChart>
      </ResponsiveContainer>
      <p className="text-xs text-gray-600 mt-2">
        Green band: 20-30% target range (monthly spending as % of monthly GDP)
      </p>
    </div>
  );
}

// 5. Revenue/GDP Ratio
export function RevenueGDPChart({ data, title = 'Government Revenue / GDP' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    revenue_gdp: d.gdp > 0 ? (d.government_revenue / d.gdp) * 100 : 0,
  }));

  return (
    <div className="bg-white rounded-lg shadow p-4">
      <h3 className="text-lg font-semibold mb-4">{title}</h3>
      <ResponsiveContainer width="100%" height={300}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis tickFormatter={(v) => `${v.toFixed(0)}%`} />
          <Tooltip
            formatter={(value) => [`${Number(value).toFixed(1)}%`, 'Revenue/GDP']}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <ReferenceArea y1={18} y2={28} fill="#22c55e" fillOpacity={0.1} label="Target 18-28%" />
          <Area
            type="monotone"
            dataKey="revenue_gdp"
            stroke="#22c55e"
            fill="#bbf7d0"
            strokeWidth={2}
            name="Revenue/GDP %"
          />
        </ComposedChart>
      </ResponsiveContainer>
      <p className="text-xs text-gray-600 mt-2">
        Green band: 18-28% target range (monthly revenue as % of monthly GDP)
      </p>
    </div>
  );
}

// 6. Deficit/GDP
export function DeficitGDPChart({ data, title = 'Budget Deficit / GDP' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    deficit_gdp: d.gdp > 0
      ? ((d.government_spending - d.government_revenue) / d.gdp) * 100
      : 0,
  }));

  return (
    <div className="bg-white rounded-lg shadow p-4">
      <h3 className="text-lg font-semibold mb-4">{title}</h3>
      <ResponsiveContainer width="100%" height={300}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis tickFormatter={(v) => `${v.toFixed(1)}%`} />
          <Tooltip
            formatter={(value) => [`${Number(value).toFixed(2)}%`, 'Deficit/GDP']}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <ReferenceLine y={3} stroke="#ef4444" strokeDasharray="5 5" label="+3%" />
          <ReferenceLine y={-3} stroke="#ef4444" strokeDasharray="5 5" label="-3%" />
          <ReferenceLine y={0} stroke="#94a3b8" strokeDasharray="3 3" />
          <Area
            type="monotone"
            dataKey="deficit_gdp"
            stroke="#f59e0b"
            fill="#fef3c7"
            strokeWidth={2}
            name="Deficit/GDP %"
          />
        </ComposedChart>
      </ResponsiveContainer>
      <p className="text-xs text-gray-600 mt-2">
        Positive = deficit (spending &gt; revenue). Red lines: ±3% targets.
      </p>
    </div>
  );
}

// ===== BANKING & CREDIT =====

// 7. Loans/GDP Ratio
export function LoansGDPChart({ data, title = 'Bank Loans / Annual GDP' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    loans_gdp: d.gdp > 0 ? (d.bank_loans / (d.gdp * 12)) * 100 : 0,
  }));

  return (
    <div className="bg-white rounded-lg shadow p-4">
      <h3 className="text-lg font-semibold mb-4">{title}</h3>
      <ResponsiveContainer width="100%" height={300}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis tickFormatter={(v) => `${v.toFixed(0)}%`} />
          <Tooltip
            formatter={(value) => [`${Number(value).toFixed(1)}%`, 'Loans/GDP']}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <ReferenceLine y={50} stroke="#f59e0b" strokeDasharray="5 5" label="50%" />
          <ReferenceLine y={200} stroke="#ef4444" strokeDasharray="5 5" label="200% limit" />
          <Area
            type="monotone"
            dataKey="loans_gdp"
            stroke="#3b82f6"
            fill="#dbeafe"
            strokeWidth={2}
            name="Loans/Annual GDP %"
          />
        </ComposedChart>
      </ResponsiveContainer>
    </div>
  );
}

// 8. Bad Debt/Loans Ratio (period change, not cumulative)
export function BadDebtRatioChart({ data, title = 'Bad Debt / Outstanding Loans' }: ChartProps) {
  const chartData = data.map((d, i) => {
    const prevBadDebt = i > 0 ? data[i - 1].bad_debt : 0;
    const periodBadDebt = d.bad_debt - prevBadDebt;
    const ratio = d.bank_loans > 0 ? (periodBadDebt / d.bank_loans) * 100 : 0;
    return {
      year: d.step / 12,
      bad_debt_ratio: Math.max(0, ratio), // clamp negative (if bad debt decreased)
    };
  });

  return (
    <div className="bg-white rounded-lg shadow p-4">
      <h3 className="text-lg font-semibold mb-4">{title}</h3>
      <ResponsiveContainer width="100%" height={300}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis tickFormatter={(v) => `${v.toFixed(1)}%`} />
          <Tooltip
            formatter={(value) => [`${Number(value).toFixed(2)}%`, 'Bad Debt Ratio']}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <ReferenceLine y={2} stroke="#ef4444" strokeDasharray="5 5" label="2% warning" />
          <Bar dataKey="bad_debt_ratio" fill="#fca5a5" name="Period Bad Debt / Loans %" />
        </ComposedChart>
      </ResponsiveContainer>
      <p className="text-xs text-gray-600 mt-2">
        New bad debt each period as % of outstanding loans
      </p>
    </div>
  );
}

// 9. Credit Growth
export function CreditGrowthChart({ data, title = 'Credit Growth (Loan Growth Rate)' }: ChartProps) {
  const chartData = data.map((d, i) => {
    const prevLoans = i > 0 ? data[i - 1].bank_loans : d.bank_loans;
    const growth = prevLoans > 0 ? ((d.bank_loans - prevLoans) / prevLoans) * 100 : 0;
    return {
      year: d.step / 12,
      credit_growth: growth,
    };
  });

  return (
    <div className="bg-white rounded-lg shadow p-4">
      <h3 className="text-lg font-semibold mb-4">{title}</h3>
      <ResponsiveContainer width="100%" height={300}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis tickFormatter={(v) => `${v.toFixed(1)}%`} />
          <Tooltip
            formatter={(value) => [`${Number(value).toFixed(2)}%`, 'Credit Growth']}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <ReferenceLine y={0} stroke="#94a3b8" strokeDasharray="3 3" />
          <Bar dataKey="credit_growth" fill="#93c5fd" name="Monthly Credit Growth %" />
        </ComposedChart>
      </ResponsiveContainer>
    </div>
  );
}

// ===== HOUSEHOLDS =====

// 11. Real Wealth — deflated by price index
export function RealWealthChart({ data, title = 'Real vs Nominal Household Wealth' }: ChartProps) {
  const basePrice = data[0]?.avg_price || 1;
  const chartData = data.map((d) => {
    const priceIndex = d.avg_price / basePrice;
    return {
      year: d.step / 12,
      nominal_wealth: d.total_household_wealth / 1000,
      real_wealth: priceIndex > 0 ? (d.total_household_wealth / priceIndex) / 1000 : 0,
    };
  });

  return (
    <div className="bg-white rounded-lg shadow p-4">
      <h3 className="text-lg font-semibold mb-4">{title}</h3>
      <ResponsiveContainer width="100%" height={300}>
        <LineChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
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
            dataKey="nominal_wealth"
            stroke="#94a3b8"
            strokeWidth={1}
            strokeDasharray="5 5"
            dot={false}
            name="Nominal Wealth"
          />
          <Line
            type="monotone"
            dataKey="real_wealth"
            stroke="#3b82f6"
            strokeWidth={2}
            dot={false}
            name="Real Wealth"
          />
        </LineChart>
      </ResponsiveContainer>
      <p className="text-xs text-gray-600 mt-2">
        Real wealth = Nominal wealth deflated by price index (base period = start)
      </p>
    </div>
  );
}

// 12. Wealth/Income Ratio
export function WealthIncomeChart({ data, title = 'Wealth / Income Ratio' }: ChartProps) {
  const chartData = data.map((d) => {
    // Approximate monthly income from consumption / consumption_rate
    const monthlyIncome = d.consumption_rate > 0 ? d.total_consumption / d.consumption_rate : 0;
    const ratio = monthlyIncome > 0 ? d.total_household_wealth / monthlyIncome : 0;
    return {
      year: d.step / 12,
      wealth_income: ratio,
    };
  });

  return (
    <div className="bg-white rounded-lg shadow p-4">
      <h3 className="text-lg font-semibold mb-4">{title}</h3>
      <ResponsiveContainer width="100%" height={300}>
        <LineChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis
            label={{ value: 'Months of Income', angle: -90, position: 'insideLeft' }}
          />
          <Tooltip
            formatter={(value) => [`${Number(value).toFixed(1)} months`, 'Wealth/Income']}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Line
            type="monotone"
            dataKey="wealth_income"
            stroke="#8b5cf6"
            strokeWidth={2}
            dot={false}
            name="Wealth/Income Ratio"
          />
        </LineChart>
      </ResponsiveContainer>
      <p className="text-xs text-gray-600 mt-2">
        How many months of income total household wealth represents
      </p>
    </div>
  );
}

// ===== PRICES =====

// 13. Price/Wage Ratio
export function PriceWageRatioChart({ data, title = 'Price / Wage Ratio' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    price_wage: d.avg_wage > 0 ? d.avg_price / d.avg_wage : 0,
  }));

  return (
    <div className="bg-white rounded-lg shadow p-4">
      <h3 className="text-lg font-semibold mb-4">{title}</h3>
      <ResponsiveContainer width="100%" height={300}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis domain={[0, 'auto']} />
          <Tooltip
            formatter={(value) => [`${Number(value).toFixed(3)}`, 'Price/Wage']}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <ReferenceArea y1={0.5} y2={1.0} fill="#22c55e" fillOpacity={0.1} label="Target 0.5-1.0" />
          <Line
            type="monotone"
            dataKey="price_wage"
            stroke="#f59e0b"
            strokeWidth={2}
            dot={false}
            name="Price/Wage Ratio"
          />
        </ComposedChart>
      </ResponsiveContainer>
      <p className="text-xs text-gray-600 mt-2">
        Green band: 0.5-1.0 target range. Lower = workers can afford more.
      </p>
    </div>
  );
}

// 14. Dividends
export function DividendsChart({ data, title = 'Total Dividends' }: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    dividends: d.total_dividends || 0,
  }));

  return (
    <div className="bg-white rounded-lg shadow p-4">
      <h3 className="text-lg font-semibold mb-4">{title}</h3>
      <ResponsiveContainer width="100%" height={300}>
        <AreaChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis label={{ value: 'Dividends', angle: -90, position: 'insideLeft' }} />
          <Tooltip
            formatter={(value) => [`$${Number(value).toFixed(0)}`, 'Dividends']}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Area
            type="monotone"
            dataKey="dividends"
            stroke="#22c55e"
            fill="#bbf7d0"
            strokeWidth={2}
            name="Total Dividends"
          />
        </AreaChart>
      </ResponsiveContainer>
    </div>
  );
}

// ===== HOUSING =====

// 16b. Rent Growth Chart
export function RentGrowthChart({ data, title = 'Housing Rent Growth' }: ChartProps) {
  const hasHousing = data.some((d) => d.housing_rent_growth !== undefined);
  if (!hasHousing) {
    return null;
  }

  const chartData = data.map((d) => ({
    year: d.step / 12,
    rent_growth: (d.housing_rent_growth || 0) * 100,
    landlord_profit: d.landlord_profit || 0,
  }));

  return (
    <div className="bg-white rounded-lg shadow p-4">
      <h3 className="text-lg font-semibold mb-4">{title}</h3>
      <ResponsiveContainer width="100%" height={300}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis dataKey="year" tickFormatter={(v) => `${v.toFixed(0)}y`} />
          <YAxis
            yAxisId="left"
            tickFormatter={(v) => `${v.toFixed(1)}%`}
            label={{ value: 'Rent Growth %', angle: -90, position: 'insideLeft' }}
          />
          <YAxis
            yAxisId="right"
            orientation="right"
            label={{ value: 'Landlord Profit', angle: 90, position: 'insideRight' }}
          />
          <Tooltip
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          <ReferenceLine y={0} yAxisId="left" stroke="#94a3b8" strokeDasharray="3 3" />
          <Bar
            dataKey="rent_growth"
            fill="#c4b5fd"
            yAxisId="left"
            name="Rent Growth %"
          />
          <Line
            type="monotone"
            dataKey="landlord_profit"
            stroke="#8b5cf6"
            strokeWidth={2}
            dot={false}
            yAxisId="right"
            name="Landlord Profit"
          />
        </ComposedChart>
      </ResponsiveContainer>
    </div>
  );
}
