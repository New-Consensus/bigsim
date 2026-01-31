'use client';

import { useState } from 'react';

interface SimulationConfig {
  periods: number;
  use_policy: boolean;
  check_every: number;
  // Creative destruction
  enable_firm_exit: boolean;
  bankruptcy_threshold: number;
  enable_firm_entry: boolean;
  entry_rate: number;
  // Productivity dynamics
  enable_productivity: boolean;
  productivity_growth: number;
  shock_probability: number;
  // AI Revolution
  enable_ai: boolean;
  ai_start_period: number;
  ai_adoption_rate: number;
  ai_productivity_boost: number;
  ai_labor_reduction: number;
}

interface SimulationControlsProps {
  onRun: (config: SimulationConfig) => void;
  onBatch: (config: SimulationConfig & { runs: number }) => void;
  isLoading: boolean;
  serverConnected: boolean;
}

export function SimulationControls({
  onRun,
  onBatch,
  isLoading,
  serverConnected,
}: SimulationControlsProps) {
  const [periods, setPeriods] = useState(200); // 50 years
  const [usePolicy, setUsePolicy] = useState(false);
  const [checkEvery, setCheckEvery] = useState(4);
  const [batchRuns, setBatchRuns] = useState(10);
  
  // Creative Destruction settings
  const [enableFirmExit, setEnableFirmExit] = useState(false);
  const [bankruptcyThreshold, setBankruptcyThreshold] = useState(4);
  const [enableFirmEntry, setEnableFirmEntry] = useState(false);
  const [entryRate, setEntryRate] = useState(0.02);
  
  // Productivity settings
  const [enableProductivity, setEnableProductivity] = useState(false);
  const [productivityGrowth, setProductivityGrowth] = useState(0.02);
  const [shockProbability, setShockProbability] = useState(0.02);
  
  // AI Revolution settings
  const [enableAI, setEnableAI] = useState(false);
  const [aiStartPeriod, setAiStartPeriod] = useState(40); // Year 10
  const [aiAdoptionRate, setAiAdoptionRate] = useState(0.05);
  const [aiProductivityBoost, setAiProductivityBoost] = useState(4.0);
  const [aiLaborReduction, setAiLaborReduction] = useState(0.75);

  const getConfig = (): SimulationConfig => ({
    periods,
    use_policy: usePolicy,
    check_every: checkEvery,
    enable_firm_exit: enableFirmExit,
    bankruptcy_threshold: bankruptcyThreshold,
    enable_firm_entry: enableFirmEntry,
    entry_rate: entryRate,
    enable_productivity: enableProductivity,
    productivity_growth: productivityGrowth,
    shock_probability: shockProbability,
    enable_ai: enableAI,
    ai_start_period: aiStartPeriod,
    ai_adoption_rate: aiAdoptionRate,
    ai_productivity_boost: aiProductivityBoost,
    ai_labor_reduction: aiLaborReduction,
  });

  // Presets for quick configuration
  const applyPreset = (preset: 'baseline' | 'creative_destruction' | 'full' | 'ai_revolution') => {
    if (preset === 'baseline') {
      setEnableFirmExit(false);
      setEnableFirmEntry(false);
      setEnableProductivity(false);
      setEnableAI(false);
    } else if (preset === 'creative_destruction') {
      setEnableFirmExit(true);
      setEnableFirmEntry(true);
      setEnableProductivity(false);
      setEnableAI(false);
    } else if (preset === 'full') {
      setEnableFirmExit(true);
      setEnableFirmEntry(true);
      setEnableProductivity(true);
      setEnableAI(false);
    } else if (preset === 'ai_revolution') {
      setEnableFirmExit(true);
      setEnableFirmEntry(true);
      setEnableProductivity(true);
      setEnableAI(true);
      setPeriods(100); // 25 years: 10 pre-AI, 5 ramp, 10 post
      setAiStartPeriod(40); // AI starts at year 10
    }
  };

  return (
    <div className="bg-white rounded-lg shadow p-4">
      <h3 className="text-lg font-semibold mb-4">Simulation Controls</h3>

      {/* Server status */}
      <div className="mb-4 flex items-center gap-2">
        <div
          className={`w-3 h-3 rounded-full ${
            serverConnected ? 'bg-green-500' : 'bg-red-500'
          }`}
        />
        <span className="text-sm text-gray-600">
          {serverConnected ? 'Server connected' : 'Server disconnected'}
        </span>
      </div>

      {/* Quick presets */}
      <div className="mb-4">
        <label className="block text-sm font-medium text-gray-700 mb-2">
          Quick Presets
        </label>
        <div className="flex gap-2 flex-wrap">
          <button
            onClick={() => applyPreset('baseline')}
            className="flex-1 text-xs py-1 px-2 bg-gray-200 hover:bg-gray-300 rounded"
          >
            Baseline
          </button>
          <button
            onClick={() => applyPreset('creative_destruction')}
            className="flex-1 text-xs py-1 px-2 bg-green-100 hover:bg-green-200 rounded"
          >
            +Firms
          </button>
          <button
            onClick={() => applyPreset('full')}
            className="flex-1 text-xs py-1 px-2 bg-purple-100 hover:bg-purple-200 rounded"
          >
            Full
          </button>
          <button
            onClick={() => applyPreset('ai_revolution')}
            className="flex-1 text-xs py-1 px-2 bg-red-100 hover:bg-red-200 rounded font-semibold"
          >
            🤖 AI
          </button>
        </div>
      </div>

      <div className="space-y-4">
        {/* Periods (years) */}
        <div>
          <label className="block text-sm font-medium text-gray-700 mb-1">
            Simulation Length: {(periods / 4).toFixed(0)} years ({periods} quarters)
          </label>
          <input
            type="range"
            min={20}
            max={400}
            step={4}
            value={periods}
            onChange={(e) => setPeriods(Number(e.target.value))}
            className="w-full"
          />
        </div>

        {/* Check frequency */}
        <div>
          <label className="block text-sm font-medium text-gray-700 mb-1">
            Check stability every {checkEvery} periods
          </label>
          <input
            type="range"
            min={1}
            max={12}
            step={1}
            value={checkEvery}
            onChange={(e) => setCheckEvery(Number(e.target.value))}
            className="w-full"
          />
        </div>

        {/* Policy toggle */}
        <div className="flex items-center gap-2">
          <input
            type="checkbox"
            id="usePolicy"
            checked={usePolicy}
            onChange={(e) => setUsePolicy(e.target.checked)}
            className="h-4 w-4 text-blue-600 rounded"
          />
          <label htmlFor="usePolicy" className="text-sm text-gray-700">
            Enable policy interventions
          </label>
        </div>

        <hr className="my-2" />

        {/* Creative Destruction Section */}
        <div className="bg-green-50 p-3 rounded-lg">
          <h4 className="text-sm font-semibold text-green-800 mb-2">
            🏭 Creative Destruction
          </h4>
          
          {/* Firm Exit */}
          <div className="flex items-center gap-2 mb-2">
            <input
              type="checkbox"
              id="enableFirmExit"
              checked={enableFirmExit}
              onChange={(e) => setEnableFirmExit(e.target.checked)}
              className="h-4 w-4 text-green-600 rounded"
            />
            <label htmlFor="enableFirmExit" className="text-sm text-gray-700">
              Firm exit (bankruptcy)
            </label>
          </div>
          
          {enableFirmExit && (
            <div className="ml-6 mb-2">
              <label className="block text-xs text-gray-600 mb-1">
                Bankruptcy threshold: {bankruptcyThreshold} quarters
              </label>
              <input
                type="range"
                min={1}
                max={8}
                step={1}
                value={bankruptcyThreshold}
                onChange={(e) => setBankruptcyThreshold(Number(e.target.value))}
                className="w-full h-2"
              />
            </div>
          )}
          
          {/* Firm Entry */}
          <div className="flex items-center gap-2 mb-2">
            <input
              type="checkbox"
              id="enableFirmEntry"
              checked={enableFirmEntry}
              onChange={(e) => setEnableFirmEntry(e.target.checked)}
              className="h-4 w-4 text-green-600 rounded"
            />
            <label htmlFor="enableFirmEntry" className="text-sm text-gray-700">
              Firm entry (new firms)
            </label>
          </div>
          
          {enableFirmEntry && (
            <div className="ml-6">
              <label className="block text-xs text-gray-600 mb-1">
                Entry rate: {(entryRate * 100).toFixed(1)}% per period
              </label>
              <input
                type="range"
                min={0.005}
                max={0.1}
                step={0.005}
                value={entryRate}
                onChange={(e) => setEntryRate(Number(e.target.value))}
                className="w-full h-2"
              />
            </div>
          )}
        </div>

        {/* Productivity Section */}
        <div className="bg-purple-50 p-3 rounded-lg">
          <h4 className="text-sm font-semibold text-purple-800 mb-2">
            📈 Productivity Dynamics
          </h4>
          
          <div className="flex items-center gap-2 mb-2">
            <input
              type="checkbox"
              id="enableProductivity"
              checked={enableProductivity}
              onChange={(e) => setEnableProductivity(e.target.checked)}
              className="h-4 w-4 text-purple-600 rounded"
            />
            <label htmlFor="enableProductivity" className="text-sm text-gray-700">
              Enable productivity growth
            </label>
          </div>
          
          {enableProductivity && (
            <>
              <div className="ml-6 mb-2">
                <label className="block text-xs text-gray-600 mb-1">
                  Annual growth rate: {(productivityGrowth * 100).toFixed(1)}%
                </label>
                <input
                  type="range"
                  min={0}
                  max={0.05}
                  step={0.005}
                  value={productivityGrowth}
                  onChange={(e) => setProductivityGrowth(Number(e.target.value))}
                  className="w-full h-2"
                />
              </div>
              <div className="ml-6">
                <label className="block text-xs text-gray-600 mb-1">
                  Shock probability: {(shockProbability * 100).toFixed(1)}% per firm
                </label>
                <input
                  type="range"
                  min={0}
                  max={0.1}
                  step={0.01}
                  value={shockProbability}
                  onChange={(e) => setShockProbability(Number(e.target.value))}
                  className="w-full h-2"
                />
              </div>
            </>
          )}
        </div>

        {/* AI Revolution Section */}
        <div className={`p-3 rounded-lg ${enableAI ? 'bg-red-100 border-2 border-red-300' : 'bg-red-50'}`}>
          <h4 className="text-sm font-semibold text-red-800 mb-2">
            🤖 AI Revolution {enableAI && '(ACTIVE)'}
          </h4>
          
          <div className="flex items-center gap-2 mb-2">
            <input
              type="checkbox"
              id="enableAI"
              checked={enableAI}
              onChange={(e) => setEnableAI(e.target.checked)}
              className="h-4 w-4 text-red-600 rounded"
            />
            <label htmlFor="enableAI" className="text-sm text-gray-700">
              Enable AI revolution
            </label>
          </div>
          
          {enableAI && (
            <>
              <div className="ml-6 mb-2">
                <label className="block text-xs text-gray-600 mb-1">
                  AI starts at year: {(aiStartPeriod / 4).toFixed(0)} (period {aiStartPeriod})
                </label>
                <input
                  type="range"
                  min={4}
                  max={Math.min(periods - 20, 200)}
                  step={4}
                  value={aiStartPeriod}
                  onChange={(e) => setAiStartPeriod(Number(e.target.value))}
                  className="w-full h-2"
                />
              </div>
              <div className="ml-6 mb-2">
                <label className="block text-xs text-gray-600 mb-1">
                  Adoption rate: {(aiAdoptionRate * 100).toFixed(0)}% of firms per quarter
                </label>
                <input
                  type="range"
                  min={0.01}
                  max={0.20}
                  step={0.01}
                  value={aiAdoptionRate}
                  onChange={(e) => setAiAdoptionRate(Number(e.target.value))}
                  className="w-full h-2"
                />
              </div>
              <div className="ml-6 mb-2">
                <label className="block text-xs text-gray-600 mb-1">
                  Productivity boost: {aiProductivityBoost.toFixed(1)}x
                </label>
                <input
                  type="range"
                  min={1.5}
                  max={10}
                  step={0.5}
                  value={aiProductivityBoost}
                  onChange={(e) => setAiProductivityBoost(Number(e.target.value))}
                  className="w-full h-2"
                />
              </div>
              <div className="ml-6">
                <label className="block text-xs text-gray-600 mb-1">
                  Labor reduction: {(aiLaborReduction * 100).toFixed(0)}% fewer workers
                </label>
                <input
                  type="range"
                  min={0.3}
                  max={0.95}
                  step={0.05}
                  value={aiLaborReduction}
                  onChange={(e) => setAiLaborReduction(Number(e.target.value))}
                  className="w-full h-2"
                />
              </div>
              <p className="text-xs text-red-600 mt-2 ml-6">
                ⚠️ AI firms need {((1 - aiLaborReduction) * 100).toFixed(0)}% of workers but produce {aiProductivityBoost}x output
              </p>
            </>
          )}
        </div>

        {/* Run single button */}
        <button
          onClick={() => onRun(getConfig())}
          disabled={isLoading || !serverConnected}
          className="w-full bg-blue-600 text-white py-2 px-4 rounded-lg hover:bg-blue-700 disabled:bg-gray-400 disabled:cursor-not-allowed transition-colors"
        >
          {isLoading ? 'Running...' : 'Run Single Simulation'}
        </button>

        <hr className="my-4" />

        {/* Batch controls */}
        <div>
          <label className="block text-sm font-medium text-gray-700 mb-1">
            Batch runs: {batchRuns}
          </label>
          <input
            type="range"
            min={5}
            max={50}
            step={5}
            value={batchRuns}
            onChange={(e) => setBatchRuns(Number(e.target.value))}
            className="w-full"
          />
        </div>

        <button
          onClick={() => onBatch({ ...getConfig(), runs: batchRuns })}
          disabled={isLoading || !serverConnected}
          className="w-full bg-purple-600 text-white py-2 px-4 rounded-lg hover:bg-purple-700 disabled:bg-gray-400 disabled:cursor-not-allowed transition-colors"
        >
          {isLoading ? 'Running...' : `Run ${batchRuns} Simulations`}
        </button>
      </div>

      {/* Quick info */}
      <div className="mt-4 text-xs text-gray-500 space-y-1">
        <p>• 4 periods = 1 year (quarterly model)</p>
        <p>• Austria 2010 Q1: 62 firms, 8,412 workers</p>
        <p>• Target: ~4-6% unemployment, ~2% GDP growth</p>
      </div>
    </div>
  );
}
