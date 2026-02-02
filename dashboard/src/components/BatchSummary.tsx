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
} from 'recharts';
import { BatchResult, EconomySnapshot } from '@/lib/api';

interface BatchSummaryProps {
  result: BatchResult;
}

export function BatchSummary({ result }: BatchSummaryProps) {
  const { runs, stats, config } = result;

  // Compute percentile bands across all runs at each time point
  const aggregatedData = computePercentileBands(runs.map((r) => r.history));

  return (
    <div className="space-y-6">
      {/* Stats cards */}
      <div className="grid grid-cols-2 md:grid-cols-4 gap-4">
        <StatCard
          label="Avg Final Unemployment"
          value={`${(stats.unemployment.mean * 100).toFixed(1)}%`}
          subtext={`±${(stats.unemployment.std * 100).toFixed(1)}%`}
        />
        <StatCard
          label="Unemployment Range"
          value={`${(stats.unemployment.min * 100).toFixed(1)}% - ${(stats.unemployment.max * 100).toFixed(1)}%`}
        />
        <StatCard
          label="Avg Final GDP"
          value={`${(stats.gdp.mean / 1000000).toFixed(2)}M`}
          subtext={`±${(stats.gdp.std / 1000000).toFixed(2)}M`}
        />
        <StatCard
          label="Avg Interventions"
          value={stats.interventions.mean.toFixed(1)}
          subtext={`${stats.interventions.total} total`}
        />
      </div>

      {/* Fan chart - Unemployment */}
      <div className="bg-white rounded-lg shadow p-4">
        <h3 className="text-lg font-semibold mb-4">
          Unemployment Distribution ({config.runs} runs)
        </h3>
        <ResponsiveContainer width="100%" height={300}>
          <ComposedChart data={aggregatedData}>
            <CartesianGrid strokeDasharray="3 3" stroke="#e5e7eb" />
            <XAxis
              dataKey="year"
              label={{ value: 'Years', position: 'bottom', offset: -5 }}
            />
            <YAxis
              tickFormatter={(v) => `${(v * 100).toFixed(0)}%`}
              domain={[0.1, 0.25]}
              width={60}
            />
            <Tooltip
              formatter={(value) => `${(Number(value) * 100).toFixed(1)}%`}
              labelFormatter={(year) => `Year ${year}`}
            />
            <Legend />

            {/* Percentile bands */}
            <Area
              type="monotone"
              dataKey="unemp_p90"
              stroke="none"
              fill="#fee2e2"
              name="90th percentile"
            />
            <Area
              type="monotone"
              dataKey="unemp_p10"
              stroke="none"
              fill="#ffffff"
              name="10th percentile"
            />
            <Line
              type="monotone"
              dataKey="unemp_median"
              stroke="#ef4444"
              strokeWidth={2}
              dot={false}
              name="Median"
            />
          </ComposedChart>
        </ResponsiveContainer>
      </div>

      {/* Fan chart - GDP */}
      <div className="bg-white rounded-lg shadow p-4">
        <h3 className="text-lg font-semibold mb-4">
          GDP Distribution ({config.runs} runs)
        </h3>
        <ResponsiveContainer width="100%" height={300}>
          <ComposedChart data={aggregatedData}>
            <CartesianGrid strokeDasharray="3 3" stroke="#e5e7eb" />
            <XAxis
              dataKey="year"
              label={{ value: 'Years', position: 'bottom', offset: -5 }}
            />
            <YAxis
              tickFormatter={(v) => `${(v / 1000000).toFixed(1)}M`}
              width={80}
            />
            <Tooltip
              formatter={(value) => `${(Number(value) / 1000000).toFixed(2)}M`}
              labelFormatter={(year) => `Year ${year}`}
            />
            <Legend />

            <Area
              type="monotone"
              dataKey="gdp_p90"
              stroke="none"
              fill="#dbeafe"
              name="90th percentile"
            />
            <Area
              type="monotone"
              dataKey="gdp_p10"
              stroke="none"
              fill="#ffffff"
              name="10th percentile"
            />
            <Line
              type="monotone"
              dataKey="gdp_median"
              stroke="#3b82f6"
              strokeWidth={2}
              dot={false}
              name="Median"
            />
          </ComposedChart>
        </ResponsiveContainer>
      </div>

      {/* Individual run trajectories (spaghetti plot) */}
      <div className="bg-white rounded-lg shadow p-4">
        <h3 className="text-lg font-semibold mb-4">
          Individual Run Trajectories (Unemployment)
        </h3>
        <ResponsiveContainer width="100%" height={300}>
          <LineChart>
            <CartesianGrid strokeDasharray="3 3" stroke="#e5e7eb" />
            <XAxis
              dataKey="year"
              type="number"
              domain={[0, config.periods / 4]}
              label={{ value: 'Years', position: 'bottom', offset: -5 }}
            />
            <YAxis
              tickFormatter={(v) => `${(v * 100).toFixed(0)}%`}
              domain={[0.1, 0.25]}
              width={60}
            />
            <Tooltip
              formatter={(value) => `${(Number(value) * 100).toFixed(1)}%`}
            />
            {runs.map((run, i) => (
              <Line
                key={i}
                data={run.history.map((h) => ({
                  year: h.t / 4,
                  unemp: h.unemployment_rate,
                }))}
                dataKey="unemp"
                stroke={`hsl(${(i * 360) / runs.length}, 70%, 50%)`}
                strokeWidth={1}
                strokeOpacity={0.5}
                dot={false}
                name={`Run ${run.run}`}
              />
            ))}
          </LineChart>
        </ResponsiveContainer>
      </div>
    </div>
  );
}

function StatCard({
  label,
  value,
  subtext,
}: {
  label: string;
  value: string;
  subtext?: string;
}) {
  return (
    <div className="bg-white rounded-lg shadow p-4">
      <p className="text-sm text-gray-600">{label}</p>
      <p className="text-2xl font-bold">{value}</p>
      {subtext && <p className="text-xs text-gray-400">{subtext}</p>}
    </div>
  );
}

function computePercentileBands(
  allHistories: EconomySnapshot[][]
): Array<{
  year: number;
  unemp_median: number;
  unemp_p10: number;
  unemp_p90: number;
  gdp_median: number;
  gdp_p10: number;
  gdp_p90: number;
}> {
  if (allHistories.length === 0) return [];

  // Get all unique time points
  const timePoints = [...new Set(allHistories[0].map((h) => h.t))].sort(
    (a, b) => a - b
  );

  return timePoints.map((t) => {
    // Get all values at this time point
    const unempValues: number[] = [];
    const gdpValues: number[] = [];

    for (const history of allHistories) {
      const point = history.find((h) => h.t === t);
      if (point) {
        unempValues.push(point.unemployment_rate);
        gdpValues.push(point.gdp);
      }
    }

    unempValues.sort((a, b) => a - b);
    gdpValues.sort((a, b) => a - b);

    const percentile = (arr: number[], p: number) => {
      const idx = Math.floor(arr.length * p);
      return arr[Math.min(idx, arr.length - 1)];
    };

    return {
      year: t / 4,
      unemp_median: percentile(unempValues, 0.5),
      unemp_p10: percentile(unempValues, 0.1),
      unemp_p90: percentile(unempValues, 0.9),
      gdp_median: percentile(gdpValues, 0.5),
      gdp_p10: percentile(gdpValues, 0.1),
      gdp_p90: percentile(gdpValues, 0.9),
    };
  });
}
