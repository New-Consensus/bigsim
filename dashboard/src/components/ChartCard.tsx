'use client';

import { ReactNode } from 'react';
import { CopyChartData } from './CopyChartData';

interface ChartCardProps {
  title: string;
  data?: Record<string, unknown>[];
  columns?: string[];
  subtitle?: string;
  children: ReactNode;
}

export function ChartCard({ title, data, columns, subtitle, children }: ChartCardProps) {
  return (
    <div className="bg-white rounded-lg shadow p-4">
      <div className="flex items-center justify-between mb-4">
        <h3 className="text-lg font-semibold">{title}</h3>
        {data && data.length > 0 && (
          <CopyChartData data={data} columns={columns} title={title} subtitle={subtitle} />
        )}
      </div>
      {subtitle && (
        <p className="text-xs text-gray-600 -mt-3 mb-4">{subtitle}</p>
      )}
      {children}
    </div>
  );
}
