'use client';

import { useState, useCallback } from 'react';
import { Copy, Check } from 'lucide-react';

interface CopyChartDataProps {
  data: Record<string, unknown>[];
  columns?: string[];
  title?: string;
  subtitle?: string;
}

function formatValue(value: unknown): string {
  if (value === null || value === undefined) return '';
  if (typeof value === 'number') {
    if (Number.isInteger(value)) return value.toString();
    const abs = Math.abs(value);
    if (abs >= 1000) return value.toFixed(1);
    if (abs >= 1) return value.toFixed(2);
    if (abs >= 0.01) return value.toFixed(3);
    return value.toFixed(4);
  }
  return String(value);
}

function humanLabel(key: string): string {
  const map: Record<string, string> = {
    year: 'Year',
    unemployment_pct: 'Unemployment %',
    gdp_k: 'GDP (thousands)',
    avg_wage: 'Avg Wage',
    avg_price: 'Avg Price',
    inflation_pct: 'Inflation %',
    total_inventory: 'Total Inventory',
    monthly_pct: 'Monthly Inflation %',
    annual_inflation: 'Annual Inflation %',
    real_wealth_k: 'Real Wealth (k)',
    nominal_wealth_k: 'Nominal Wealth (k)',
    firm_cash_k: 'Firm Cash (k)',
    loans_k: 'Loans (k)',
    bad_debt_k: 'Bad Debt (k)',
    loans_gdp: 'Loans/GDP %',
    spending_gdp: 'Spending/GDP %',
    revenue_gdp: 'Revenue/GDP %',
    deficit_gdp: 'Deficit/GDP %',
    months: 'Months of Inventory',
    markup_pct: 'Markup %',
    margin_pct: 'Profit Margin %',
    price_wage: 'Price/Wage Ratio',
    active_firms: 'Active Firms',
    firm_births: 'Firm Births',
    firm_deaths: 'Firm Deaths',
    employed: 'Employed',
    unemployed: 'Unemployed',
    capacity_utilization: 'Capacity Utilization %',
    credit_growth: 'Credit Growth %',
  };
  return map[key] || key.replace(/_/g, ' ').replace(/\b\w/g, c => c.toUpperCase());
}

export function CopyChartData({ data, columns, title, subtitle }: CopyChartDataProps) {
  const [copied, setCopied] = useState(false);

  const handleCopy = useCallback(async () => {
    if (!data || data.length === 0) return;

    const keys = columns ?? Object.keys(data[0]).filter(
      (k) => typeof data[0][k] !== 'object' || data[0][k] === null
    );

    const lines: string[] = [];

    // Header section with chart context
    if (title) {
      lines.push(`# ${title}`);
    }
    if (subtitle) {
      lines.push(`# ${subtitle}`);
    }
    if (title || subtitle) {
      lines.push('#');
    }

    // Column headers with human-readable labels
    lines.push(keys.map(humanLabel).join('\t'));

    // Data rows
    for (const row of data) {
      lines.push(keys.map((k) => formatValue(row[k])).join('\t'));
    }

    const output = lines.join('\n');

    try {
      await navigator.clipboard.writeText(output);
      setCopied(true);
      setTimeout(() => setCopied(false), 1500);
    } catch {
      const textarea = document.createElement('textarea');
      textarea.value = output;
      textarea.style.position = 'fixed';
      textarea.style.opacity = '0';
      document.body.appendChild(textarea);
      textarea.select();
      document.execCommand('copy');
      document.body.removeChild(textarea);
      setCopied(true);
      setTimeout(() => setCopied(false), 1500);
    }
  }, [data, columns, title, subtitle]);

  return (
    <button
      onClick={handleCopy}
      title="Copy chart data"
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
