'use client';

import {
  AlertTriangle,
  CheckCircle2,
  CircleDotDashed,
  ShieldAlert,
  XCircle,
} from 'lucide-react';
import {
  RunTier,
  RunTierConfig,
  SeedHealthResult,
  SeedStatus,
  SimulationHealthReport,
} from '@/lib/simulation-health';

interface SimulationHealthPanelProps {
  runTier: RunTier;
  onRunTierChange: (tier: RunTier) => void;
  runTierConfigs: Record<RunTier, RunTierConfig>;
  report: SimulationHealthReport | null;
  runHistory: SimulationHealthReport[];
  isLoading: boolean;
  progress: { completed: number; total: number; currentSeed: number | null } | null;
  error: string | null;
  canRun: boolean;
  onRun: () => void;
}

const STATUS_STYLES: Record<
  SeedStatus,
  { badge: string; text: string; bar: string; pillText: string; label: string }
> = {
  TARGET: {
    badge: 'bg-emerald-100 text-emerald-800 border-emerald-200',
    text: 'text-emerald-700',
    bar: 'bg-emerald-500',
    pillText: 'text-emerald-700',
    label: 'Target',
  },
  ACCEPTABLE: {
    badge: 'bg-blue-100 text-blue-800 border-blue-200',
    text: 'text-blue-700',
    bar: 'bg-blue-500',
    pillText: 'text-blue-700',
    label: 'Acceptable',
  },
  OUTLIER: {
    badge: 'bg-amber-100 text-amber-800 border-amber-200',
    text: 'text-amber-700',
    bar: 'bg-amber-500',
    pillText: 'text-amber-700',
    label: 'Outlier',
  },
  HARD_FAIL: {
    badge: 'bg-red-100 text-red-800 border-red-200',
    text: 'text-red-700',
    bar: 'bg-red-500',
    pillText: 'text-red-700',
    label: 'Hard fail',
  },
};

function formatPct(value: number): string {
  return `${(value * 100).toFixed(1)}%`;
}

function getGateCardStyle(passed: boolean): string {
  return passed
    ? 'border-emerald-200 bg-emerald-50 text-emerald-800'
    : 'border-red-200 bg-red-50 text-red-800';
}

function getGateIcon(passed: boolean) {
  return passed ? <CheckCircle2 className="h-4 w-4" /> : <XCircle className="h-4 w-4" />;
}

function recentRunDelta(current: SimulationHealthReport, previous: SimulationHealthReport | null) {
  if (!previous) {
    return null;
  }
  return {
    avgUnemploymentDelta:
      current.summary.avgUnemployment - previous.summary.avgUnemployment,
    avgFirmsDelta: current.summary.avgActiveFirms - previous.summary.avgActiveFirms,
  };
}

function formatSigned(value: number, digits = 1): string {
  if (value > 0) {
    return `+${value.toFixed(digits)}`;
  }
  return value.toFixed(digits);
}

function seedStatusLabel(seedResult: SeedHealthResult): string {
  return STATUS_STYLES[seedResult.status].label;
}

export function SimulationHealthPanel({
  runTier,
  onRunTierChange,
  runTierConfigs,
  report,
  runHistory,
  isLoading,
  progress,
  error,
  canRun,
  onRun,
}: SimulationHealthPanelProps) {
  const activeConfig = runTierConfigs[runTier];
  const selectedRun = report ?? runHistory[0] ?? null;
  const previousRun = runHistory.length > 1 ? runHistory[1] : null;
  const delta = selectedRun ? recentRunDelta(selectedRun, previousRun) : null;

  return (
    <div className="bg-white rounded-2xl shadow-lg border border-[var(--color-border)] p-5 md:p-6 space-y-6">
      <div className="flex flex-col gap-3 md:flex-row md:items-center md:justify-between">
        <div>
          <h3 className="text-xl font-semibold text-[var(--nc-dark)]">Simulation Health</h3>
          <p className="text-sm text-slate-600">
            Tiered baseline evaluation with per-seed status and batch gates.
          </p>
        </div>
        <button
          type="button"
          onClick={onRun}
          disabled={!canRun || isLoading}
          className="w-full md:w-auto inline-flex justify-center items-center gap-2 bg-[var(--nc-blue)] text-white hover:bg-blue-700 disabled:bg-slate-400 disabled:cursor-not-allowed font-semibold px-4 py-2.5 rounded-xl transition"
        >
          {isLoading ? 'Running health check...' : 'Run Health Check'}
        </button>
      </div>

      <div className="grid grid-cols-1 md:grid-cols-3 gap-3">
        {(Object.keys(runTierConfigs) as RunTier[]).map((tier) => {
          const config = runTierConfigs[tier];
          const selected = tier === runTier;
          return (
            <button
              key={tier}
              type="button"
              onClick={() => onRunTierChange(tier)}
              className={`text-left rounded-xl border p-4 transition ${
                selected
                  ? 'border-[var(--nc-blue)] bg-blue-50'
                  : 'border-[var(--color-border)] bg-white hover:bg-slate-50'
              }`}
            >
              <div className="flex items-center justify-between gap-2 mb-2">
                <span className="font-semibold text-[var(--nc-dark)]">{config.label}</span>
                {selected && <CheckCircle2 className="w-4 h-4 text-[var(--nc-blue)]" />}
              </div>
              <p className="text-xs text-slate-600 mb-3">{config.description}</p>
              <p className="text-xs text-slate-500">
                {config.nHouseholds.toLocaleString()} households / {config.nFirms.toLocaleString()} firms
              </p>
              <p className="text-xs text-slate-500">
                {config.seeds.length} seed{config.seeds.length === 1 ? '' : 's'} • {config.periods / 12} years
              </p>
            </button>
          );
        })}
      </div>

      <div className="bg-slate-50 rounded-xl border border-slate-200 p-4">
        <p className="text-sm font-medium text-slate-700 mb-1">Selected run tier</p>
        <p className="text-sm text-slate-600">
          {activeConfig.nHouseholds.toLocaleString()} households • {activeConfig.nFirms.toLocaleString()} firms •{' '}
          {activeConfig.seeds.length} seed{activeConfig.seeds.length === 1 ? '' : 's'} • {activeConfig.periods / 12}{' '}
          years • warmup {activeConfig.warmupMonths / 12} years
        </p>
        <p className="text-xs text-slate-500 mt-2">
          Batch gates: target pass fraction ≥ 80%, acceptable outliers ≤ 1, hard-limit violations = 0.
        </p>
      </div>

      {isLoading && progress && (
        <div className="rounded-xl border border-blue-200 bg-blue-50 p-4">
          <div className="flex items-center justify-between text-sm mb-2 text-blue-800">
            <span>Running seed batch...</span>
            <span>
              {progress.completed}/{progress.total}
            </span>
          </div>
          <div className="w-full h-2 bg-blue-100 rounded-full overflow-hidden">
            <div
              className="h-full bg-blue-500 transition-all"
              style={{
                width: `${progress.total > 0 ? (progress.completed / progress.total) * 100 : 0}%`,
              }}
            />
          </div>
          {progress.currentSeed !== null && (
            <p className="text-xs text-blue-700 mt-2">Current seed: {progress.currentSeed}</p>
          )}
        </div>
      )}

      {error && (
        <div className="rounded-xl border border-red-200 bg-red-50 p-4 text-sm text-red-700">
          <span className="font-semibold">Health check failed:</span> {error}
        </div>
      )}

      {!selectedRun && !isLoading && (
        <div className="rounded-xl border border-dashed border-slate-300 p-6 text-center text-slate-600">
          <p className="font-medium">No simulation health run yet.</p>
          <p className="text-sm mt-1">Pick a tier and run the health check to see seed-level gating.</p>
        </div>
      )}

      {selectedRun && (
        <div className="space-y-6">
          <div className="grid grid-cols-2 lg:grid-cols-4 gap-3">
            <SummaryCard
              label="Run tier"
              value={selectedRun.config.label}
              detail={`${selectedRun.seedResults.length} seeds`}
              tone="neutral"
            />
            <SummaryCard
              label="Overall"
              value={selectedRun.overallPass ? 'PASS' : 'FAIL'}
              detail={new Date(selectedRun.generatedAt).toLocaleString()}
              tone={selectedRun.overallPass ? 'good' : 'bad'}
            />
            <SummaryCard
              label="Avg unemployment"
              value={formatPct(selectedRun.summary.avgUnemployment)}
              detail={`range ${formatPct(selectedRun.summary.minUnemployment)}-${formatPct(
                selectedRun.summary.maxUnemployment
              )}`}
              tone="neutral"
            />
            <SummaryCard
              label="Avg active firms"
              value={selectedRun.summary.avgActiveFirms.toFixed(1)}
              detail={delta ? `${formatSigned(delta.avgFirmsDelta, 1)} vs previous` : 'First run in session'}
              tone={delta && delta.avgFirmsDelta < 0 ? 'warn' : 'neutral'}
            />
          </div>

          <div className="rounded-xl border border-slate-200 bg-slate-50 p-4">
            <div className="flex items-center justify-between mb-3">
              <p className="text-sm font-semibold text-slate-700">Per-seed status counts</p>
              <p className="text-xs text-slate-500">Sorted by severity for outlier detection</p>
            </div>
            <div className="grid grid-cols-2 md:grid-cols-4 gap-3 mb-3">
              {(Object.keys(STATUS_STYLES) as SeedStatus[]).map((status) => (
                <div key={status} className="rounded-lg bg-white border border-slate-200 p-3">
                  <p className={`text-xs uppercase font-semibold ${STATUS_STYLES[status].pillText}`}>
                    {STATUS_STYLES[status].label}
                  </p>
                  <p className="text-2xl font-bold text-slate-800">{selectedRun.counts[status]}</p>
                </div>
              ))}
            </div>
            <div className="h-3 rounded-full overflow-hidden bg-slate-200 flex">
              {(Object.keys(STATUS_STYLES) as SeedStatus[]).map((status) => {
                const total = selectedRun.seedResults.length;
                const width = total > 0 ? (selectedRun.counts[status] / total) * 100 : 0;
                return (
                  <div
                    key={status}
                    className={STATUS_STYLES[status].bar}
                    style={{ width: `${width}%` }}
                    title={`${STATUS_STYLES[status].label}: ${selectedRun.counts[status]}`}
                  />
                );
              })}
            </div>
          </div>

          <div>
            <p className="text-sm font-semibold text-slate-700 mb-3">Batch gate status</p>
            <div className="grid grid-cols-1 md:grid-cols-3 gap-3">
              {selectedRun.gates.map((gate) => (
                <div
                  key={gate.id}
                  className={`rounded-xl border p-4 ${getGateCardStyle(gate.passed)}`}
                >
                  <div className="flex items-center gap-2 mb-2">
                    {getGateIcon(gate.passed)}
                    <p className="font-semibold text-sm">{gate.label}</p>
                  </div>
                  <p className="text-sm">
                    {gate.id === 'acceptable-outliers'
                      ? `${gate.actual} / max ${gate.required}`
                      : `${gate.actual} / required ${gate.required}`}
                  </p>
                  <p className="text-xs opacity-80 mt-1">{gate.detail}</p>
                </div>
              ))}
            </div>
          </div>

          <div className="grid grid-cols-1 xl:grid-cols-2 gap-4">
            <div className="rounded-xl border border-slate-200 p-4">
              <p className="text-sm font-semibold text-slate-700 mb-3">Outlier spotlight</p>
              {selectedRun.seedResults.filter((seed) => seed.status !== 'TARGET' && seed.status !== 'ACCEPTABLE')
                .length === 0 ? (
                <p className="text-sm text-slate-600">No outliers in this batch.</p>
              ) : (
                <div className="space-y-2">
                  {selectedRun.seedResults
                    .filter((seed) => seed.status !== 'TARGET' && seed.status !== 'ACCEPTABLE')
                    .slice(0, 6)
                    .map((seed) => (
                      <div
                        key={seed.seed}
                        className="flex items-center justify-between rounded-lg bg-slate-50 border border-slate-200 p-3"
                      >
                        <div className="flex items-center gap-2">
                          {seed.status === 'HARD_FAIL' ? (
                            <ShieldAlert className="h-4 w-4 text-red-600" />
                          ) : (
                            <AlertTriangle className="h-4 w-4 text-amber-600" />
                          )}
                          <div>
                            <p className="text-sm font-medium text-slate-800">Seed {seed.seed}</p>
                            <p className="text-xs text-slate-500">
                              Unemployment {formatPct(seed.unemploymentRate)} • Firms {seed.activeFirms}
                            </p>
                          </div>
                        </div>
                        <span
                          className={`text-xs px-2 py-1 rounded-full border ${STATUS_STYLES[seed.status].badge}`}
                        >
                          {seedStatusLabel(seed)}
                        </span>
                      </div>
                    ))}
                </div>
              )}
            </div>

            <div className="rounded-xl border border-slate-200 p-4">
              <p className="text-sm font-semibold text-slate-700 mb-3">Added high-value indicators</p>
              <div className="grid grid-cols-2 gap-3">
                <IndicatorTile
                  label="Avg U-3"
                  value={formatPct(selectedRun.summary.avgU3Unemployment)}
                  tone="neutral"
                />
                <IndicatorTile
                  label="Avg U-6"
                  value={formatPct(selectedRun.summary.avgU6Unemployment)}
                  tone="neutral"
                />
                <IndicatorTile
                  label="U-6 minus U-3"
                  value={formatPct(
                    selectedRun.summary.avgU6Unemployment - selectedRun.summary.avgU3Unemployment
                  )}
                  tone="warn"
                />
                <IndicatorTile
                  label="Avg firms in distress"
                  value={selectedRun.summary.avgFirmsInDistress.toFixed(1)}
                  tone="warn"
                />
                <IndicatorTile
                  label="Avg banks stressed"
                  value={selectedRun.summary.avgBankingStressedCount.toFixed(1)}
                  tone="warn"
                />
                <IndicatorTile
                  label="Avg banks insolvent"
                  value={selectedRun.summary.avgBankingInsolventCount.toFixed(1)}
                  tone={selectedRun.summary.avgBankingInsolventCount > 0 ? 'bad' : 'good'}
                />
                <IndicatorTile
                  label="Avg foreclosures"
                  value={selectedRun.summary.avgTotalForeclosures.toFixed(1)}
                  tone="warn"
                />
                <IndicatorTile
                  label="Fed crisis-mode seeds"
                  value={selectedRun.summary.fedCrisisSeedCount.toString()}
                  tone={selectedRun.summary.fedCrisisSeedCount > 0 ? 'warn' : 'good'}
                />
              </div>
              <p className="text-xs text-slate-500 mt-3">
                These indicators were previously hard to compare at a glance; they are now surfaced at
                the batch level for faster tuning feedback.
              </p>
            </div>
          </div>

          <div className="rounded-xl border border-slate-200 p-4">
            <div className="flex items-center justify-between mb-3">
              <p className="text-sm font-semibold text-slate-700">Seed-by-seed outcomes</p>
              <p className="text-xs text-slate-500">Ordered: HARD_FAIL → OUTLIER → ACCEPTABLE → TARGET</p>
            </div>
            <div className="overflow-x-auto">
              <table className="w-full min-w-[760px] text-sm">
                <thead className="text-left text-slate-500 border-b border-slate-200">
                  <tr>
                    <th className="py-2 pr-4">Seed</th>
                    <th className="py-2 pr-4">Status</th>
                    <th className="py-2 pr-4">Unemployment</th>
                    <th className="py-2 pr-4">U-3 / U-6</th>
                    <th className="py-2 pr-4">Active firms</th>
                    <th className="py-2 pr-4">Annual GDP</th>
                    <th className="py-2 pr-0">Hard checks</th>
                  </tr>
                </thead>
                <tbody>
                  {selectedRun.seedResults.map((seed) => (
                    <tr key={seed.seed} className="border-b border-slate-100">
                      <td className="py-2 pr-4 font-medium text-slate-800">{seed.seed}</td>
                      <td className="py-2 pr-4">
                        <span
                          className={`inline-flex items-center gap-1 px-2 py-0.5 rounded-full border text-xs ${STATUS_STYLES[seed.status].badge}`}
                        >
                          <CircleDotDashed className="h-3 w-3" />
                          {seedStatusLabel(seed)}
                        </span>
                      </td>
                      <td className="py-2 pr-4">{formatPct(seed.unemploymentRate)}</td>
                      <td className="py-2 pr-4">
                        {formatPct(seed.unemploymentRateU3)} / {formatPct(seed.unemploymentRateU6)}
                      </td>
                      <td className="py-2 pr-4">{seed.activeFirms}</td>
                      <td className="py-2 pr-4">{seed.annualGdp.toFixed(0)}</td>
                      <td className="py-2 pr-0">
                        <span className={seed.checks.hardUnemploymentViolation ? 'text-red-700' : 'text-slate-500'}>
                          U
                        </span>
                        <span className="text-slate-300 mx-1">|</span>
                        <span className={seed.checks.activeFirmsViolation ? 'text-red-700' : 'text-slate-500'}>
                          F
                        </span>
                        <span className="text-slate-300 mx-1">|</span>
                        <span className={seed.checks.annualGdpViolation ? 'text-red-700' : 'text-slate-500'}>
                          G
                        </span>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
            <p className="text-xs text-slate-500 mt-2">Hard checks legend: U = hard unemployment, F = active firms, G = annual GDP.</p>
          </div>

          {runHistory.length > 1 && (
            <div className="rounded-xl border border-slate-200 p-4">
              <p className="text-sm font-semibold text-slate-700 mb-3">Recent run comparisons</p>
              <div className="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-3 gap-3">
                {runHistory.slice(0, 6).map((historyRun, index) => (
                  <div key={`${historyRun.generatedAt}-${index}`} className="rounded-lg border border-slate-200 bg-slate-50 p-3">
                    <div className="flex items-center justify-between gap-2 mb-2">
                      <p className="font-medium text-slate-800 text-sm">{historyRun.config.label}</p>
                      <span
                        className={`text-xs font-semibold ${
                          historyRun.overallPass ? 'text-emerald-700' : 'text-red-700'
                        }`}
                      >
                        {historyRun.overallPass ? 'PASS' : 'FAIL'}
                      </span>
                    </div>
                    <p className="text-xs text-slate-600 mb-1">
                      Avg unemp: {formatPct(historyRun.summary.avgUnemployment)}
                    </p>
                    <p className="text-xs text-slate-600 mb-1">
                      Avg firms: {historyRun.summary.avgActiveFirms.toFixed(1)}
                    </p>
                    <p className="text-xs text-slate-500">
                      {new Date(historyRun.generatedAt).toLocaleString()}
                    </p>
                  </div>
                ))}
              </div>
            </div>
          )}
        </div>
      )}
    </div>
  );
}

function SummaryCard({
  label,
  value,
  detail,
  tone,
}: {
  label: string;
  value: string;
  detail: string;
  tone: 'good' | 'bad' | 'warn' | 'neutral';
}) {
  const toneClasses: Record<typeof tone, string> = {
    good: 'border-emerald-200 bg-emerald-50 text-emerald-800',
    bad: 'border-red-200 bg-red-50 text-red-800',
    warn: 'border-amber-200 bg-amber-50 text-amber-800',
    neutral: 'border-slate-200 bg-slate-50 text-slate-800',
  };
  return (
    <div className={`rounded-xl border p-3 ${toneClasses[tone]}`}>
      <p className="text-xs uppercase tracking-wide font-semibold opacity-80">{label}</p>
      <p className="text-xl font-bold">{value}</p>
      <p className="text-xs opacity-80 mt-1">{detail}</p>
    </div>
  );
}

function IndicatorTile({
  label,
  value,
  tone,
}: {
  label: string;
  value: string;
  tone: 'good' | 'bad' | 'warn' | 'neutral';
}) {
  const toneClasses: Record<typeof tone, string> = {
    good: 'border-emerald-200 text-emerald-800 bg-emerald-50',
    bad: 'border-red-200 text-red-800 bg-red-50',
    warn: 'border-amber-200 text-amber-800 bg-amber-50',
    neutral: 'border-slate-200 text-slate-800 bg-slate-50',
  };
  return (
    <div className={`rounded-lg border p-3 ${toneClasses[tone]}`}>
      <p className="text-xs font-medium opacity-80">{label}</p>
      <p className="text-lg font-bold">{value}</p>
    </div>
  );
}
