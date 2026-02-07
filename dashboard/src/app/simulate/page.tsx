'use client';

import { useState, useEffect, useCallback } from 'react';
import Link from 'next/link';
import {
  runEconSimulation,
  checkEconSimHealth,
  EconSimResult,
  EconSimConfig,
  StepMetrics,
} from '@/lib/econsim-api';
import {
  UnemploymentChart,
  ProductivityChart,
  CapacityUtilChart,
  GovernmentChart,
  ConsumptionRateChart,
  StockMarketChart,
  HousingMarketChart,
  FedPolicyChart,
  BankingHealthChart,
} from '@/components/EconSimCharts';

import {
  FirmBirthDeathChart,
  RealWageChart,
  HousingChart,
  LaborTightnessChart,
  GDPComponentsChart,
} from '@/components/ExpandedCharts';

import {
  GDPGrowthRateChart,
  BadDebtRatioChart,
  CreditGrowthChart,
  WealthIncomeChart,
  DividendsChart,
  RentGrowthChart,
} from '@/components/FullCharts';

import {
  BailoutTrackerChart,
  RateTransmissionChart,
  QEBalanceSheetChart,
  StimulusBreakdownChart,
  StimulusRecipientsChart,
  SectorEmploymentChart,
} from '@/components/PolicyCharts';

import {
  WealthOverviewChart,
  CreditOverviewChart,
  InflationOverviewChart,
  InventoryOverviewChart,
  MarkupMarginChart,
  PriceOverviewChart,
  GDPOverviewChart,
  GovDebtOverviewChart,
  BuffettIndicatorChart,
  ConsumptionVsProductionChart,
  MortgageAffordabilityChart,
} from '@/components/MergedCharts';

import {
  HomeownershipChart,
  MortgageHealthChart,
  HomePriceToIncomeChart,
  FirmDistressChart,
  FirmDebtHealthChart,
  WealthInequalityChart,
  ShareholderChart,
} from '@/components/NewCharts';

import {
  LaborForceStatusChart,
  BubbleDynamicsChart,
  BankSystemicRiskChart,
  GovernmentTransfersChart,
  FiscalRatiosEnhancedChart,
} from '@/components/NewIndicatorCharts';

import { 
  Sparkles, 
  TrendingUp, 
  TrendingDown, 
  Users, 
  Zap, 
  Github, 
  Beaker,
  ArrowRight,
  ExternalLink,
  BookOpen,
  AlertTriangle,
  CheckCircle,
  Banknote,
  Building2,
} from 'lucide-react';

export default function SimulatorPage() {
  const [serverConnected, setServerConnected] = useState(false);
  const [isLoading, setIsLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [result, setResult] = useState<EconSimResult | null>(null);
  const [isUsingCachedResult, setIsUsingCachedResult] = useState(false);

  // Form state
  const [households, setHouseholds] = useState(20000);
  const [firms, setFirms] = useState(920);
  const [years, setYears] = useState(40);
  const [seed, setSeed] = useState<string>('');
  const [showAdvanced, setShowAdvanced] = useState(false);
  const [preset, setPreset] = useState<string>('real_us_economy');
  const [warmupMonths, setWarmupMonths] = useState(240);

  // Advanced init params (undefined = use server defaults)
  const [initialWealth, setInitialWealth] = useState<string>('');
  const [initialFirmCash, setInitialFirmCash] = useState<string>('');
  const [baseMarkup, setBaseMarkup] = useState<string>('');
  const [initEmploymentRate, setInitEmploymentRate] = useState<string>('');
  const [initInventoryMonths, setInitInventoryMonths] = useState<string>('');
  const [initDebtMultiplier, setInitDebtMultiplier] = useState<string>('');
  const [initLoanFraction, setInitLoanFraction] = useState<string>('');
  const [initLoanMonths, setInitLoanMonths] = useState<string>('');
  const [initRetainedEarnings, setInitRetainedEarnings] = useState<string>('');
  const [initBorrowerCash, setInitBorrowerCash] = useState<string>('');
  const [outputBuffer, setOutputBuffer] = useState<string>('');
  const [wealthInequality, setWealthInequality] = useState<string>('');

  // Load cached simulation result on mount (so visitors see charts immediately)
  useEffect(() => {
    fetch('/cached-simulation.json')
      .then(res => res.json())
      .then((raw: Partial<EconSimResult> & { history?: StepMetrics[] }) => {
        // Cached JSON may only have history — synthesize summary/final from it
        const history = raw.history ?? [];
        if (history.length === 0) return;

        const final = history[history.length - 1];
        const avg = (arr: number[]) => arr.length ? arr.reduce((a, b) => a + b, 0) / arr.length : 0;

        const summary = raw.summary ?? {
          avg_unemployment: avg(history.map(h => h.unemployment_rate)),
          max_unemployment: Math.max(...history.map(h => h.unemployment_rate)),
          avg_inflation: avg(history.map(h => h.inflation)),
          gdp_growth: history.length > 60 
            ? (final.gdp / Math.max(history[0].gdp, 0.001)) ** (12 / history.length) - 1 
            : 0,
        };

        const data: EconSimResult = {
          config: raw.config ?? { n_households: 20000, n_firms: 920, periods: history.length, preset: (raw as Record<string, unknown>).preset as string ?? 'real_us_economy' },
          initial_valid: raw.initial_valid ?? true,
          history,
          summary: summary as EconSimResult['summary'],
          final: (raw.final ?? final) as EconSimResult['final'],
        };
        setResult(data);
        setIsUsingCachedResult(true);
      })
      .catch(() => {
        // If cached result fails to load, just show empty state
        console.log('No cached simulation available');
      });
  }, []);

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
    setIsUsingCachedResult(false);
    try {
      const config: Partial<EconSimConfig> = {
        n_households: households,
        n_firms: firms,
        periods: years * 12,
        seed: seed ? parseInt(seed, 10) : undefined,
        preset: preset || undefined,
        warmup_months: warmupMonths,
        ...(initialWealth ? { initial_wealth: parseFloat(initialWealth) } : {}),
        ...(initialFirmCash ? { initial_firm_cash: parseFloat(initialFirmCash) } : {}),
        ...(baseMarkup ? { base_markup: parseFloat(baseMarkup) } : {}),
        ...(wealthInequality ? { wealth_inequality: parseFloat(wealthInequality) } : {}),
        ...(outputBuffer ? { output_buffer: parseFloat(outputBuffer) } : {}),
        ...(initEmploymentRate ? { init_employment_rate: parseFloat(initEmploymentRate) } : {}),
        ...(initInventoryMonths ? { init_inventory_months: parseFloat(initInventoryMonths) } : {}),
        ...(initDebtMultiplier ? { init_debt_multiplier: parseFloat(initDebtMultiplier) } : {}),
        ...(initLoanFraction ? { init_loan_fraction: parseFloat(initLoanFraction) } : {}),
        ...(initLoanMonths ? { init_loan_months: parseFloat(initLoanMonths) } : {}),
        ...(initRetainedEarnings ? { init_retained_earnings: parseFloat(initRetainedEarnings) } : {}),
        ...(initBorrowerCash ? { init_borrower_cash: parseFloat(initBorrowerCash) } : {}),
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
    <div className="min-h-screen bg-[var(--nc-cream)]">
      {/* ========== HERO SECTION: THE FULL PICTURE ========== */}
      <section className="relative bg-[var(--nc-dark)] text-white overflow-hidden">
        {/* Decorative background elements */}
        <div className="absolute top-0 right-0 w-[600px] h-[600px] bg-[var(--nc-blue)] opacity-5 rounded-full blur-[150px] translate-x-1/3 -translate-y-1/3 pointer-events-none"></div>
        <div className="absolute bottom-0 left-0 w-[500px] h-[500px] bg-[var(--nc-yellow)] opacity-5 rounded-full blur-[150px] -translate-x-1/3 translate-y-1/3 pointer-events-none"></div>
        
        <div className="relative z-10 max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-16 md:py-24">
          <div className="text-center max-w-4xl mx-auto mb-12">
            <div className="inline-flex items-center gap-2 bg-[var(--nc-yellow)] text-[var(--nc-dark)] px-4 py-2 rounded-full text-sm font-bold uppercase tracking-wider mb-6">
              <Sparkles className="w-4 h-4" />
              The Full Picture
            </div>
            <h1 className="text-4xl md:text-6xl font-bold mb-6 leading-tight text-white">
              1 Million Household<br />
              <span className="text-[var(--nc-yellow)]">Simulation</span>
            </h1>
            <p className="text-xl text-gray-300 leading-relaxed max-w-3xl mx-auto">
              Our full model simulates a scaled US economy: 1 million households, 50,000 firms, 
              3 banks, 1 government. Real economic dynamics at realistic scale.
            </p>
          </div>

          {/* Four Scenario Cards */}
          <h2 className="text-2xl font-bold text-white text-center mb-8">Four possible futures:</h2>
          <div className="grid md:grid-cols-2 gap-6 max-w-6xl mx-auto">
            {/* Card 1: Stable Economy Baseline */}
            <div className="bg-[var(--nc-dark-80)] rounded-2xl border border-[var(--nc-dark-70)] overflow-hidden hover:border-[var(--nc-green)] transition-all duration-300">
              <div className="p-5 border-b border-[var(--nc-dark-70)]">
                <div className="flex items-center gap-3">
                  <div className="w-9 h-9 rounded-lg bg-[var(--nc-green)] flex items-center justify-center">
                    <CheckCircle className="w-4 h-4 text-white" />
                  </div>
                  <div>
                    <h3 className="text-lg font-bold text-white">Stable Baseline</h3>
                    <p className="text-xs text-gray-400">No AI disruption</p>
                  </div>
                </div>
              </div>
              <div className="p-5 space-y-3">
                <div className="grid grid-cols-3 gap-2 text-center">
                  <div><p className="text-green-400 font-bold text-sm">+2.1%/yr</p><p className="text-[10px] text-gray-500">GDP</p></div>
                  <div><p className="text-green-400 font-bold text-sm">4.2%</p><p className="text-[10px] text-gray-500">Unemployment</p></div>
                  <div><p className="text-green-400 font-bold text-sm">Stable</p><p className="text-[10px] text-gray-500">Economy</p></div>
                </div>
                <div className="relative h-24 bg-[var(--nc-dark-90)] rounded-lg overflow-hidden">
                  <svg viewBox="0 0 400 100" className="w-full h-full" preserveAspectRatio="none">
                    <path d="M 0 50 Q 100 47 200 43 T 400 35" fill="none" stroke="#22c55e" strokeWidth="2" opacity="0.8"/>
                    <path d="M 0 45 Q 100 43 200 40 T 400 33" fill="none" stroke="#22c55e" strokeWidth="2" opacity="0.6"/>
                    <text x="10" y="95" fill="#6b7280" fontSize="10">0</text>
                    <text x="195" y="95" fill="#6b7280" fontSize="10">5</text>
                    <text x="380" y="95" fill="#6b7280" fontSize="10">10 yrs</text>
                  </svg>
                </div>
              </div>
            </div>

            {/* Card 2: Business As Usual (Death Spiral) */}
            <div className="bg-[var(--nc-dark-80)] rounded-2xl border border-[var(--nc-dark-70)] overflow-hidden hover:border-[var(--nc-red)] transition-all duration-300">
              <div className="p-5 border-b border-[var(--nc-dark-70)]">
                <div className="flex items-center gap-3">
                  <div className="w-9 h-9 rounded-lg bg-[var(--nc-red)] flex items-center justify-center">
                    <AlertTriangle className="w-4 h-4 text-white" />
                  </div>
                  <div>
                    <h3 className="text-lg font-bold text-white">Business As Usual</h3>
                    <p className="text-xs text-gray-400">AI + No policy change</p>
                  </div>
                </div>
              </div>
              <div className="p-5 space-y-3">
                <div className="grid grid-cols-3 gap-2 text-center">
                  <div><p className="text-red-400 font-bold text-sm">40-50%</p><p className="text-[10px] text-gray-500">Unemployment</p></div>
                  <div><p className="text-red-400 font-bold text-sm">-50%</p><p className="text-[10px] text-gray-500">GDP</p></div>
                  <div><p className="text-red-400 font-bold text-sm">Collapse</p><p className="text-[10px] text-gray-500">Permanent</p></div>
                </div>
                <div className="relative h-24 bg-[var(--nc-dark-90)] rounded-lg overflow-hidden">
                  <svg viewBox="0 0 400 100" className="w-full h-full" preserveAspectRatio="none">
                    <line x1="100" y1="0" x2="100" y2="85" stroke="#ef4444" strokeWidth="1" strokeDasharray="3" opacity="0.4"/>
                    <path d="M 0 35 L 100 33 L 130 45 L 200 63 L 300 69 L 400 71" fill="none" stroke="#ef4444" strokeWidth="2" opacity="0.8"/>
                    <path d="M 0 50 L 100 50 L 130 30 L 200 10 L 300 5 L 400 3" fill="none" stroke="#ef4444" strokeWidth="2" opacity="0.6"/>
                    <text x="10" y="95" fill="#6b7280" fontSize="10">0</text>
                    <text x="195" y="95" fill="#6b7280" fontSize="10">5</text>
                    <text x="380" y="95" fill="#6b7280" fontSize="10">10 yrs</text>
                  </svg>
                </div>
              </div>
            </div>

            {/* Card 3: Tax & UBI Attempt (Fails) */}
            <div className="bg-[var(--nc-dark-80)] rounded-2xl border border-[var(--nc-dark-70)] overflow-hidden hover:border-yellow-500 transition-all duration-300">
              <div className="p-5 border-b border-[var(--nc-dark-70)]">
                <div className="flex items-center gap-3">
                  <div className="w-9 h-9 rounded-lg bg-yellow-500 flex items-center justify-center">
                    <Banknote className="w-4 h-4 text-white" />
                  </div>
                  <div>
                    <h3 className="text-lg font-bold text-white">Tax & UBI Attempt</h3>
                    <p className="text-xs text-gray-400">AI + Redistribute profits</p>
                  </div>
                </div>
              </div>
              <div className="p-5 space-y-3">
                <div className="grid grid-cols-3 gap-2 text-center">
                  <div><p className="text-yellow-400 font-bold text-sm">$6T/yr</p><p className="text-[10px] text-gray-500">UBI Cost</p></div>
                  <div><p className="text-yellow-400 font-bold text-sm">136%</p><p className="text-[10px] text-gray-500">of Tax Rev</p></div>
                  <div><p className="text-red-400 font-bold text-sm">Debt Spiral</p><p className="text-[10px] text-gray-500">Fails</p></div>
                </div>
                <div className="relative h-24 bg-[var(--nc-dark-90)] rounded-lg overflow-hidden">
                  <svg viewBox="0 0 400 100" className="w-full h-full" preserveAspectRatio="none">
                    <line x1="100" y1="0" x2="100" y2="85" stroke="#eab308" strokeWidth="1" strokeDasharray="3" opacity="0.4"/>
                    <path d="M 0 45 L 100 43 L 150 37 L 200 45 L 280 60 L 400 70" fill="none" stroke="#eab308" strokeWidth="2" opacity="0.8"/>
                    <path d="M 0 55 L 100 55 L 150 45 L 200 50 L 280 65 L 400 73" fill="none" stroke="#ef4444" strokeWidth="2" opacity="0.6" strokeDasharray="4"/>
                    <text x="10" y="95" fill="#6b7280" fontSize="10">0</text>
                    <text x="195" y="95" fill="#6b7280" fontSize="10">5</text>
                    <text x="380" y="95" fill="#6b7280" fontSize="10">10 yrs</text>
                  </svg>
                </div>
              </div>
            </div>

            {/* Card 4: Public Ownership (Success) */}
            <div className="bg-[var(--nc-dark-80)] rounded-2xl border border-[var(--nc-dark-70)] overflow-hidden hover:border-[var(--nc-blue)] transition-all duration-300">
              <div className="p-5 border-b border-[var(--nc-dark-70)]">
                <div className="flex items-center gap-3">
                  <div className="w-9 h-9 rounded-lg bg-[var(--nc-blue)] flex items-center justify-center">
                    <Building2 className="w-4 h-4 text-white" />
                  </div>
                  <div>
                    <h3 className="text-lg font-bold text-white">Public Ownership</h3>
                    <p className="text-xs text-gray-400">AI + Shared prosperity</p>
                  </div>
                </div>
              </div>
              <div className="p-5 space-y-3">
                <div className="grid grid-cols-3 gap-2 text-center">
                  <div><p className="text-blue-400 font-bold text-sm">4%</p><p className="text-[10px] text-gray-500">Unemployment</p></div>
                  <div><p className="text-blue-400 font-bold text-sm">+40%</p><p className="text-[10px] text-gray-500">GDP/capita</p></div>
                  <div><p className="text-green-400 font-bold text-sm">25hr</p><p className="text-[10px] text-gray-500">Work Week</p></div>
                </div>
                <div className="relative h-24 bg-[var(--nc-dark-90)] rounded-lg overflow-hidden">
                  <svg viewBox="0 0 400 100" className="w-full h-full" preserveAspectRatio="none">
                    <line x1="100" y1="0" x2="100" y2="85" stroke="#3b82f6" strokeWidth="1" strokeDasharray="3" opacity="0.4"/>
                    <path d="M 0 45 L 100 43 L 150 35 L 200 30 L 300 20 L 400 13" fill="none" stroke="#3b82f6" strokeWidth="2" opacity="0.8"/>
                    <path d="M 0 50 L 100 50 L 150 45 L 200 40 L 300 35 L 400 33" fill="none" stroke="#22c55e" strokeWidth="2" opacity="0.6"/>
                    <text x="10" y="95" fill="#6b7280" fontSize="10">0</text>
                    <text x="195" y="95" fill="#6b7280" fontSize="10">5</text>
                    <text x="380" y="95" fill="#6b7280" fontSize="10">10 yrs</text>
                  </svg>
                </div>
              </div>
            </div>
          </div>

          {/* Coming Soon Note */}
          <div className="text-center mt-10">
            <p className="text-gray-400 text-sm">
              <Sparkles className="w-4 h-4 inline mr-2" />
              Full results from our 130M household simulation, <span className="text-[var(--nc-yellow)] font-semibold">coming soon</span>
            </p>
          </div>
        </div>
      </section>

      {/* ========== TRY IT YOURSELF SECTION ========== */}
      <section className="py-16 md:py-24">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          {/* Section Header */}
          <div className="text-center max-w-3xl mx-auto mb-12">
            <div className="inline-flex items-center gap-2 px-4 py-2 rounded-full text-sm font-bold uppercase tracking-wider mb-6" style={{ backgroundColor: 'rgba(59, 130, 246, 0.1)', color: '#3b82f6' }}>
              <Beaker className="w-4 h-4" />
              Try It Yourself
            </div>
            <h2 className="text-3xl md:text-5xl font-bold mb-6 text-[var(--nc-dark)]">
              Run a Scaled-Down Version<br />
              <span className="text-[var(--nc-blue)]">In Your Browser</span>
            </h2>
            <p className="text-xl text-[var(--nc-dark-70)] mb-6">
              Limited to 1,000 households to save server resources, but featuring the same 
              economic dynamics as our full model. Watch feedback loops unfold in real-time.
            </p>
            
            {/* GitHub callout */}
            <div className="inline-flex flex-col sm:flex-row items-center gap-4 bg-[var(--nc-smoke)] border border-[var(--color-border)] rounded-xl px-6 py-4">
              <p className="text-sm text-[var(--nc-dark-70)]">
                Want to run the full simulation? Clone our repo and run locally.
              </p>
              <a 
                href="https://github.com/New-Consensus/crashlab-simulator" 
                target="_blank"
                rel="noopener noreferrer"
                className="btn btn-secondary text-sm flex items-center gap-2 whitespace-nowrap"
              >
                <Github className="w-4 h-4" />
                View on GitHub
                <ExternalLink className="w-3 h-3" />
              </a>
            </div>
          </div>

          {/* Error display */}
          {error && (
            <div className="mb-6 p-4 bg-red-100 border border-red-400 text-red-700 rounded-lg max-w-5xl mx-auto">
              <strong>Error:</strong> {error}
            </div>
          )}

          {/* Server status */}
          {!serverConnected && (
            <div className="mb-6 p-4 bg-amber-50 border border-amber-200 text-amber-800 rounded-lg max-w-5xl mx-auto">
              <p className="font-medium">⚠️ Simulation server not connected</p>
              <p className="text-sm mt-1">
                The Julia backend server is required. Start it with:{' '}
                <code className="bg-amber-200 px-1 rounded text-xs">
                  julia --project=. src/econsim_server.jl
                </code>
              </p>
            </div>
          )}

          {/* Simulator UI */}
          <div className="grid grid-cols-1 lg:grid-cols-4 gap-6">
            {/* Controls Sidebar */}
            <div className="lg:col-span-1 space-y-4">
              {/* Configuration Panel */}
              <div className="bg-white rounded-2xl shadow-lg border border-[var(--color-border)] p-5">
                {/* Header */}
                <div className="mb-4">
                  <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-2">
                    <h3 className="text-lg font-semibold flex items-center gap-2">
                      <span>⚙️</span> Configuration
                    </h3>
                    <span className="inline-flex items-center gap-1.5 bg-blue-100 text-blue-700 text-xs font-medium px-3 py-1.5 rounded-full whitespace-nowrap">
                      <Beaker className="w-3.5 h-3.5" />
                      Browser Demo
                    </span>
                  </div>
                </div>
                
                <div className="bg-blue-50 border border-blue-200 rounded-lg p-3 mb-4">
                  <p className="text-sm text-blue-700 font-medium">
                    🖥️ 10,000 households default • 40 years • Presets with warmup
                  </p>
                </div>
                
                <div className="space-y-4">
                  {/* Preset Selector */}
                  <div>
                    <label className="block text-sm font-medium text-slate-700 mb-2">
                      Scenario Preset
                    </label>
                    <div className="space-y-2">
                      <label className={`flex items-center gap-3 p-3 border rounded-lg cursor-pointer ${preset === 'neolib_utopia' ? 'bg-green-50 border-green-300' : 'bg-slate-50 border-slate-200'}`}>
                        <input type="radio" name="preset" value="neolib_utopia" checked={preset === 'neolib_utopia'} onChange={() => setPreset('neolib_utopia')} className="text-green-600" />
                        <div className="flex-1">
                          <p className="font-medium text-sm">Neolib Utopia</p>
                          <p className="text-xs text-slate-500">Stable, self-correcting markets</p>
                        </div>
                        <CheckCircle className="w-4 h-4 text-green-600" />
                      </label>
                      <label className={`flex items-center gap-3 p-3 border rounded-lg cursor-pointer ${preset === 'real_us_economy' ? 'bg-blue-50 border-blue-300' : 'bg-slate-50 border-slate-200'}`}>
                        <input type="radio" name="preset" value="real_us_economy" checked={preset === 'real_us_economy'} onChange={() => setPreset('real_us_economy')} className="text-blue-600" />
                        <div className="flex-1">
                          <p className="font-medium text-sm">Real US Economy</p>
                          <p className="text-xs text-slate-500">Bubbles, crashes, bank bailouts</p>
                        </div>
                        <AlertTriangle className="w-4 h-4 text-blue-600" />
                      </label>
                      <label className={`flex items-center gap-3 p-3 border rounded-lg cursor-pointer ${preset === 'homeowner_bailout' ? 'bg-amber-50 border-amber-300' : 'bg-slate-50 border-slate-200'}`}>
                        <input type="radio" name="preset" value="homeowner_bailout" checked={preset === 'homeowner_bailout'} onChange={() => setPreset('homeowner_bailout')} className="text-amber-600" />
                        <div className="flex-1">
                          <p className="font-medium text-sm">Homeowner Bailout</p>
                          <p className="text-xs text-slate-500">Counterfactual: bail out homeowners</p>
                        </div>
                        <Building2 className="w-4 h-4 text-amber-600" />
                      </label>
                      <label className={`flex items-center gap-3 p-3 border rounded-lg cursor-pointer ${preset === '' ? 'bg-purple-50 border-purple-300' : 'bg-slate-50 border-slate-200'}`}>
                        <input type="radio" name="preset" value="" checked={preset === ''} onChange={() => { setPreset(''); setWarmupMonths(0); }} className="text-purple-600" />
                        <div className="flex-1">
                          <p className="font-medium text-sm">Custom (No Preset)</p>
                          <p className="text-xs text-slate-500">Use default parameters</p>
                        </div>
                      </label>
                    </div>
                  </div>

                  {/* Warmup Months */}
                  <div>
                    <label className="block text-sm font-medium text-slate-700 mb-1">
                      Warmup Period
                    </label>
                    <input
                      type="number"
                      value={warmupMonths}
                      onChange={(e) => setWarmupMonths(Math.max(0, parseInt(e.target.value) || 0))}
                      min={0}
                      max={600}
                      step={12}
                      className="w-full px-3 py-2 border rounded-lg focus:ring-blue-500 focus:border-blue-500"
                    />
                    <p className="text-xs text-slate-600 mt-1">= {(warmupMonths / 12).toFixed(0)} years discarded before recording ({warmupMonths} months)</p>
                  </div>

                  <div>
                    <label className="block text-sm font-medium text-slate-700 mb-1">
                      Households
                    </label>
                    <input
                      type="number"
                      value={households}
                      onChange={(e) => setHouseholds(Math.min(parseInt(e.target.value) || 100, 100000))}
                      min={100}
                      max={100000}
                      step={100}
                      className="w-full px-3 py-2 border rounded-lg focus:ring-blue-500 focus:border-blue-500"
                    />
                    <p className="text-xs text-slate-600 mt-1">Worker/consumer agents (max 100,000)</p>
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
                      max={10000}
                      step={10}
                      className="w-full px-3 py-2 border rounded-lg focus:ring-blue-500 focus:border-blue-500"
                    />
                    <p className="text-xs text-slate-600 mt-1">Producer agents (max 10,000)</p>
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
                      className="w-full px-3 py-2 border rounded-lg focus:ring-blue-500 focus:border-blue-500"
                    />
                    <p className="text-xs text-slate-600 mt-1">= {years * 12} monthly steps</p>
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
                      className="w-full px-3 py-2 border rounded-lg focus:ring-blue-500 focus:border-blue-500"
                    />
                    <p className="text-xs text-slate-600 mt-1">For reproducible runs</p>
                  </div>

                  {/* Advanced Parameters (collapsible) */}
                  <div className="border-t pt-3">
                    <button
                      type="button"
                      onClick={() => setShowAdvanced(!showAdvanced)}
                      className="text-sm text-blue-600 hover:text-blue-800 font-medium flex items-center gap-1"
                    >
                      {showAdvanced ? '▼' : '▶'} Advanced Init Parameters
                    </button>
                    {showAdvanced && (
                      <div className="mt-3 space-y-3 bg-slate-50 rounded-lg p-3">
                        <p className="text-xs text-slate-500 mb-2">Leave blank for defaults. These control initial economic conditions.</p>
                        
                        <div className="grid grid-cols-2 gap-3">
                          {[
                            { label: 'Household Wealth', state: initialWealth, setter: setInitialWealth, default_: '100', hint: 'Mean starting wealth' },
                            { label: 'Firm Cash', state: initialFirmCash, setter: setInitialFirmCash, default_: '500', hint: 'Starting cash per firm' },
                            { label: 'Base Markup', state: baseMarkup, setter: setBaseMarkup, default_: '0.172', hint: 'Firm price markup' },
                            { label: 'Employment Rate', state: initEmploymentRate, setter: setInitEmploymentRate, default_: '0.965', hint: 'Initial % employed' },
                            { label: 'Inventory (months)', state: initInventoryMonths, setter: setInitInventoryMonths, default_: '2.9', hint: 'Starting inventory' },
                            { label: 'Debt Multiplier', state: initDebtMultiplier, setter: setInitDebtMultiplier, default_: '7.0', hint: 'Govt debt / monthly GDP' },
                            { label: 'Loan Fraction', state: initLoanFraction, setter: setInitLoanFraction, default_: '0.30', hint: '% of firms with loans' },
                            { label: 'Loan Size (months)', state: initLoanMonths, setter: setInitLoanMonths, default_: '2.0', hint: 'Loan = N × wage bill' },
                            { label: 'Retained Earnings', state: initRetainedEarnings, setter: setInitRetainedEarnings, default_: '1.5', hint: 'Multiple of firm cash' },
                            { label: 'Borrower Cash', state: initBorrowerCash, setter: setInitBorrowerCash, default_: '1.0', hint: 'Cash mult for borrowers' },
                            { label: 'Output Buffer', state: outputBuffer, setter: setOutputBuffer, default_: '0.2', hint: 'Extra production margin' },
                            { label: 'Wealth Inequality', state: wealthInequality, setter: setWealthInequality, default_: '0.5', hint: 'Log-normal std dev' },
                          ].map(({ label, state, setter, default_, hint }) => (
                            <div key={label}>
                              <label className="block text-xs font-medium text-slate-600">{label}</label>
                              <input
                                type="text"
                                value={state}
                                onChange={(e) => setter(e.target.value)}
                                placeholder={default_}
                                className="w-full px-2 py-1 text-sm border rounded focus:ring-blue-500 focus:border-blue-500"
                              />
                              <p className="text-[10px] text-slate-400">{hint}</p>
                            </div>
                          ))}
                        </div>
                      </div>
                    )}
                  </div>

                  <button
                    onClick={handleRun}
                    disabled={isLoading || !serverConnected}
                    className="w-full bg-[var(--nc-blue)] hover:bg-blue-700 disabled:bg-slate-400 text-white font-semibold py-3 px-4 rounded-xl transition flex items-center justify-center gap-2"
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
                <div className="bg-white rounded-2xl shadow-lg border border-[var(--color-border)] p-5">
                  <h4 className="text-sm font-semibold text-slate-600 mb-3">📊 Results Summary</h4>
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

              {/* Key Insight */}
              <div className="bg-amber-50 border border-amber-200 rounded-2xl p-5">
                <h4 className="font-semibold text-amber-800 mb-2">💡 Key Insight</h4>
                <p className="text-sm text-amber-700">
                  Without government intervention, the economy naturally settles 
                  into high unemployment. This demonstrates why fiscal policy and 
                  automatic stabilizers are essential.
                </p>
                <Link href="/explained" className="text-amber-800 text-sm font-medium mt-3 inline-flex items-center gap-1 hover:underline">
                  Learn more <ArrowRight className="w-3 h-3" />
                </Link>
              </div>
            </div>

            {/* Results Area */}
            <div className="lg:col-span-3">
              {isLoading && (
                <div className="flex items-center justify-center h-96 bg-white rounded-2xl shadow-lg border border-[var(--color-border)]">
                  <div className="text-center">
                    <div className="animate-spin rounded-full h-16 w-16 border-b-4 border-[var(--nc-blue)] mx-auto mb-4" />
                    <p className="text-slate-600 text-lg">Running simulation...</p>
                    <p className="text-sm text-slate-500">Simulating {years} years ({years * 12} steps)</p>
                  </div>
                </div>
              )}

              {!isLoading && !result && (
                <div className="flex items-center justify-center h-96 bg-white rounded-2xl shadow-lg border border-[var(--color-border)]">
                  <div className="text-center text-slate-600">
                    <p className="text-6xl mb-4">📊</p>
                    <p className="text-xl font-medium">No results yet</p>
                    <p className="text-sm mt-2">Configure parameters and run a simulation</p>
                  </div>
                </div>
              )}

              {!isLoading && result && (
                <div className="space-y-6">
                  {/* Cached result indicator */}
                  {isUsingCachedResult && (
                    <div className="bg-blue-50 border border-blue-200 rounded-xl p-4 flex items-center justify-between">
                      <div className="flex items-center gap-3">
                        <span className="text-2xl">📊</span>
                        <div>
                          <p className="text-sm font-medium text-blue-800">Sample Simulation Results</p>
                          <p className="text-xs text-blue-600">1,000 households • 10 years • Stable economy baseline</p>
                        </div>
                      </div>
                      <span className="text-xs text-blue-500 hidden sm:block">Run your own simulation with the controls on the left</span>
                    </div>
                  )}
                  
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
                      value={(() => {
                        const f = result.final as unknown as Record<string, number>;
                        if (f.n_employed != null) return f.n_employed.toString();
                        const h = result.history[result.history.length - 1];
                        return ((h.private_employment ?? 0) + (h.government_employment ?? 0) + 
                         (h.nonprofit_employment ?? 0) + (h.religious_employment ?? 0) +
                         (h.contractor_employment ?? 0) + (h.self_employed_employment ?? 0)).toString();
                      })()}
                      icon="💼"
                      color="green"
                    />
                    <MetricCard
                      label="Avg Wage"
                      value={`$${(result.final.avg_wage ?? 0).toFixed(2)}`}
                      icon="💰"
                      color="blue"
                    />
                  </div>

                  {/* ===== SECTION 1: Macroeconomic Overview ===== */}
                  <div className="bg-white rounded-2xl shadow-lg border border-[var(--color-border)] p-5">
                    <h3 className="text-lg font-semibold mb-4">📈 Macroeconomic Overview</h3>
                    <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
                      <UnemploymentChart data={result.history} />
                      <LaborForceStatusChart data={result.history} />
                      <GDPOverviewChart data={result.history} />
                      <GDPGrowthRateChart data={result.history} />
                      <InflationOverviewChart data={result.history} />
                      <ConsumptionVsProductionChart data={result.history} />
                    </div>
                  </div>

                  {/* ===== SECTION 2: Government Sector ===== */}
                  <div className="bg-white rounded-2xl shadow-lg border border-[var(--color-border)] p-5">
                    <h3 className="text-lg font-semibold mb-4">🏛️ Government Sector</h3>
                    <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
                      <GovernmentChart data={result.history} />
                      <FiscalRatiosEnhancedChart data={result.history} />
                      <GovernmentTransfersChart data={result.history} />
                      <GovDebtOverviewChart data={result.history} />
                    </div>
                  </div>

                  {/* ===== SECTION 3: Bubblenomics ===== */}
                  <div className="bg-white rounded-2xl shadow-lg border border-[var(--color-border)] p-5">
                    <h3 className="text-lg font-semibold mb-4">📈 Bubblenomics</h3>
                    <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
                      <div className="md:col-span-2">
                        <BubbleDynamicsChart data={result.history} />
                      </div>
                      <StockMarketChart data={result.history} />
                      <HousingMarketChart data={result.history} />
                      <BuffettIndicatorChart data={result.history} />
                      <HomePriceToIncomeChart data={result.history} />
                      <FedPolicyChart data={result.history} />
                      <RateTransmissionChart data={result.history} />
                    </div>
                  </div>

                  {/* ===== SECTION 4: Banking & Credit ===== */}
                  <div className="bg-white rounded-2xl shadow-lg border border-[var(--color-border)] p-5">
                    <h3 className="text-lg font-semibold mb-4">🏦 Banking & Credit</h3>
                    <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
                      <BankingHealthChart data={result.history} />
                      <BankSystemicRiskChart data={result.history} />
                      <CreditOverviewChart data={result.history} />
                      <BadDebtRatioChart data={result.history} />
                      <CreditGrowthChart data={result.history} />
                    </div>
                  </div>

                  {/* ===== SECTION 5: Business Sector ===== */}
                  <div className="bg-white rounded-2xl shadow-lg border border-[var(--color-border)] p-5">
                    <h3 className="text-lg font-semibold mb-4">🏭 Business Sector</h3>
                    <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
                      <ProductivityChart data={result.history} />
                      <CapacityUtilChart data={result.history} />
                      <InventoryOverviewChart data={result.history} />
                      <MarkupMarginChart data={result.history} />
                      <FirmBirthDeathChart data={result.history} />
                      <FirmDistressChart data={result.history} />
                      <FirmDebtHealthChart data={result.history} />
                    </div>
                  </div>

                  {/* ===== SECTION 6: Households ===== */}
                  <div className="bg-white rounded-2xl shadow-lg border border-[var(--color-border)] p-5">
                    <h3 className="text-lg font-semibold mb-4">👥 Households</h3>
                    <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
                      <RealWageChart data={result.history} />
                      <WealthOverviewChart data={result.history} />
                      <WealthIncomeChart data={result.history} />
                      <ConsumptionRateChart data={result.history} />
                      <WealthInequalityChart data={result.history} />
                      <ShareholderChart data={result.history} />
                    </div>
                  </div>

                  {/* ===== SECTION 7: Housing Detail ===== */}
                  <div className="bg-white rounded-2xl shadow-lg border border-[var(--color-border)] p-5">
                    <h3 className="text-lg font-semibold mb-4">🏡 Housing Detail</h3>
                    <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
                      <HomeownershipChart data={result.history} />
                      <MortgageHealthChart data={result.history} />
                      <MortgageAffordabilityChart data={result.history} />
                      <HousingChart data={result.history} />
                      <RentGrowthChart data={result.history} />
                    </div>
                  </div>

                  {/* ===== SECTION 8: Prices & Income ===== */}
                  <div className="bg-white rounded-2xl shadow-lg border border-[var(--color-border)] p-5">
                    <h3 className="text-lg font-semibold mb-4">🏷️ Prices & Income</h3>
                    <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
                      <PriceOverviewChart data={result.history} />
                      <DividendsChart data={result.history} />
                      <GDPComponentsChart data={result.history} />
                      <LaborTightnessChart data={result.history} />
                    </div>
                  </div>

                  {/* ===== SECTION 9: Crisis Response ===== */}
                  <div className="bg-white rounded-2xl shadow-lg border border-[var(--color-border)] p-5">
                    <h3 className="text-lg font-semibold mb-4">🚨 Crisis Response</h3>
                    <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
                      <div className="md:col-span-2">
                        <BailoutTrackerChart data={result.history} />
                      </div>
                      <QEBalanceSheetChart data={result.history} />
                      <StimulusBreakdownChart data={result.history} />
                      <StimulusRecipientsChart data={result.history} />
                    </div>
                  </div>

                  {/* ===== SECTION 10: Sector Detail ===== */}
                  <div className="bg-white rounded-2xl shadow-lg border border-[var(--color-border)] p-5">
                    <h3 className="text-lg font-semibold mb-4">🏗️ Sector Detail</h3>
                    <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
                      <SectorEmploymentChart data={result.history} />
                    </div>
                  </div>
                </div>
              )}
            </div>
          </div>
        </div>
      </section>
    </div>
  );
}

// ========== COMPONENT HELPERS ==========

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
    <div className={`rounded-xl shadow-lg border border-[var(--color-border)] p-4 border-l-4 ${colorMap[color] || 'border-l-slate-500'}`}>
      <div className="flex items-center gap-2">
        <span className="text-2xl">{icon}</span>
        <div>
          <p className="text-xs text-slate-600">{label}</p>
          <p className="text-xl font-bold">{value}</p>
        </div>
      </div>
    </div>
  );
}
