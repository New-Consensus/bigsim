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
  ReferenceLine,
  ReferenceArea,
} from 'recharts';
import { EconomySnapshot, Intervention } from '@/lib/api';

interface TimeSeriesChartProps {
  data: EconomySnapshot[];
  interventions?: Intervention[];
  dataKey: keyof EconomySnapshot;
  label: string;
  color?: string;
  formatValue?: (value: number) => string;
  targetRange?: { min: number; max: number };
  showInterventions?: boolean;
}

export function TimeSeriesChart({
  data,
  interventions = [],
  dataKey,
  label,
  color = '#3b82f6',
  formatValue = (v) => v.toFixed(2),
  targetRange,
  showInterventions = true,
}: TimeSeriesChartProps) {
  // Convert periods to years (4 periods = 1 year)
  const chartData = data.map((d) => ({
    ...d,
    year: d.t / 4,
    [dataKey]: d[dataKey],
  }));

  const interventionPeriods = new Set(interventions.map((i) => i.period));

  return (
    <div className="bg-white rounded-lg shadow p-4">
      <h3 className="text-lg font-semibold mb-4">{label}</h3>
      <ResponsiveContainer width="100%" height={300}>
        <LineChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" stroke="#e5e7eb" />
          <XAxis
            dataKey="year"
            label={{ value: 'Years', position: 'bottom', offset: -5 }}
            tickFormatter={(v) => `${v.toFixed(0)}`}
          />
          <YAxis
            tickFormatter={formatValue}
            width={80}
          />
          <Tooltip
            formatter={(value) => [formatValue(Number(value)), label]}
            labelFormatter={(year) => `Year ${Number(year).toFixed(1)}`}
          />
          <Legend />

          {/* Target range shading */}
          {targetRange && (
            <ReferenceArea
              y1={targetRange.min}
              y2={targetRange.max}
              fill="#22c55e"
              fillOpacity={0.1}
              strokeOpacity={0}
            />
          )}

          {/* Intervention markers */}
          {showInterventions &&
            interventions.map((intervention, i) => (
              <ReferenceLine
                key={i}
                x={intervention.period / 4}
                stroke="#ef4444"
                strokeDasharray="3 3"
                strokeWidth={1}
              />
            ))}

          <Line
            type="monotone"
            dataKey={dataKey}
            stroke={color}
            strokeWidth={2}
            dot={false}
            name={label}
          />
        </LineChart>
      </ResponsiveContainer>
      {showInterventions && interventions.length > 0 && (
        <p className="text-xs text-gray-600 mt-2">
          Red dashed lines indicate policy interventions ({interventions.length} total)
        </p>
      )}
    </div>
  );
}

// Specialized chart for unemployment with target band
export function UnemploymentChart({
  data,
  interventions,
}: {
  data: EconomySnapshot[];
  interventions?: Intervention[];
}) {
  return (
    <TimeSeriesChart
      data={data}
      interventions={interventions}
      dataKey="unemployment_rate"
      label="Unemployment Rate"
      color="#ef4444"
      formatValue={(v) => `${(v * 100).toFixed(1)}%`}
      targetRange={{ min: 0.12, max: 0.18 }}
    />
  );
}

// GDP chart
export function GDPChart({
  data,
  interventions,
}: {
  data: EconomySnapshot[];
  interventions?: Intervention[];
}) {
  return (
    <TimeSeriesChart
      data={data}
      interventions={interventions}
      dataKey="gdp"
      label="Real GDP"
      color="#3b82f6"
      formatValue={(v) => `${(v / 1000000).toFixed(2)}M`}
    />
  );
}

// GDP Growth chart
export function GDPGrowthChart({
  data,
  interventions,
}: {
  data: EconomySnapshot[];
  interventions?: Intervention[];
}) {
  return (
    <TimeSeriesChart
      data={data}
      interventions={interventions}
      dataKey="gdp_growth"
      label="GDP Growth (Quarterly)"
      color="#8b5cf6"
      formatValue={(v) => `${(v * 100).toFixed(2)}%`}
      targetRange={{ min: -0.02, max: 0.04 }}
    />
  );
}

// Government Debt chart
export function DebtChart({
  data,
  interventions,
}: {
  data: EconomySnapshot[];
  interventions?: Intervention[];
}) {
  return (
    <TimeSeriesChart
      data={data}
      interventions={interventions}
      dataKey="govt_debt"
      label="Government Debt"
      color="#f59e0b"
      formatValue={(v) => `${(v / 1000000).toFixed(2)}M`}
    />
  );
}

// ============================================================================
// PHASE 4: Creative Destruction & Productivity Charts
// ============================================================================

// Firm Count chart (Phase 1 & 2)
export function FirmCountChart({
  data,
  interventions,
}: {
  data: EconomySnapshot[];
  interventions?: Intervention[];
}) {
  // Only show if we have active_firms data
  const hasData = data.some((d) => d.active_firms !== undefined);
  if (!hasData) return null;

  return (
    <TimeSeriesChart
      data={data}
      interventions={interventions}
      dataKey="active_firms"
      label="Active Firms"
      color="#10b981"
      formatValue={(v) => Math.round(v).toString()}
    />
  );
}

// Productivity chart (Phase 3)
export function ProductivityChart({
  data,
  interventions,
}: {
  data: EconomySnapshot[];
  interventions?: Intervention[];
}) {
  // Only show if we have productivity data
  const hasData = data.some((d) => d.avg_productivity !== undefined);
  if (!hasData) return null;

  return (
    <TimeSeriesChart
      data={data}
      interventions={interventions}
      dataKey="avg_productivity"
      label="Average Productivity"
      color="#6366f1"
      formatValue={(v) => v.toFixed(4)}
    />
  );
}

// Productivity Growth chart (Phase 3)
export function ProductivityGrowthChart({
  data,
  interventions,
}: {
  data: EconomySnapshot[];
  interventions?: Intervention[];
}) {
  // Only show if we have productivity growth data
  const hasData = data.some((d) => d.productivity_growth_pct !== undefined);
  if (!hasData) return null;

  return (
    <TimeSeriesChart
      data={data}
      interventions={interventions}
      dataKey="productivity_growth_pct"
      label="Cumulative Productivity Growth"
      color="#8b5cf6"
      formatValue={(v) => `${v.toFixed(1)}%`}
    />
  );
}

// Firm Dynamics chart - shows births and deaths over time (Phase 1 & 2)
export function FirmDynamicsChart({
  data,
  interventions = [],
}: {
  data: EconomySnapshot[];
  interventions?: Intervention[];
}) {
  // Only show if we have exit/entry data
  const hasData = data.some(
    (d) => d.total_exits !== undefined || d.total_entries !== undefined
  );
  if (!hasData) return null;

  // Convert periods to years and prepare data
  const chartData = data.map((d) => ({
    year: d.t / 4,
    exits: d.total_exits ?? 0,
    entries: d.total_entries ?? 0,
    net: (d.total_entries ?? 0) - (d.total_exits ?? 0),
  }));

  return (
    <div className="bg-white rounded-lg shadow p-4">
      <h3 className="text-lg font-semibold mb-4">Firm Births & Deaths (Cumulative)</h3>
      <ResponsiveContainer width="100%" height={300}>
        <LineChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" stroke="#e5e7eb" />
          <XAxis
            dataKey="year"
            label={{ value: 'Years', position: 'bottom', offset: -5 }}
            tickFormatter={(v) => `${v.toFixed(0)}`}
          />
          <YAxis width={60} />
          <Tooltip
            labelFormatter={(year) => `Year ${Number(year).toFixed(1)}`}
          />
          <Legend />

          {/* Intervention markers */}
          {interventions.map((intervention, i) => (
            <ReferenceLine
              key={i}
              x={intervention.period / 4}
              stroke="#9ca3af"
              strokeDasharray="3 3"
              strokeWidth={1}
            />
          ))}

          <Line
            type="monotone"
            dataKey="entries"
            stroke="#10b981"
            strokeWidth={2}
            dot={false}
            name="Firms Born"
          />
          <Line
            type="monotone"
            dataKey="exits"
            stroke="#ef4444"
            strokeWidth={2}
            dot={false}
            name="Firms Died"
          />
          <Line
            type="monotone"
            dataKey="net"
            stroke="#6366f1"
            strokeWidth={2}
            strokeDasharray="5 5"
            dot={false}
            name="Net Change"
          />
        </LineChart>
      </ResponsiveContainer>
      <p className="text-xs text-gray-600 mt-2">
        Green = new firms entering, Red = firms exiting, Purple dashed = net change
      </p>
    </div>
  );
}

// ============================================================================
// PHASE 5: AI Revolution Charts
// ============================================================================

// AI Adoption chart - shows AI adoption percentage over time
export function AIAdoptionChart({
  data,
  interventions = [],
}: {
  data: EconomySnapshot[];
  interventions?: Intervention[];
}) {
  // Only show if we have AI data
  const hasData = data.some((d) => d.ai_adoption_pct !== undefined);
  if (!hasData) return null;

  return (
    <TimeSeriesChart
      data={data}
      interventions={interventions}
      dataKey="ai_adoption_pct"
      label="AI Adoption Rate"
      color="#dc2626"
      formatValue={(v) => `${v.toFixed(1)}%`}
    />
  );
}

// AI Firms vs Non-AI Firms chart
export function AIFirmsSplitChart({
  data,
  interventions = [],
}: {
  data: EconomySnapshot[];
  interventions?: Intervention[];
}) {
  // Only show if we have AI firm data
  const hasData = data.some((d) => d.ai_firms_count !== undefined);
  if (!hasData) return null;

  // Convert periods to years and prepare data
  const chartData = data.map((d) => ({
    year: d.t / 4,
    ai_firms: d.ai_firms_count ?? 0,
    non_ai_firms: d.non_ai_firms_count ?? 0,
    total: (d.ai_firms_count ?? 0) + (d.non_ai_firms_count ?? 0),
  }));

  return (
    <div className="bg-white rounded-lg shadow p-4">
      <h3 className="text-lg font-semibold mb-4">🤖 AI vs Non-AI Firms</h3>
      <ResponsiveContainer width="100%" height={300}>
        <LineChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" stroke="#e5e7eb" />
          <XAxis
            dataKey="year"
            label={{ value: 'Years', position: 'bottom', offset: -5 }}
            tickFormatter={(v) => `${v.toFixed(0)}`}
          />
          <YAxis width={60} />
          <Tooltip
            labelFormatter={(year) => `Year ${Number(year).toFixed(1)}`}
          />
          <Legend />

          {/* Intervention markers */}
          {interventions.map((intervention, i) => (
            <ReferenceLine
              key={i}
              x={intervention.period / 4}
              stroke="#9ca3af"
              strokeDasharray="3 3"
              strokeWidth={1}
            />
          ))}

          <Line
            type="monotone"
            dataKey="ai_firms"
            stroke="#dc2626"
            strokeWidth={2}
            dot={false}
            name="AI Firms"
          />
          <Line
            type="monotone"
            dataKey="non_ai_firms"
            stroke="#6b7280"
            strokeWidth={2}
            dot={false}
            name="Non-AI Firms"
          />
          <Line
            type="monotone"
            dataKey="total"
            stroke="#3b82f6"
            strokeWidth={1}
            strokeDasharray="5 5"
            dot={false}
            name="Total"
          />
        </LineChart>
      </ResponsiveContainer>
      <p className="text-xs text-gray-600 mt-2">
        Red = AI-enabled firms, Gray = traditional firms
      </p>
    </div>
  );
}

// AI Employment Impact chart
export function AIEmploymentChart({
  data,
  interventions = [],
}: {
  data: EconomySnapshot[];
  interventions?: Intervention[];
}) {
  // Only show if we have AI employment data
  const hasData = data.some((d) => d.ai_employment !== undefined);
  if (!hasData) return null;

  // Convert periods to years and prepare data
  const chartData = data.map((d) => ({
    year: d.t / 4,
    ai_employment: d.ai_employment ?? 0,
    non_ai_employment: d.non_ai_employment ?? 0,
    total: (d.ai_employment ?? 0) + (d.non_ai_employment ?? 0),
    unemployment_rate: (d.unemployment_rate ?? 0) * 100,
  }));

  return (
    <div className="bg-white rounded-lg shadow p-4">
      <h3 className="text-lg font-semibold mb-4">👷 Employment by Firm Type</h3>
      <ResponsiveContainer width="100%" height={300}>
        <LineChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" stroke="#e5e7eb" />
          <XAxis
            dataKey="year"
            label={{ value: 'Years', position: 'bottom', offset: -5 }}
            tickFormatter={(v) => `${v.toFixed(0)}`}
          />
          <YAxis width={80} />
          <Tooltip
            labelFormatter={(year) => `Year ${Number(year).toFixed(1)}`}
          />
          <Legend />

          {/* Intervention markers */}
          {interventions.map((intervention, i) => (
            <ReferenceLine
              key={i}
              x={intervention.period / 4}
              stroke="#9ca3af"
              strokeDasharray="3 3"
              strokeWidth={1}
            />
          ))}

          <Line
            type="monotone"
            dataKey="ai_employment"
            stroke="#dc2626"
            strokeWidth={2}
            dot={false}
            name="AI Firm Employment"
          />
          <Line
            type="monotone"
            dataKey="non_ai_employment"
            stroke="#6b7280"
            strokeWidth={2}
            dot={false}
            name="Non-AI Firm Employment"
          />
          <Line
            type="monotone"
            dataKey="total"
            stroke="#10b981"
            strokeWidth={2}
            strokeDasharray="5 5"
            dot={false}
            name="Total Employment"
          />
        </LineChart>
      </ResponsiveContainer>
      <p className="text-xs text-gray-600 mt-2">
        Shows how employment shifts from traditional firms to AI firms (which need fewer workers)
      </p>
    </div>
  );
}

// AI Productivity Gap chart - shows AI vs non-AI productivity
export function AIProductivityGapChart({
  data,
  interventions = [],
}: {
  data: EconomySnapshot[];
  interventions?: Intervention[];
}) {
  // Only show if we have AI productivity data
  const hasData = data.some((d) => d.avg_ai_productivity !== undefined);
  if (!hasData) return null;

  // Convert periods to years and prepare data
  const chartData = data.map((d) => ({
    year: d.t / 4,
    ai_productivity: d.avg_ai_productivity ?? 0,
    non_ai_productivity: d.avg_non_ai_productivity ?? 0,
  }));

  return (
    <div className="bg-white rounded-lg shadow p-4">
      <h3 className="text-lg font-semibold mb-4">⚡ AI vs Non-AI Productivity</h3>
      <ResponsiveContainer width="100%" height={300}>
        <LineChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" stroke="#e5e7eb" />
          <XAxis
            dataKey="year"
            label={{ value: 'Years', position: 'bottom', offset: -5 }}
            tickFormatter={(v) => `${v.toFixed(0)}`}
          />
          <YAxis width={80} tickFormatter={(v) => v.toFixed(3)} />
          <Tooltip
            labelFormatter={(year) => `Year ${Number(year).toFixed(1)}`}
            formatter={(value) => [Number(value).toFixed(4), '']}
          />
          <Legend />

          {/* Intervention markers */}
          {interventions.map((intervention, i) => (
            <ReferenceLine
              key={i}
              x={intervention.period / 4}
              stroke="#9ca3af"
              strokeDasharray="3 3"
              strokeWidth={1}
            />
          ))}

          <Line
            type="monotone"
            dataKey="ai_productivity"
            stroke="#dc2626"
            strokeWidth={2}
            dot={false}
            name="AI Firm Productivity"
          />
          <Line
            type="monotone"
            dataKey="non_ai_productivity"
            stroke="#6b7280"
            strokeWidth={2}
            dot={false}
            name="Non-AI Firm Productivity"
          />
        </LineChart>
      </ResponsiveContainer>
      <p className="text-xs text-gray-600 mt-2">
        AI firms have dramatically higher productivity due to automation
      </p>
    </div>
  );
}
