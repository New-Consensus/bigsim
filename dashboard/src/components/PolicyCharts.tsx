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
  Scatter,
} from 'recharts';
import { StepMetrics } from '@/lib/econsim-api';
import { ChartCard } from './ChartCard';

interface ChartProps {
  data: StepMetrics[];
  title?: string;
}

// ============================================================================
// Helper: compute shading regions from boolean field
// ============================================================================
function computeRegions(
  data: { year: number }[],
  predicate: (d: { year: number }, i: number) => boolean
): { x1: number; x2: number }[] {
  const regions: { x1: number; x2: number }[] = [];
  let start: number | null = null;
  for (let i = 0; i < data.length; i++) {
    const active = predicate(data[i], i);
    if (active && start === null) start = data[i].year;
    if (!active && start !== null) {
      regions.push({ x1: start, x2: data[i].year });
      start = null;
    }
  }
  if (start !== null && data.length > 0) {
    regions.push({ x1: start, x2: data[data.length - 1].year });
  }
  return regions;
}

// ============================================================================
// Chart 8: BailoutTrackerChart ⭐ — THE narrative chart
// ============================================================================
export function BailoutTrackerChart({
  data,
  title = '⭐ Bank Bailouts vs Homeowner Help',
}: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    bank_bailout: d.fed_bank_bailout_cost ?? 0,
    homeowner_help: d.fed_homeowner_bailout_cost ?? 0,
    banks_bailed: d.fed_banks_bailed_out ?? 0,
    homeowners_helped: d.fed_homeowners_helped ?? 0,
  }));

  return (
    <ChartCard
      title={title}
      subtitle="Cumulative cost: who really got rescued?"
      data={chartData}
      columns={['year', 'bank_bailout', 'homeowner_help', 'banks_bailed', 'homeowners_helped']}
    >
      <ResponsiveContainer width="100%" height={350}>
        <ComposedChart data={chartData}>
          <defs>
            <linearGradient id="bankBailoutGrad" x1="0" y1="0" x2="0" y2="1">
              <stop offset="5%" stopColor="#ef4444" stopOpacity={0.4} />
              <stop offset="95%" stopColor="#ef4444" stopOpacity={0.05} />
            </linearGradient>
            <linearGradient id="homeownerHelpGrad" x1="0" y1="0" x2="0" y2="1">
              <stop offset="5%" stopColor="#22c55e" stopOpacity={0.4} />
              <stop offset="95%" stopColor="#22c55e" stopOpacity={0.05} />
            </linearGradient>
          </defs>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis
            dataKey="year"
            tickFormatter={(v) => `${Number(v).toFixed(0)}y`}
          />
          <YAxis
            yAxisId="left"
            tickFormatter={(v) => `$${(Number(v) / 1000).toFixed(0)}k`}
            label={{
              value: 'Cumulative Cost ($)',
              angle: -90,
              position: 'insideLeft',
            }}
          />
          <YAxis
            yAxisId="right"
            orientation="right"
            label={{
              value: 'Count',
              angle: 90,
              position: 'insideRight',
            }}
          />
          <Tooltip
            formatter={(value) => {
              return [`${Number(value ?? 0).toFixed(0)}`, ''];
            }}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          <Area
            yAxisId="left"
            type="monotone"
            dataKey="bank_bailout"
            stroke="#ef4444"
            fill="url(#bankBailoutGrad)"
            strokeWidth={2.5}
            name="Bank Bailouts"
          />
          <Area
            yAxisId="left"
            type="monotone"
            dataKey="homeowner_help"
            stroke="#22c55e"
            fill="url(#homeownerHelpGrad)"
            strokeWidth={2.5}
            name="Homeowner Help"
          />
          <Scatter
            yAxisId="right"
            dataKey="banks_bailed"
            fill="#dc2626"
            name="Banks Bailed Out"
            r={2}
          />
          <Scatter
            yAxisId="right"
            dataKey="homeowners_helped"
            fill="#16a34a"
            name="Homeowners Helped"
            r={2}
          />
        </ComposedChart>
      </ResponsiveContainer>
    </ChartCard>
  );
}

// ============================================================================
// Chart 9: RateTransmissionChart
// ============================================================================
export function RateTransmissionChart({
  data,
  title = 'Interest Rate Transmission',
}: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    fed_funds: (d.fed_funds_rate ?? 0.05) * 100,
    mortgage: (d.mortgage_rate ?? 0.065) * 100,
    corporate: (d.corporate_rate ?? 0.07) * 100,
    isCrisis: !!d.fed_is_crisis_mode,
  }));

  const crisisRegions = computeRegions(
    chartData,
    (_, i) => chartData[i].isCrisis
  );

  return (
    <ChartCard
      title={title}
      data={chartData}
      columns={['year', 'fed_funds', 'mortgage', 'corporate']}
    >
      <ResponsiveContainer width="100%" height={300}>
        <ComposedChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis
            dataKey="year"
            tickFormatter={(v) => `${Number(v).toFixed(0)}y`}
          />
          <YAxis
            tickFormatter={(v) => `${Number(v).toFixed(1)}%`}
            label={{
              value: 'Rate %',
              angle: -90,
              position: 'insideLeft',
            }}
          />
          <Tooltip
            formatter={(value, name) => [
              `${Number(value).toFixed(2)}%`,
              name,
            ]}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          {crisisRegions.map((r, i) => (
            <ReferenceArea
              key={`crisis-${i}`}
              x1={r.x1}
              x2={r.x2}
              fill="#ef4444"
              fillOpacity={0.1}
              label={i === 0 ? { value: '🚨 Crisis', position: 'insideTop' } : undefined}
            />
          ))}
          <Line
            type="monotone"
            dataKey="fed_funds"
            stroke="#3b82f6"
            strokeWidth={3}
            dot={false}
            name="Fed Funds"
          />
          <Line
            type="monotone"
            dataKey="mortgage"
            stroke="#22c55e"
            strokeWidth={1.5}
            dot={false}
            name="Mortgage Rate"
          />
          <Line
            type="monotone"
            dataKey="corporate"
            stroke="#f97316"
            strokeWidth={1.5}
            dot={false}
            name="Corporate Rate"
          />
        </ComposedChart>
      </ResponsiveContainer>
    </ChartCard>
  );
}

// ============================================================================
// Chart 10: QEBalanceSheetChart
// ============================================================================
export function QEBalanceSheetChart({
  data,
  title = 'Fed Balance Sheet & QE',
}: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    balance_sheet: d.fed_balance_sheet ?? 0,
    qe_purchases: d.fed_qe_purchases ?? 0,
    isQE: !!(d.fed_is_qe_active ?? d.fed_is_crisis_mode),
  }));

  const qeRegions = computeRegions(
    chartData,
    (_, i) => chartData[i].isQE
  );

  return (
    <ChartCard
      title={title}
      data={chartData}
      columns={['year', 'balance_sheet', 'qe_purchases']}
    >
      <ResponsiveContainer width="100%" height={300}>
        <ComposedChart data={chartData}>
          <defs>
            <linearGradient id="bsGrad" x1="0" y1="0" x2="0" y2="1">
              <stop offset="5%" stopColor="#3b82f6" stopOpacity={0.3} />
              <stop offset="95%" stopColor="#3b82f6" stopOpacity={0.05} />
            </linearGradient>
          </defs>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis
            dataKey="year"
            tickFormatter={(v) => `${Number(v).toFixed(0)}y`}
          />
          <YAxis
            yAxisId="left"
            tickFormatter={(v) => `$${(Number(v) / 1000).toFixed(0)}k`}
            label={{
              value: 'Balance Sheet ($)',
              angle: -90,
              position: 'insideLeft',
            }}
          />
          <YAxis
            yAxisId="right"
            orientation="right"
            label={{
              value: 'QE Purchases ($)',
              angle: 90,
              position: 'insideRight',
            }}
          />
          <Tooltip
            formatter={(value, name) => [
              `$${Number(value).toFixed(0)}`,
              name,
            ]}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          {qeRegions.map((r, i) => (
            <ReferenceArea
              key={`qe-${i}`}
              yAxisId="left"
              x1={r.x1}
              x2={r.x2}
              fill="#8b5cf6"
              fillOpacity={0.1}
              label={i === 0 ? { value: '📈 QE Active', position: 'insideTop' } : undefined}
            />
          ))}
          <Area
            yAxisId="left"
            type="monotone"
            dataKey="balance_sheet"
            stroke="#3b82f6"
            fill="url(#bsGrad)"
            strokeWidth={2}
            name="Balance Sheet"
          />
          <Bar
            yAxisId="right"
            dataKey="qe_purchases"
            fill="#1e40af"
            name="QE Purchases"
            opacity={0.7}
          />
        </ComposedChart>
      </ResponsiveContainer>
    </ChartCard>
  );
}

// ============================================================================
// Chart 11: StimulusBreakdownChart
// ============================================================================
export function StimulusBreakdownChart({
  data,
  title = 'Fiscal Stimulus Breakdown',
}: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    ui: d.ui_payments_this_month ?? 0,
    enhanced_ui: d.enhanced_ui_payments ?? 0,
    stimulus_checks: d.stimulus_checks_paid ?? 0,
    ppp: d.ppp_disbursed ?? 0,
    infrastructure: d.stimulus_spending ?? 0,
  }));

  return (
    <ChartCard
      title={title}
      data={chartData}
      columns={['year', 'ui', 'enhanced_ui', 'stimulus_checks', 'ppp', 'infrastructure']}
    >
      <ResponsiveContainer width="100%" height={300}>
        <AreaChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis
            dataKey="year"
            tickFormatter={(v) => `${Number(v).toFixed(0)}y`}
          />
          <YAxis
            tickFormatter={(v) => `$${Number(v).toFixed(0)}`}
            label={{
              value: 'Monthly Spending ($)',
              angle: -90,
              position: 'insideLeft',
            }}
          />
          <Tooltip
            formatter={(value, name) => [
              `$${Number(value).toFixed(0)}`,
              name,
            ]}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          <Area
            type="monotone"
            dataKey="ui"
            stackId="1"
            stroke="#3b82f6"
            fill="#3b82f6"
            fillOpacity={0.7}
            name="Unemployment Insurance"
          />
          <Area
            type="monotone"
            dataKey="enhanced_ui"
            stackId="1"
            stroke="#93c5fd"
            fill="#93c5fd"
            fillOpacity={0.7}
            name="Enhanced UI"
          />
          <Area
            type="monotone"
            dataKey="stimulus_checks"
            stackId="1"
            stroke="#22c55e"
            fill="#22c55e"
            fillOpacity={0.7}
            name="Stimulus Checks"
          />
          <Area
            type="monotone"
            dataKey="ppp"
            stackId="1"
            stroke="#eab308"
            fill="#eab308"
            fillOpacity={0.7}
            name="PPP Loans"
          />
          <Area
            type="monotone"
            dataKey="infrastructure"
            stackId="1"
            stroke="#f97316"
            fill="#f97316"
            fillOpacity={0.7}
            name="Infrastructure"
          />
        </AreaChart>
      </ResponsiveContainer>
    </ChartCard>
  );
}

// ============================================================================
// Chart 12: StimulusRecipientsChart
// ============================================================================
export function StimulusRecipientsChart({
  data,
  title = 'Stimulus Recipients',
}: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    n_ui: d.n_receiving_ui ?? 0,
    n_enhanced_ui: d.n_receiving_enhanced_ui ?? 0,
    n_ppp: d.n_ppp_firms ?? 0,
    isStimulus: !!d.stimulus_is_active,
  }));

  const stimRegions = computeRegions(
    chartData,
    (_, i) => chartData[i].isStimulus
  );

  return (
    <ChartCard
      title={title}
      data={chartData}
      columns={['year', 'n_ui', 'n_enhanced_ui', 'n_ppp']}
    >
      <ResponsiveContainer width="100%" height={300}>
        <ComposedChart data={chartData}>
          <defs>
            <linearGradient id="uiGrad" x1="0" y1="0" x2="0" y2="1">
              <stop offset="5%" stopColor="#3b82f6" stopOpacity={0.3} />
              <stop offset="95%" stopColor="#3b82f6" stopOpacity={0.05} />
            </linearGradient>
            <linearGradient id="euiGrad" x1="0" y1="0" x2="0" y2="1">
              <stop offset="5%" stopColor="#93c5fd" stopOpacity={0.3} />
              <stop offset="95%" stopColor="#93c5fd" stopOpacity={0.05} />
            </linearGradient>
          </defs>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis
            dataKey="year"
            tickFormatter={(v) => `${Number(v).toFixed(0)}y`}
          />
          <YAxis
            yAxisId="left"
            label={{
              value: 'Households',
              angle: -90,
              position: 'insideLeft',
            }}
          />
          <YAxis
            yAxisId="right"
            orientation="right"
            label={{
              value: 'PPP Firms',
              angle: 90,
              position: 'insideRight',
            }}
          />
          <Tooltip
            formatter={(value, name) => [
              Number(value).toFixed(0),
              name,
            ]}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          {stimRegions.map((r, i) => (
            <ReferenceArea
              key={`stim-${i}`}
              yAxisId="left"
              x1={r.x1}
              x2={r.x2}
              fill="#22c55e"
              fillOpacity={0.1}
              label={i === 0 ? { value: '💰 Stimulus Active', position: 'insideTop' } : undefined}
            />
          ))}
          <Area
            yAxisId="left"
            type="monotone"
            dataKey="n_ui"
            stackId="1"
            stroke="#3b82f6"
            fill="url(#uiGrad)"
            strokeWidth={2}
            name="Receiving UI"
          />
          <Area
            yAxisId="left"
            type="monotone"
            dataKey="n_enhanced_ui"
            stackId="1"
            stroke="#93c5fd"
            fill="url(#euiGrad)"
            strokeWidth={2}
            name="Receiving Enhanced UI"
          />
          <Line
            yAxisId="right"
            type="monotone"
            dataKey="n_ppp"
            stroke="#f97316"
            strokeWidth={2}
            dot={false}
            name="PPP Firms"
          />
        </ComposedChart>
      </ResponsiveContainer>
    </ChartCard>
  );
}

// ============================================================================
// Chart 13: SectorEmploymentChart
// ============================================================================
export function SectorEmploymentChart({
  data,
  title = 'Employment by Sector',
}: ChartProps) {
  const chartData = data.map((d) => ({
    year: d.step / 12,
    private: d.private_employment ?? 0,
    government: d.government_employment ?? 0,
    nonprofit: d.nonprofit_employment ?? 0,
    contractor: d.contractor_employment ?? 0,
    self_employed: d.self_employed_employment ?? 0,
  }));

  return (
    <ChartCard
      title={title}
      data={chartData}
      columns={['year', 'private', 'government', 'nonprofit', 'contractor', 'self_employed']}
    >
      <ResponsiveContainer width="100%" height={300}>
        <AreaChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" />
          <XAxis
            dataKey="year"
            tickFormatter={(v) => `${Number(v).toFixed(0)}y`}
          />
          <YAxis
            label={{
              value: 'Employed',
              angle: -90,
              position: 'insideLeft',
            }}
          />
          <Tooltip
            formatter={(value, name) => [
              Number(value).toFixed(0),
              name,
            ]}
            labelFormatter={(v) => `Year ${Number(v).toFixed(1)}`}
          />
          <Legend />
          <Area
            type="monotone"
            dataKey="private"
            stackId="1"
            stroke="#3b82f6"
            fill="#3b82f6"
            fillOpacity={0.7}
            name="Private"
          />
          <Area
            type="monotone"
            dataKey="government"
            stackId="1"
            stroke="#22c55e"
            fill="#22c55e"
            fillOpacity={0.7}
            name="Government"
          />
          <Area
            type="monotone"
            dataKey="nonprofit"
            stackId="1"
            stroke="#8b5cf6"
            fill="#8b5cf6"
            fillOpacity={0.7}
            name="Nonprofit"
          />
          <Area
            type="monotone"
            dataKey="contractor"
            stackId="1"
            stroke="#f97316"
            fill="#f97316"
            fillOpacity={0.7}
            name="Contractors"
          />
          <Area
            type="monotone"
            dataKey="self_employed"
            stackId="1"
            stroke="#14b8a6"
            fill="#14b8a6"
            fillOpacity={0.7}
            name="Self-Employed"
          />
        </AreaChart>
      </ResponsiveContainer>
    </ChartCard>
  );
}
