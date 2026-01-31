'use client';

import { useState, useEffect, useCallback } from 'react';
import {
  runSimulation,
  runBatch,
  checkHealth,
  SimulationResult,
  BatchResult,
} from '@/lib/api';
import { SimulationControls } from '@/components/SimulationControls';
import {
  UnemploymentChart,
  GDPChart,
  GDPGrowthChart,
  DebtChart,
  FirmCountChart,
  ProductivityChart,
  ProductivityGrowthChart,
  FirmDynamicsChart,
  AIAdoptionChart,
  AIFirmsSplitChart,
  AIEmploymentChart,
  AIProductivityGapChart,
} from '@/components/TimeSeriesChart';
import { PolicyPanel } from '@/components/PolicyPanel';
import { BatchSummary } from '@/components/BatchSummary';

type ViewMode = 'single' | 'batch';

export default function Dashboard() {
  const [serverConnected, setServerConnected] = useState(false);
  const [isLoading, setIsLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const [viewMode, setViewMode] = useState<ViewMode>('single');
  const [singleResult, setSingleResult] = useState<SimulationResult | null>(null);
  const [batchResult, setBatchResult] = useState<BatchResult | null>(null);

  // Check server health on mount
  useEffect(() => {
    const checkServer = async () => {
      const connected = await checkHealth();
      setServerConnected(connected);
    };

    checkServer();
    const interval = setInterval(checkServer, 5000);
    return () => clearInterval(interval);
  }, []);

  const handleSingleRun = useCallback(
    async (config: Parameters<typeof runSimulation>[0]) => {
      setIsLoading(true);
      setError(null);
      try {
        const result = await runSimulation(config);
        setSingleResult(result);
        setViewMode('single');
      } catch (e) {
        setError(e instanceof Error ? e.message : 'Simulation failed');
      } finally {
        setIsLoading(false);
      }
    },
    []
  );

  const handleBatchRun = useCallback(
    async (config: Parameters<typeof runBatch>[0]) => {
      setIsLoading(true);
      setError(null);
      try {
        const result = await runBatch(config);
        setBatchResult(result);
        setViewMode('batch');
      } catch (e) {
        setError(e instanceof Error ? e.message : 'Batch simulation failed');
      } finally {
        setIsLoading(false);
      }
    },
    []
  );

  return (
    <div className="min-h-screen bg-gray-100">
      {/* Header */}
      <header className="bg-white shadow">
        <div className="max-w-7xl mx-auto px-4 py-4 sm:px-6 lg:px-8">
          <h1 className="text-2xl font-bold text-gray-900">
            BeforeIT Economic Simulation Dashboard
          </h1>
          <p className="text-sm text-gray-500">
            Agent-based macroeconomic simulation with creative destruction & productivity dynamics
          </p>
        </div>
      </header>

      <main className="max-w-7xl mx-auto px-4 py-6 sm:px-6 lg:px-8">
        {/* Error display */}
        {error && (
          <div className="mb-4 p-4 bg-red-100 border border-red-400 text-red-700 rounded">
            {error}
          </div>
        )}

        {/* Server not connected message */}
        {!serverConnected && (
          <div className="mb-4 p-4 bg-yellow-100 border border-yellow-400 text-yellow-800 rounded">
            <p className="font-medium">Julia server not connected</p>
            <p className="text-sm mt-1">
              Start the server with:{' '}
              <code className="bg-yellow-200 px-1 rounded">
                cd ~/repos/exzackley/beforeit-sim && julia --project=. src/server.jl
              </code>
            </p>
          </div>
        )}

        <div className="grid grid-cols-1 lg:grid-cols-4 gap-6">
          {/* Controls sidebar */}
          <div className="lg:col-span-1">
            <SimulationControls
              onRun={handleSingleRun}
              onBatch={handleBatchRun}
              isLoading={isLoading}
              serverConnected={serverConnected}
            />

            {/* View mode toggle when we have results */}
            {(singleResult || batchResult) && (
              <div className="mt-4 bg-white rounded-lg shadow p-4">
                <h4 className="text-sm font-medium mb-2">View Results</h4>
                <div className="flex gap-2">
                  <button
                    onClick={() => setViewMode('single')}
                    disabled={!singleResult}
                    className={`flex-1 py-2 px-3 rounded text-sm ${
                      viewMode === 'single'
                        ? 'bg-blue-600 text-white'
                        : 'bg-gray-200 text-gray-700'
                    } disabled:opacity-50`}
                  >
                    Single Run
                  </button>
                  <button
                    onClick={() => setViewMode('batch')}
                    disabled={!batchResult}
                    className={`flex-1 py-2 px-3 rounded text-sm ${
                      viewMode === 'batch'
                        ? 'bg-purple-600 text-white'
                        : 'bg-gray-200 text-gray-700'
                    } disabled:opacity-50`}
                  >
                    Batch ({batchResult?.config.runs || 0})
                  </button>
                </div>
              </div>
            )}
          </div>

          {/* Results area */}
          <div className="lg:col-span-3">
            {isLoading && (
              <div className="flex items-center justify-center h-64 bg-white rounded-lg shadow">
                <div className="text-center">
                  <div className="animate-spin rounded-full h-12 w-12 border-b-2 border-blue-600 mx-auto mb-4" />
                  <p className="text-gray-500">Running simulation...</p>
                </div>
              </div>
            )}

            {!isLoading && !singleResult && !batchResult && (
              <div className="flex items-center justify-center h-64 bg-white rounded-lg shadow">
                <div className="text-center text-gray-500">
                  <p className="text-lg">No results yet</p>
                  <p className="text-sm mt-2">
                    Configure and run a simulation to see charts
                  </p>
                </div>
              </div>
            )}

            {!isLoading && viewMode === 'single' && singleResult && (
              <SingleRunView result={singleResult} />
            )}

            {!isLoading && viewMode === 'batch' && batchResult && (
              <BatchSummary result={batchResult} />
            )}
          </div>
        </div>
      </main>
    </div>
  );
}

function SingleRunView({ result }: { result: SimulationResult }) {
  const { history, interventions, final, config } = result;

  // Check what features are enabled
  const hasCreativeDestruction = history.some(
    (h) => h.active_firms !== undefined || h.total_exits !== undefined
  );
  const hasProductivity = history.some((h) => h.avg_productivity !== undefined);
  const hasAI = history.some((h) => h.ai_adoption_pct !== undefined);

  return (
    <div className="space-y-6">
      {/* Summary cards */}
      <div className="grid grid-cols-2 md:grid-cols-4 gap-4">
        <SummaryCard
          label="Final Unemployment"
          value={`${(final.unemployment_rate * 100).toFixed(1)}%`}
          status={
            final.unemployment_rate > 0.10
              ? 'bad'
              : final.unemployment_rate < 0.06
              ? 'good'
              : 'neutral'
          }
        />
        <SummaryCard
          label="Final GDP"
          value={`${(final.gdp / 1000000).toFixed(2)}M`}
        />
        <SummaryCard
          label="Simulation"
          value={`${((config.periods || 100) / 4).toFixed(0)} years`}
        />
        <SummaryCard
          label="Interventions"
          value={interventions.length.toString()}
          status={config.use_policy ? undefined : 'neutral'}
        />
      </div>

      {/* Creative destruction summary cards */}
      {hasCreativeDestruction && (
        <div className="grid grid-cols-2 md:grid-cols-4 gap-4">
          <SummaryCard
            label="Active Firms"
            value={(final.active_firms ?? final.num_firms).toString()}
            status={
              (final.active_firms ?? final.num_firms) < 50 ? 'bad' : 'good'
            }
          />
          <SummaryCard
            label="Firm Exits"
            value={(final.total_exits ?? 0).toString()}
            status="neutral"
          />
          <SummaryCard
            label="Firm Entries"
            value={(final.total_entries ?? 0).toString()}
            status="neutral"
          />
          <SummaryCard
            label="Net Firms"
            value={`${((final.total_entries ?? 0) - (final.total_exits ?? 0) >= 0 ? '+' : '')}${(final.total_entries ?? 0) - (final.total_exits ?? 0)}`}
            status={
              (final.total_entries ?? 0) - (final.total_exits ?? 0) >= 0
                ? 'good'
                : 'bad'
            }
          />
        </div>
      )}

      {/* AI Revolution summary cards */}
      {hasAI && (
        <div className="grid grid-cols-2 md:grid-cols-4 gap-4">
          <SummaryCard
            label="🤖 AI Adoption"
            value={`${(final.ai_adoption_pct ?? 0).toFixed(1)}%`}
            status={(final.ai_adoption_pct ?? 0) > 50 ? 'good' : 'neutral'}
          />
          <SummaryCard
            label="AI Firms"
            value={(final.ai_firms_count ?? 0).toString()}
            status="neutral"
          />
          <SummaryCard
            label="AI Workers Displaced"
            value={(final.ai_workers_displaced ?? 0).toString()}
            status={(final.ai_workers_displaced ?? 0) > 1000 ? 'bad' : 'neutral'}
          />
          <SummaryCard
            label="AI Productivity Gap"
            value={`${(final.ai_productivity_gap ?? 1).toFixed(1)}x`}
            status={(final.ai_productivity_gap ?? 1) > 2 ? 'good' : 'neutral'}
          />
        </div>
      )}

      {/* Productivity summary cards */}
      {hasProductivity && (
        <div className="grid grid-cols-2 md:grid-cols-4 gap-4">
          <SummaryCard
            label="Productivity Growth"
            value={`${(final.productivity_growth_pct ?? 0).toFixed(1)}%`}
            status={(final.productivity_growth_pct ?? 0) > 0 ? 'good' : 'bad'}
          />
          <SummaryCard
            label="Avg Productivity"
            value={(final.avg_productivity ?? 0).toFixed(4)}
            status="neutral"
          />
          <SummaryCard
            label="Productivity Shocks"
            value={(final.total_shocks ?? 0).toString()}
            status="neutral"
          />
          <SummaryCard
            label="Dispersion (CV)"
            value={(final.productivity_dispersion ?? 0).toFixed(3)}
            status="neutral"
          />
        </div>
      )}

      {/* Core economic charts */}
      <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
        <UnemploymentChart data={history} interventions={interventions} />
        <GDPChart data={history} interventions={interventions} />
        <GDPGrowthChart data={history} interventions={interventions} />
        <DebtChart data={history} interventions={interventions} />
      </div>

      {/* AI Revolution charts */}
      {hasAI && (
        <>
          <h3 className="text-lg font-semibold text-red-800 mt-8 mb-4">
            🤖 AI Revolution
          </h3>
          <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
            <AIAdoptionChart data={history} interventions={interventions} />
            <AIFirmsSplitChart data={history} interventions={interventions} />
            <AIEmploymentChart data={history} interventions={interventions} />
            <AIProductivityGapChart data={history} interventions={interventions} />
          </div>
        </>
      )}

      {/* Creative destruction charts */}
      {hasCreativeDestruction && (
        <>
          <h3 className="text-lg font-semibold text-gray-800 mt-8 mb-4">
            🏭 Creative Destruction
          </h3>
          <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
            <FirmCountChart data={history} interventions={interventions} />
            <FirmDynamicsChart data={history} interventions={interventions} />
          </div>
        </>
      )}

      {/* Productivity charts */}
      {hasProductivity && (
        <>
          <h3 className="text-lg font-semibold text-gray-800 mt-8 mb-4">
            📈 Productivity Dynamics
          </h3>
          <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
            <ProductivityChart data={history} interventions={interventions} />
            <ProductivityGrowthChart data={history} interventions={interventions} />
          </div>
        </>
      )}

      {/* Policy panel */}
      <PolicyPanel data={history} interventions={interventions} />
    </div>
  );
}

function SummaryCard({
  label,
  value,
  status,
}: {
  label: string;
  value: string;
  status?: 'good' | 'bad' | 'neutral';
}) {
  const statusColors = {
    good: 'border-l-green-500',
    bad: 'border-l-red-500',
    neutral: 'border-l-gray-300',
  };

  return (
    <div
      className={`bg-white rounded-lg shadow p-4 border-l-4 ${
        status ? statusColors[status] : 'border-l-blue-500'
      }`}
    >
      <p className="text-sm text-gray-500">{label}</p>
      <p className="text-2xl font-bold">{value}</p>
    </div>
  );
}
