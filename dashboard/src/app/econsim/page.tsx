'use client';

import { useState, useEffect, useCallback } from 'react';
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

export default function EconSimDashboard() {
  const [serverConnected, setServerConnected] = useState(false);
  const [isLoading, setIsLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [result, setResult] = useState<EconSimResult | null>(null);
  const [showModel, setShowModel] = useState(false);

  // Form state
  const [households, setHouseholds] = useState(1000);
  const [firms, setFirms] = useState(100);
  const [years, setYears] = useState(10);
  const [seed, setSeed] = useState<string>('');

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
        periods: years * 12, // Convert years to months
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
    <div className="min-h-screen bg-gray-100">
      {/* Header */}
      <header className="bg-gradient-to-r from-blue-700 to-indigo-800 text-white shadow-lg">
        <div className="max-w-7xl mx-auto px-4 py-6 sm:px-6 lg:px-8">
          <div className="flex justify-between items-center">
            <div>
              <h1 className="text-3xl font-bold">EconSim Dashboard</h1>
              <p className="text-blue-200 mt-1">
                Circular Flow Economic Simulator — Phase 1: No Government Intervention
              </p>
            </div>
            <button
              onClick={() => setShowModel(!showModel)}
              className="bg-white/20 hover:bg-white/30 px-4 py-2 rounded-lg transition"
            >
              {showModel ? '📊 View Dashboard' : '📖 About the Model'}
            </button>
          </div>
        </div>
      </header>

      <main className="max-w-7xl mx-auto px-4 py-6 sm:px-6 lg:px-8">
        {/* Error display */}
        {error && (
          <div className="mb-4 p-4 bg-red-100 border border-red-400 text-red-700 rounded">
            {error}
          </div>
        )}

        {/* Server status */}
        {!serverConnected && (
          <div className="mb-4 p-4 bg-yellow-100 border border-yellow-400 text-yellow-800 rounded">
            <p className="font-medium">⚠️ EconSim API server not connected</p>
            <p className="text-sm mt-1">
              Start the server with:{' '}
              <code className="bg-yellow-200 px-1 rounded">
                cd ~/repos/beforeit-sim && julia --project=. src/econsim_server.jl
              </code>
            </p>
          </div>
        )}

        {/* Model Explanation Panel */}
        {showModel && <ModelExplanation />}

        {/* Dashboard */}
        {!showModel && (
          <div className="grid grid-cols-1 lg:grid-cols-4 gap-6">
            {/* Controls Sidebar */}
            <div className="lg:col-span-1 space-y-4">
              <div className="bg-white rounded-lg shadow p-4">
                <h3 className="text-lg font-semibold mb-4">Simulation Controls</h3>
                
                <div className="space-y-4">
                  <div>
                    <label className="block text-sm font-medium text-gray-700 mb-1">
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
                    <p className="text-xs text-gray-500 mt-1">Workers in the economy</p>
                  </div>

                  <div>
                    <label className="block text-sm font-medium text-gray-700 mb-1">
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
                    <p className="text-xs text-gray-500 mt-1">Producers in the economy</p>
                  </div>

                  <div>
                    <label className="block text-sm font-medium text-gray-700 mb-1">
                      Years to Simulate
                    </label>
                    <input
                      type="number"
                      value={years}
                      onChange={(e) => setYears(parseInt(e.target.value) || 1)}
                      min={1}
                      max={100}
                      className="w-full px-3 py-2 border rounded-md focus:ring-blue-500 focus:border-blue-500"
                    />
                    <p className="text-xs text-gray-500 mt-1">Each year = 12 monthly steps</p>
                  </div>

                  <div>
                    <label className="block text-sm font-medium text-gray-700 mb-1">
                      Random Seed (optional)
                    </label>
                    <input
                      type="text"
                      value={seed}
                      onChange={(e) => setSeed(e.target.value)}
                      placeholder="Leave empty for random"
                      className="w-full px-3 py-2 border rounded-md focus:ring-blue-500 focus:border-blue-500"
                    />
                    <p className="text-xs text-gray-500 mt-1">For reproducible runs</p>
                  </div>

                  <button
                    onClick={handleRun}
                    disabled={isLoading || !serverConnected}
                    className="w-full bg-blue-600 hover:bg-blue-700 disabled:bg-gray-400 text-white font-semibold py-3 px-4 rounded-lg transition flex items-center justify-center gap-2"
                  >
                    {isLoading ? (
                      <>
                        <div className="animate-spin rounded-full h-5 w-5 border-b-2 border-white" />
                        Running...
                      </>
                    ) : (
                      <>🚀 Run Simulation</>
                    )}
                  </button>
                </div>
              </div>

              {/* Summary Cards */}
              {result && (
                <div className="bg-white rounded-lg shadow p-4">
                  <h4 className="text-sm font-semibold text-gray-500 mb-3">Summary</h4>
                  <div className="space-y-2">
                    <SummaryItem 
                      label="Final Unemployment" 
                      value={`${(result.final.unemployment_rate * 100).toFixed(1)}%`}
                      color={result.final.unemployment_rate > 0.5 ? 'red' : 'green'}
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
                      label="Steps Run" 
                      value={result.summary.n_steps.toString()}
                    />
                  </div>
                </div>
              )}

              {/* Key Insight */}
              <div className="bg-amber-50 border border-amber-200 rounded-lg p-4">
                <h4 className="font-semibold text-amber-800 mb-2">💡 Key Insight</h4>
                <p className="text-sm text-amber-700">
                  Without government intervention (Phase 1), the economy naturally settles 
                  into a <strong>~56% unemployment equilibrium</strong>. This demonstrates 
                  why fiscal policy matters!
                </p>
              </div>
            </div>

            {/* Results Area */}
            <div className="lg:col-span-3">
              {isLoading && (
                <div className="flex items-center justify-center h-64 bg-white rounded-lg shadow">
                  <div className="text-center">
                    <div className="animate-spin rounded-full h-12 w-12 border-b-2 border-blue-600 mx-auto mb-4" />
                    <p className="text-gray-500">Running simulation...</p>
                    <p className="text-sm text-gray-400">Simulating {years} years ({years * 12} months)</p>
                  </div>
                </div>
              )}

              {!isLoading && !result && (
                <div className="flex items-center justify-center h-64 bg-white rounded-lg shadow">
                  <div className="text-center text-gray-500">
                    <p className="text-6xl mb-4">📊</p>
                    <p className="text-lg">No results yet</p>
                    <p className="text-sm mt-2">Configure and run a simulation to see charts</p>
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

                  {/* Charts Grid */}
                  <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
                    <UnemploymentChart data={result.history} />
                    <GDPChart data={result.history} />
                    <WageChart data={result.history} />
                    <PriceChart data={result.history} />
                    <InflationChart data={result.history} />
                    <ProfitMarginChart data={result.history} />
                    <ProductivityChart data={result.history} />
                    <CapacityUtilChart data={result.history} />
                    <InventoryChart data={result.history} />
                    <InventoryMonthsChart data={result.history} />
                    <MarkupChart data={result.history} />
                    <CreditChart data={result.history} />
                    <WealthChart data={result.history} />
                    <GovernmentChart data={result.history} />
                    <ConsumptionRateChart data={result.history} />
                  </div>
                </div>
              )}
            </div>
          </div>
        )}
      </main>
    </div>
  );
}

function SummaryItem({ label, value, color }: { label: string; value: string; color?: 'red' | 'green' }) {
  const colorClass = color === 'red' ? 'text-red-600' : color === 'green' ? 'text-green-600' : 'text-gray-900';
  return (
    <div className="flex justify-between">
      <span className="text-sm text-gray-600">{label}</span>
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
    <div className={`rounded-lg shadow p-4 border-l-4 ${colorMap[color] || 'border-l-gray-500'}`}>
      <div className="flex items-center gap-2">
        <span className="text-2xl">{icon}</span>
        <div>
          <p className="text-xs text-gray-500">{label}</p>
          <p className="text-xl font-bold">{value}</p>
        </div>
      </div>
    </div>
  );
}

function ModelExplanation() {
  return (
    <div className="space-y-8">
      {/* Overview */}
      <div className="bg-white rounded-lg shadow-lg p-6">
        <h2 className="text-2xl font-bold text-gray-800 mb-4">🔄 The Circular Flow Model</h2>
        <p className="text-gray-600 mb-4">
          EconSim implements a <strong>circular flow economy</strong> where money flows between 
          households (workers/consumers) and firms (producers). This is the foundation of all 
          macroeconomic models.
        </p>
        
        {/* Diagram */}
        <div className="bg-gray-50 rounded-lg p-6 my-6">
          <pre className="text-center font-mono text-sm whitespace-pre overflow-x-auto">
{`
                    ┌─────────────┐
                    │   FIRMS     │
                    │ (Producers) │
                    └─────┬───────┘
                          │
         Wages ←──────────┼──────────→ Goods
         (Payment for     │             (Output)
          labor)          │
                          │
                    ┌─────┴───────┐
                    │ HOUSEHOLDS  │
                    │ (Workers/   │
                    │  Consumers) │
                    └─────────────┘
                          │
         Labor ←──────────┼──────────→ Spending
         (Work hours)     │             (Consumption)
                          │
                          ↓
              ═══════════════════════════
                    MARKET CLEARING
              ═══════════════════════════
`}
          </pre>
        </div>

        <div className="grid md:grid-cols-2 gap-6">
          <div className="bg-blue-50 rounded-lg p-4">
            <h3 className="font-semibold text-blue-800 mb-2">👥 Households</h3>
            <ul className="text-sm text-blue-700 space-y-1">
              <li>• Provide labor to firms</li>
              <li>• Receive wages when employed</li>
              <li>• Consume goods from firms</li>
              <li>• Have wealth (savings)</li>
              <li>• Different consumption preferences (MPC)</li>
            </ul>
          </div>
          <div className="bg-green-50 rounded-lg p-4">
            <h3 className="font-semibold text-green-800 mb-2">🏭 Firms</h3>
            <ul className="text-sm text-green-700 space-y-1">
              <li>• Hire workers based on expected demand</li>
              <li>• Produce goods (output = workers × productivity)</li>
              <li>• Set prices (cost + markup)</li>
              <li>• Hold inventory (buffer stock)</li>
              <li>• Borrow from bank when needed</li>
            </ul>
          </div>
        </div>
      </div>

      {/* The Unemployment Equilibrium */}
      <div className="bg-white rounded-lg shadow-lg p-6">
        <h2 className="text-2xl font-bold text-red-700 mb-4">📉 The ~56% Unemployment Problem</h2>
        <p className="text-gray-600 mb-4">
          In Phase 1 (no government), the economy naturally settles into a <strong>high unemployment 
          equilibrium</strong>. Here's why:
        </p>
        
        <div className="bg-red-50 rounded-lg p-4 mb-4">
          <h3 className="font-semibold text-red-800 mb-2">The Demand Spiral</h3>
          <ol className="text-sm text-red-700 space-y-2 list-decimal list-inside">
            <li>Firms observe weak demand → reduce production targets</li>
            <li>Lower production → fewer workers needed → layoffs</li>
            <li>Unemployed workers have no income → spend less</li>
            <li>Less spending → even weaker demand for firms</li>
            <li>Cycle continues until a new (bad) equilibrium is reached</li>
          </ol>
        </div>

        <p className="text-gray-600">
          This is why economies need <strong>automatic stabilizers</strong> and <strong>active 
          policy intervention</strong>. In Phase 1, we only have an unemployment fund that pays 
          40% of average wages — not enough to prevent the spiral.
        </p>
      </div>

      {/* What a Normal Economy Looks Like */}
      <div className="bg-white rounded-lg shadow-lg p-6">
        <h2 className="text-2xl font-bold text-green-700 mb-4">✅ What a Healthy Economy Looks Like</h2>
        <p className="text-gray-600 mb-4">
          In contrast to our simulation, a well-functioning economy with proper policy tools shows:
        </p>
        
        <div className="grid md:grid-cols-2 gap-4 mb-6">
          <div className="bg-green-50 rounded-lg p-4">
            <h3 className="font-semibold text-green-800 mb-2">📊 Healthy Metrics</h3>
            <ul className="text-sm text-green-700 space-y-2">
              <li><strong>Unemployment: 3-5%</strong> — Most people who want jobs can find them</li>
              <li><strong>Inflation: 2-3%/year</strong> — Stable, predictable price growth</li>
              <li><strong>GDP Growth: 2-3%/year</strong> — Steady expansion</li>
              <li><strong>Real Wage Growth: 1-2%/year</strong> — Living standards improve</li>
            </ul>
          </div>
          <div className="bg-blue-50 rounded-lg p-4">
            <h3 className="font-semibold text-blue-800 mb-2">🛠️ What Makes It Work</h3>
            <ul className="text-sm text-blue-700 space-y-2">
              <li><strong>Counter-cyclical fiscal policy</strong> — Government spends more in downturns</li>
              <li><strong>Unemployment insurance</strong> — Laid-off workers keep spending</li>
              <li><strong>Progressive taxation</strong> — Automatic stabilizers kick in</li>
              <li><strong>Central bank intervention</strong> — Interest rates adjust to conditions</li>
            </ul>
          </div>
        </div>

        <div className="bg-amber-50 border border-amber-200 rounded-lg p-4">
          <h3 className="font-semibold text-amber-800 mb-2">🎯 The Mission for America Connection</h3>
          <p className="text-sm text-amber-700">
            Our Phase 1 model intentionally lacks these stabilizers to show why they matter. 
            In Phase 3, we'll add government policy tools — including <strong>LLM-driven policy decisions</strong> — 
            to demonstrate how fiscal policy can achieve full employment. This is the foundation for 
            testing Mission for America policy proposals.
          </p>
        </div>
      </div>

      {/* Simulation Results Summary */}
      <div className="bg-white rounded-lg shadow-lg p-6">
        <h2 className="text-2xl font-bold text-gray-800 mb-4">📈 Our Simulation Results (100 Runs)</h2>
        <p className="text-gray-600 mb-4">
          We ran 100 independent 50-year simulations with default parameters:
        </p>
        
        <div className="grid grid-cols-2 md:grid-cols-4 gap-4 mb-4">
          <div className="bg-red-50 rounded-lg p-3 text-center">
            <p className="text-3xl font-bold text-red-600">56.3%</p>
            <p className="text-xs text-red-700">Mean Final Unemployment</p>
          </div>
          <div className="bg-red-50 rounded-lg p-3 text-center">
            <p className="text-3xl font-bold text-red-600">-45%</p>
            <p className="text-xs text-red-700">GDP Change</p>
          </div>
          <div className="bg-gray-50 rounded-lg p-3 text-center">
            <p className="text-3xl font-bold text-gray-600">±0.6%</p>
            <p className="text-xs text-gray-700">Unemployment Std Dev</p>
          </div>
          <div className="bg-gray-50 rounded-lg p-3 text-center">
            <p className="text-3xl font-bold text-gray-600">~10 yrs</p>
            <p className="text-xs text-gray-700">Time to Equilibrium</p>
          </div>
        </div>

        <p className="text-sm text-gray-500">
          The economy starts at 2% unemployment but stabilizes around 56% within 10 years. 
          This high unemployment is remarkably consistent across different random seeds and economy sizes.
        </p>
      </div>

      {/* Phase Roadmap */}
      <div className="bg-white rounded-lg shadow-lg p-6">
        <h2 className="text-2xl font-bold text-gray-800 mb-4">🗺️ Simulation Phases</h2>
        
        <div className="space-y-4">
          <PhaseCard 
            phase={1}
            title="Robust Foundation"
            status="complete"
            features={[
              'Inventory buffers (2-month target)',
              'Exponential moving average demand forecasting',
              'Simple central bank credit',
              'Explicit market clearing mechanism',
              'Wage dynamics (labor market tightness)',
              'Automatic stabilizer (unemployment fund)',
            ]}
          />
          
          <PhaseCard 
            phase={2}
            title="Banks as Firms"
            status="planned"
            features={[
              'Multiple competing banks',
              'Credit creation and destruction',
              'Interest rate dynamics',
              'Bank failures and bailouts',
            ]}
          />
          
          <PhaseCard 
            phase={3}
            title="Government + LLM Policy"
            status="planned"
            features={[
              'Tax system (income, corporate, consumption)',
              'Government spending and UBI',
              'LLM-controlled fiscal policy',
              'LLM-controlled monetary policy',
              'Policy experiments and A/B testing',
            ]}
          />
        </div>
      </div>

      {/* Technical Details */}
      <div className="bg-white rounded-lg shadow-lg p-6">
        <h2 className="text-2xl font-bold text-gray-800 mb-4">⚙️ Technical Details</h2>
        
        <div className="grid md:grid-cols-2 gap-6">
          <div>
            <h3 className="font-semibold mb-2">Key Mechanisms</h3>
            <ul className="text-sm text-gray-600 space-y-1">
              <li>• <strong>Market clearing:</strong> Price-weighted logit demand allocation</li>
              <li>• <strong>Rationing:</strong> When demand {`>`} supply, all buyers get less</li>
              <li>• <strong>Hiring:</strong> 6-month EMA of sales → target employees</li>
              <li>• <strong>Wages:</strong> Rise in tight labor markets, sticky downward</li>
              <li>• <strong>Credit:</strong> Firms borrow for wage shortfalls, 80% LTV</li>
            </ul>
          </div>
          <div>
            <h3 className="font-semibold mb-2">Time Step (1 Month)</h3>
            <ol className="text-sm text-gray-600 space-y-1 list-decimal list-inside">
              <li>Credit phase (loans & payments)</li>
              <li>Production (output → inventory)</li>
              <li>Wage dynamics (adjust offers)</li>
              <li>Labor market (hire/fire)</li>
              <li>Wage payment</li>
              <li>Consumption (desired spending)</li>
              <li>Market clearing</li>
              <li>Inventory management</li>
              <li>Profit calculation</li>
              <li>Stabilizer (unemployment fund)</li>
            </ol>
          </div>
        </div>
      </div>
    </div>
  );
}

function PhaseCard({ phase, title, status, features }: { phase: number; title: string; status: 'complete' | 'planned'; features: string[] }) {
  const isComplete = status === 'complete';
  
  return (
    <div className={`rounded-lg p-4 border-2 ${isComplete ? 'border-green-500 bg-green-50' : 'border-gray-300 bg-gray-50'}`}>
      <div className="flex items-center gap-3 mb-2">
        <span className={`text-2xl font-bold ${isComplete ? 'text-green-600' : 'text-gray-400'}`}>
          Phase {phase}
        </span>
        <span className={`px-2 py-0.5 rounded text-xs font-semibold ${isComplete ? 'bg-green-500 text-white' : 'bg-gray-300 text-gray-600'}`}>
          {status.toUpperCase()}
        </span>
        <span className="font-semibold text-gray-800">{title}</span>
      </div>
      <ul className="text-sm text-gray-600 grid grid-cols-2 gap-1">
        {features.map((f, i) => (
          <li key={i} className="flex items-center gap-1">
            <span className={isComplete ? 'text-green-500' : 'text-gray-400'}>
              {isComplete ? '✓' : '○'}
            </span>
            {f}
          </li>
        ))}
      </ul>
    </div>
  );
}
