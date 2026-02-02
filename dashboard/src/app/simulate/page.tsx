'use client';

import { useState, useEffect, useCallback } from 'react';
import Link from 'next/link';
import {
  runEconSimulation,
  checkEconSimHealth,
  EconSimResult,
  EconSimConfig,
} from '@/lib/econsim-api';
import {
  UnemploymentChart,
  GDPChart,
  WageChart,
  PriceChart,
  InflationChart,
  InventoryChart,
  CreditChart,
  ProfitMarginChart,
  ProductivityChart,
  CapacityUtilChart,
  InventoryMonthsChart,
  MarkupChart,
  WealthChart,
  GovernmentChart,
  ConsumptionRateChart,
} from '@/components/EconSimCharts';

// Additional charts for expanded metrics
import {
  DebtGDPChart,
  FirmBirthDeathChart,
  GiniWealthChart,
  RealWageChart,
  HousingChart,
} from '@/components/ExpandedCharts';

export default function SimulatorPage() {
  const [serverConnected, setServerConnected] = useState(false);
  const [isLoading, setIsLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [result, setResult] = useState<EconSimResult | null>(null);

  // Form state
  const [households, setHouseholds] = useState(1000);
  const [firms, setFirms] = useState(100);
  const [years, setYears] = useState(10);
  const [seed, setSeed] = useState<string>('');

  // Chart visibility toggles
  const [showAdvanced, setShowAdvanced] = useState(false);

  // Check server health
  useEffect(() => {
    const checkServer = async () => {
      const connected = await checkEconSimHealth();
      setServerConnected(connected);
    };
    checkServer();
    const interval = setInterval(checkServer, 5000);
    return () => clearInterval(interval);
  }, []);

  const handleRun = useCallback(async () => {
    setIsLoading(true);
    setError(null);
    try {
      const config: Partial<EconSimConfig> = {
        n_households: households,
        n_firms: firms,
        periods: years * 12,
        seed: seed ? parseInt(seed, 10) : undefined,
      };
      const res = await runEconSimulation(config);
      setResult(res);
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Simulation failed');
    } finally {
      setIsLoading(false);
    }
  }, [households, firms, years, seed]);

  return (
    <div className="min-h-screen bg-slate-100">
      {/* Header */}
      <div className="bg-gradient-to-r from-blue-700 to-indigo-800 text-white">
        <div className="max-w-7xl mx-auto px-4 py-8 sm:px-6 lg:px-8">
          <div className="flex flex-wrap items-center justify-between gap-4">
            <div>
              <h1 className="text-3xl font-bold">Economic Simulator</h1>
              <p className="text-blue-200 mt-1">
                Agent-based circular flow model with {households.toLocaleString()} households and {firms} firms
              </p>
            </div>
            <Link 
              href="/explained" 
              className="bg-white/20 hover:bg-white/30 px-4 py-2 rounded-lg transition text-sm"
            >
              📖 How does this work?
            </Link>
          </div>
        </div>
      </div>

      <div className="max-w-7xl mx-auto px-4 py-6 sm:px-6 lg:px-8">
        {/* Error display */}
        {error && (
          <div className="mb-4 p-4 bg-red-100 border border-red-400 text-red-700 rounded-lg">
            <strong>Error:</strong> {error}
          </div>
        )}

        {/* Server status */}
        {!serverConnected && (
          <div className="mb-4 p-4 bg-amber-50 border border-amber-200 text-amber-800 rounded-lg">
            <p className="font-medium">⚠️ Simulation server not connected</p>
            <p className="text-sm mt-1">
              The Julia backend server is required. Start it with:{' '}
              <code className="bg-amber-200 px-1 rounded text-xs">
                julia --project=. src/econsim_server.jl
              </code>
            </p>
          </div>
        )}

        <div className="grid grid-cols-1 lg:grid-cols-4 gap-6">
          {/* Controls Sidebar */}
          <div className="lg:col-span-1 space-y-4">
            {/* Configuration Panel */}
            <div className="bg-white rounded-lg shadow-lg p-4">
              <h3 className="text-lg font-semibold mb-4 flex items-center gap-2">
                <span>⚙️</span> Configuration
              </h3>
              
              <div className="space-y-4">
                <div>
                  <label className="block text-sm font-medium text-slate-700 mb-1">
                    Households
                  </label>
                  <input
                    type="number"
                    value={households}
                    onChange={(e) => setHouseholds(parseInt(e.target.value) || 100)}
                    min={100}
                    max={10000}
                    step={100}
                    className="w-full px-3 py-2 border rounded-md focus:ring-blue-500 focus:border-blue-500"
                  />
                  <p className="text-xs text-slate-500 mt-1">Worker/consumer agents</p>
                </div>

                <div>
                  <label className="block text-sm font-medium text-slate-700 mb-1">
                    Firms
                  </label>
                  <input
                    type="number"
                    value={firms}
                    onChange={(e) => setFirms(parseInt(e.target.value) || 10)}
                    min={10}
                    max={1000}
                    step={10}
                    className="w-full px-3 py-2 border rounded-md focus:ring-blue-500 focus:border-blue-500"
                  />
                  <p className="text-xs text-slate-500 mt-1">Producer agents</p>
                </div>

                <div>
                  <label className="block text-sm font-medium text-slate-700 mb-1">
                    Duration (years)
                  </label>
                  <input
                    type="number"
                    value={years}
                    onChange={(e) => setYears(parseInt(e.target.value) || 1)}
                    min={1}
                    max={100}
                    className="w-full px-3 py-2 border rounded-md focus:ring-blue-500 focus:border-blue-500"
                  />
                  <p className="text-xs text-slate-500 mt-1">= {years * 12} monthly steps</p>
                </div>

                <div>
                  <label className="block text-sm font-medium text-slate-700 mb-1">
                    Random Seed
                  </label>
                  <input
                    type="text"
                    value={seed}
                    onChange={(e) => setSeed(e.target.value)}
                    placeholder="Leave empty for random"
                    className="w-full px-3 py-2 border rounded-md focus:ring-blue-500 focus:border-blue-500"
                  />
                  <p className="text-xs text-slate-500 mt-1">For reproducible runs</p>
                </div>

                <button
                  onClick={handleRun}
                  disabled={isLoading || !serverConnected}
                  className="w-full bg-blue-600 hover:bg-blue-700 disabled:bg-slate-400 text-white font-semibold py-3 px-4 rounded-lg transition flex items-center justify-center gap-2"
                >
                  {isLoading ? (
                    <>
                      <div className="animate-spin rounded-full h-5 w-5 border-b-2 border-white" />
                      Simulating...
                    </>
                  ) : (
                    <>🚀 Run Simulation</>
                  )}
                </button>
              </div>
            </div>

            {/* Summary Panel */}
            {result && (
              <div className="bg-white rounded-lg shadow-lg p-4">
                <h4 className="text-sm font-semibold text-slate-500 mb-3">📊 Results Summary</h4>
                <div className="space-y-2">
                  <SummaryItem 
                    label="Final Unemployment" 
                    value={`${(result.final.unemployment_rate * 100).toFixed(1)}%`}
                    color={result.final.unemployment_rate > 0.3 ? 'red' : result.final.unemployment_rate > 0.1 ? 'yellow' : 'green'}
                  />
                  <SummaryItem 
                    label="Avg Unemployment" 
                    value={`${(result.summary.avg_unemployment * 100).toFixed(1)}%`}
                  />
                  <SummaryItem 
                    label="GDP Growth" 
                    value={`${(result.summary.gdp_growth * 100).toFixed(1)}%`}
                    color={result.summary.gdp_growth > 0 ? 'green' : 'red'}
                  />
                  <SummaryItem 
                    label="Avg Inflation" 
                    value={`${(result.summary.avg_inflation * 100).toFixed(2)}%/mo`}
                  />
                  <SummaryItem 
                    label="Max Unemployment" 
                    value={`${(result.summary.max_unemployment * 100).toFixed(1)}%`}
                    color={result.summary.max_unemployment > 0.5 ? 'red' : 'yellow'}
                  />
                </div>
              </div>
            )}

            {/* Chart Toggle */}
            <div className="bg-white rounded-lg shadow-lg p-4">
              <label className="flex items-center gap-2 cursor-pointer">
                <input
                  type="checkbox"
                  checked={showAdvanced}
                  onChange={(e) => setShowAdvanced(e.target.checked)}
                  className="rounded border-slate-300 text-blue-600 focus:ring-blue-500"
                />
                <span className="text-sm font-medium text-slate-700">Show Advanced Charts</span>
              </label>
              <p className="text-xs text-slate-500 mt-1">Additional economic indicators</p>
            </div>

            {/* Key Insight */}
            <div className="bg-amber-50 border border-amber-200 rounded-lg p-4">
              <h4 className="font-semibold text-amber-800 mb-2">💡 Key Insight</h4>
              <p className="text-sm text-amber-700">
                Without government intervention, the economy naturally settles 
                into high unemployment. This demonstrates why fiscal policy and 
                automatic stabilizers are essential.
              </p>
              <Link href="/explained" className="text-amber-800 text-sm font-medium mt-2 inline-block hover:underline">
                Learn more →
              </Link>
            </div>
          </div>

          {/* Results Area */}
          <div className="lg:col-span-3">
            {isLoading && (
              <div className="flex items-center justify-center h-96 bg-white rounded-lg shadow-lg">
                <div className="text-center">
                  <div className="animate-spin rounded-full h-16 w-16 border-b-4 border-blue-600 mx-auto mb-4" />
                  <p className="text-slate-600 text-lg">Running simulation...</p>
                  <p className="text-sm text-slate-400">Simulating {years} years ({years * 12} steps)</p>
                </div>
              </div>
            )}

            {!isLoading && !result && (
              <div className="flex items-center justify-center h-96 bg-white rounded-lg shadow-lg">
                <div className="text-center text-slate-500">
                  <p className="text-6xl mb-4">📊</p>
                  <p className="text-xl font-medium">No results yet</p>
                  <p className="text-sm mt-2">Configure parameters and run a simulation</p>
                </div>
              </div>
            )}

            {!isLoading && result && (
              <div className="space-y-6">
                {/* Summary Cards */}
                <div className="grid grid-cols-2 md:grid-cols-4 gap-4">
                  <MetricCard
                    label="Final Unemployment"
                    value={`${(result.final.unemployment_rate * 100).toFixed(1)}%`}
                    icon="👥"
                    color={result.final.unemployment_rate > 0.3 ? 'red' : result.final.unemployment_rate > 0.1 ? 'yellow' : 'green'}
                  />
                  <MetricCard
                    label="Final GDP"
                    value={`${(result.history[result.history.length - 1].gdp / 1000).toFixed(1)}k`}
                    icon="📈"
                    color="blue"
                  />
                  <MetricCard
                    label="Employed"
                    value={result.final.n_employed.toString()}
                    icon="💼"
                    color="green"
                  />
                  <MetricCard
                    label="Avg Wage"
                    value={`$${result.final.avg_wage.toFixed(2)}`}
                    icon="💰"
                    color="blue"
                  />
                </div>

                {/* Core Charts */}
                <div className="bg-white rounded-lg shadow-lg p-4">
                  <h3 className="text-lg font-semibold mb-4">📉 Core Economic Indicators</h3>
                  <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
                    <UnemploymentChart data={result.history} />
                    <GDPChart data={result.history} />
                    <WageChart data={result.history} />
                    <InflationChart data={result.history} />
                  </div>
                </div>

                {/* Production & Firms */}
                <div className="bg-white rounded-lg shadow-lg p-4">
                  <h3 className="text-lg font-semibold mb-4">🏭 Production & Firms</h3>
                  <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
                    <ProductivityChart data={result.history} />
                    <CapacityUtilChart data={result.history} />
                    <InventoryMonthsChart data={result.history} />
                    <MarkupChart data={result.history} />
                  </div>
                </div>

                {/* Financial System */}
                <div className="bg-white rounded-lg shadow-lg p-4">
                  <h3 className="text-lg font-semibold mb-4">💰 Financial System</h3>
                  <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
                    <CreditChart data={result.history} />
                    <WealthChart data={result.history} />
                    <ProfitMarginChart data={result.history} />
                    <GovernmentChart data={result.history} />
                  </div>
                </div>

                {/* Advanced Charts */}
                {showAdvanced && (
                  <div className="bg-white rounded-lg shadow-lg p-4">
                    <h3 className="text-lg font-semibold mb-4">📊 Advanced Metrics</h3>
                    <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
                      <PriceChart data={result.history} />
                      <InventoryChart data={result.history} />
                      <ConsumptionRateChart data={result.history} />
                      <DebtGDPChart data={result.history} />
                    </div>
                  </div>
                )}
              </div>
            )}
          </div>
        </div>
      </div>
    </div>
  );
}

function SummaryItem({ label, value, color }: { label: string; value: string; color?: 'red' | 'green' | 'yellow' }) {
  const colorClass = 
    color === 'red' ? 'text-red-600' : 
    color === 'green' ? 'text-green-600' : 
    color === 'yellow' ? 'text-yellow-600' :
    'text-slate-900';
  return (
    <div className="flex justify-between">
      <span className="text-sm text-slate-600">{label}</span>
      <span className={`font-semibold ${colorClass}`}>{value}</span>
    </div>
  );
}

function MetricCard({ label, value, icon, color }: { label: string; value: string; icon: string; color: string }) {
  const colorMap: Record<string, string> = {
    red: 'border-l-red-500 bg-red-50',
    green: 'border-l-green-500 bg-green-50',
    blue: 'border-l-blue-500 bg-blue-50',
    yellow: 'border-l-yellow-500 bg-yellow-50',
  };
  
  return (
    <div className={`rounded-lg shadow p-4 border-l-4 ${colorMap[color] || 'border-l-slate-500'}`}>
      <div className="flex items-center gap-2">
        <span className="text-2xl">{icon}</span>
        <div>
          <p className="text-xs text-slate-500">{label}</p>
          <p className="text-xl font-bold">{value}</p>
        </div>
      </div>
    </div>
  );
}
