"use client";

import {
  ResponsiveContainer,
  LineChart,
  Line,
  XAxis,
  YAxis,
  Tooltip,
  CartesianGrid,
} from "recharts";

interface ScheduleChartProps {
  schedule: Array<{ date: string; value: number }>;
  interpolation?: "step" | "linear";
  units?: string;
}

function formatValue(val: number, units?: string): string {
  if (units === "usd_per_month") return `$${val.toLocaleString()}/mo`;
  if (units === "fraction" || units === "rate") return `${(val * 100).toFixed(1)}%`;
  return val.toLocaleString();
}

export function ScheduleChart({ schedule, interpolation = "step", units }: ScheduleChartProps) {
  if (!schedule || schedule.length < 2) return null;

  const data = schedule.map((s) => ({
    date: s.date,
    value: s.value,
  }));

  return (
    <div className="w-full h-40 mt-3">
      <ResponsiveContainer width="100%" height="100%">
        <LineChart data={data} margin={{ top: 5, right: 10, bottom: 5, left: 10 }}>
          <CartesianGrid strokeDasharray="3 3" stroke="var(--color-border)" />
          <XAxis
            dataKey="date"
            tick={{ fontSize: 10, fill: "var(--nc-dark-50)" }}
            tickLine={false}
          />
          <YAxis
            tick={{ fontSize: 10, fill: "var(--nc-dark-50)" }}
            tickLine={false}
            width={60}
            tickFormatter={(v) => formatValue(v, units)}
          />
          <Tooltip
            contentStyle={{
              backgroundColor: "white",
              border: "1px solid var(--color-border)",
              borderRadius: "8px",
              fontSize: "12px",
            }}
            formatter={(val) => [formatValue(Number(val ?? 0), units), "Value"]}
          />
          <Line
            type={interpolation === "step" ? "stepAfter" : "linear"}
            dataKey="value"
            stroke="var(--nc-blue)"
            strokeWidth={2}
            dot={{ r: 3, fill: "var(--nc-blue)" }}
            activeDot={{ r: 5 }}
          />
        </LineChart>
      </ResponsiveContainer>
    </div>
  );
}
