'use client';

import {
  AreaChart,
  Area,
  XAxis,
  YAxis,
  CartesianGrid,
  Tooltip,
  ResponsiveContainer,
  Legend,
} from 'recharts';
import { EconomySnapshot, Intervention } from '@/lib/api';

interface PolicyPanelProps {
  data: EconomySnapshot[];
  interventions: Intervention[];
}

export function PolicyPanel({ data, interventions }: PolicyPanelProps) {
  // Build timeline of policy settings
  const chartData = data.map((d) => ({
    year: d.t / 4,
    interest_rate: d.interest_rate * 100,
    income_tax: d.income_tax * 100,
    corporate_tax: d.corporate_tax * 100,
  }));

  return (
    <div className="bg-white rounded-lg shadow p-4">
      <h3 className="text-lg font-semibold mb-4">Policy Settings Over Time</h3>
      <ResponsiveContainer width="100%" height={300}>
        <AreaChart data={chartData}>
          <CartesianGrid strokeDasharray="3 3" stroke="#e5e7eb" />
          <XAxis
            dataKey="year"
            label={{ value: 'Years', position: 'bottom', offset: -5 }}
            tickFormatter={(v) => `${v.toFixed(0)}`}
          />
          <YAxis
            tickFormatter={(v) => `${v.toFixed(1)}%`}
            width={60}
          />
          <Tooltip
            formatter={(value) => [`${Number(value).toFixed(2)}%`]}
            labelFormatter={(year) => `Year ${Number(year).toFixed(1)}`}
          />
          <Legend />
          <Area
            type="stepAfter"
            dataKey="interest_rate"
            stackId="1"
            stroke="#3b82f6"
            fill="#93c5fd"
            name="Interest Rate"
          />
          <Area
            type="stepAfter"
            dataKey="income_tax"
            stackId="2"
            stroke="#10b981"
            fill="#6ee7b7"
            name="Income Tax"
          />
          <Area
            type="stepAfter"
            dataKey="corporate_tax"
            stackId="3"
            stroke="#f59e0b"
            fill="#fcd34d"
            name="Corporate Tax"
          />
        </AreaChart>
      </ResponsiveContainer>

      {/* Interventions table */}
      {interventions.length > 0 && (
        <div className="mt-4">
          <h4 className="font-medium text-sm mb-2">
            Interventions ({interventions.length})
          </h4>
          <div className="max-h-48 overflow-y-auto">
            <table className="w-full text-sm">
              <thead className="bg-gray-50">
                <tr>
                  <th className="px-2 py-1 text-left">Year</th>
                  <th className="px-2 py-1 text-left">Issues</th>
                  <th className="px-2 py-1 text-left">Changes</th>
                </tr>
              </thead>
              <tbody>
                {interventions.map((intervention, i) => (
                  <tr key={i} className="border-t">
                    <td className="px-2 py-1">
                      {(intervention.period / 4).toFixed(1)}
                    </td>
                    <td className="px-2 py-1 text-xs">
                      {intervention.issues.map((issue) => (
                        <span
                          key={issue}
                          className="inline-block bg-red-100 text-red-800 rounded px-1 mr-1"
                        >
                          {issue.split(':')[0]}
                        </span>
                      ))}
                    </td>
                    <td className="px-2 py-1 text-xs font-mono">
                      {Object.entries(intervention.changes).map(([k, v]) => (
                        <div key={k}>
                          {k}: {typeof v === 'number' ? v.toFixed(4) : v}
                        </div>
                      ))}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      )}
    </div>
  );
}
