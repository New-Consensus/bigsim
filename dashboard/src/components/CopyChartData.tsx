'use client';

import { useState, useCallback } from 'react';
import { Copy, Check } from 'lucide-react';

interface CopyChartDataProps {
  data: Record<string, unknown>[];
  columns?: string[];
}

function formatValue(value: unknown): string {
  if (value === null || value === undefined) return '';
  if (typeof value === 'number') {
    if (Number.isInteger(value)) return value.toString();
    // Large numbers: 1 decimal. Small numbers: 2-4 decimals.
    const abs = Math.abs(value);
    if (abs >= 1000) return value.toFixed(1);
    if (abs >= 1) return value.toFixed(2);
    if (abs >= 0.01) return value.toFixed(3);
    return value.toFixed(4);
  }
  return String(value);
}

export function CopyChartData({ data, columns }: CopyChartDataProps) {
  const [copied, setCopied] = useState(false);

  const handleCopy = useCallback(async () => {
    if (!data || data.length === 0) return;

    const keys = columns ?? Object.keys(data[0]).filter(
      (k) => typeof data[0][k] !== 'object' || data[0][k] === null
    );

    const header = keys.join('\t');
    const rows = data.map((row) =>
      keys.map((k) => formatValue(row[k])).join('\t')
    );
    const tsv = [header, ...rows].join('\n');

    try {
      await navigator.clipboard.writeText(tsv);
      setCopied(true);
      setTimeout(() => setCopied(false), 1500);
    } catch {
      // Fallback for older browsers
      const textarea = document.createElement('textarea');
      textarea.value = tsv;
      textarea.style.position = 'fixed';
      textarea.style.opacity = '0';
      document.body.appendChild(textarea);
      textarea.select();
      document.execCommand('copy');
      document.body.removeChild(textarea);
      setCopied(true);
      setTimeout(() => setCopied(false), 1500);
    }
  }, [data, columns]);

  return (
    <button
      onClick={handleCopy}
      title="Copy chart data as TSV"
      className="inline-flex items-center justify-center w-6 h-6 rounded hover:bg-gray-200 transition-colors text-gray-400 hover:text-gray-600"
    >
      {copied ? (
        <Check className="w-3.5 h-3.5 text-green-500" />
      ) : (
        <Copy className="w-3.5 h-3.5" />
      )}
    </button>
  );
}
