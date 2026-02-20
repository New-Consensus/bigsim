import { StepMetrics } from '@/lib/econsim-api';

export const HEALTH_STEPS = 480;
export const HEALTH_WARMUP_MONTHS = 240;
export const FIRM_SCALE_BASE_HOUSEHOLDS = 20_000;
export const FIRM_SCALE_BASE_FIRMS = 920;

export const DEFAULT_REAL_BATCH_SEEDS = [
  42, 123, 456, 789, 1001, 2025, 3141, 4242, 5555, 9999,
  11003, 12007, 13001, 14009, 15013, 16001, 17011, 18013, 19001, 20011,
] as const;

export type RunTier = 'quick-smoke' | 'scale-smoke' | 'real-batch';
export type SeedStatus = 'TARGET' | 'ACCEPTABLE' | 'OUTLIER' | 'HARD_FAIL';

export interface RunTierConfig {
  tier: RunTier;
  label: string;
  description: string;
  nHouseholds: number;
  nFirms: number;
  seeds: number[];
  periods: number;
  warmupMonths: number;
}

export interface SimulationHealthThresholds {
  targetUnemploymentMin: number;
  targetUnemploymentMax: number;
  acceptableUnemploymentMin: number;
  acceptableUnemploymentMax: number;
  hardUnemploymentMax: number;
  minTargetPassFraction: number;
  maxAcceptableOutliers: number;
  maxHardLimitViolations: number;
  minActiveFirms: number;
}

export interface SeedChecks {
  inTargetBand: boolean;
  inAcceptableBand: boolean;
  hardUnemploymentViolation: boolean;
  activeFirmsViolation: boolean;
  annualGdpViolation: boolean;
}

export interface SeedHealthResult {
  seed: number;
  status: SeedStatus;
  unemploymentRate: number;
  unemploymentRateU3: number;
  unemploymentRateU6: number;
  activeFirms: number;
  annualGdp: number;
  firmsInDistress: number;
  bankingStressedCount: number;
  bankingInsolventCount: number;
  totalForeclosures: number;
  fedCrisisMode: boolean;
  checks: SeedChecks;
}

export interface GateStatus {
  id: 'target-pass-fraction' | 'acceptable-outliers' | 'hard-limit-violations';
  label: string;
  passed: boolean;
  actual: number;
  required: number;
  detail: string;
}

export interface SimulationHealthSummary {
  avgUnemployment: number;
  minUnemployment: number;
  maxUnemployment: number;
  avgActiveFirms: number;
  avgU3Unemployment: number;
  avgU6Unemployment: number;
  avgFirmsInDistress: number;
  avgBankingStressedCount: number;
  avgBankingInsolventCount: number;
  avgTotalForeclosures: number;
  fedCrisisSeedCount: number;
}

export interface SimulationHealthReport {
  runTier: RunTier;
  config: RunTierConfig;
  thresholds: SimulationHealthThresholds;
  generatedAt: string;
  seedResults: SeedHealthResult[];
  counts: Record<SeedStatus, number>;
  targetPassCount: number;
  acceptablePassCount: number;
  hardViolationCount: number;
  gates: GateStatus[];
  overallPass: boolean;
  summary: SimulationHealthSummary;
}

export const DEFAULT_HEALTH_THRESHOLDS: SimulationHealthThresholds = {
  targetUnemploymentMin: 0.04,
  targetUnemploymentMax: 0.08,
  acceptableUnemploymentMin: 0.03,
  acceptableUnemploymentMax: 0.15,
  hardUnemploymentMax: 0.25,
  minTargetPassFraction: 0.8,
  maxAcceptableOutliers: 1,
  maxHardLimitViolations: 0,
  minActiveFirms: 1,
};

export function scaleFirmsForHouseholds(nHouseholds: number): number {
  return Math.max(1, Math.round((nHouseholds * FIRM_SCALE_BASE_FIRMS) / FIRM_SCALE_BASE_HOUSEHOLDS));
}

const QUICK_SMOKE_HOUSEHOLDS = 1000;

export const RUN_TIER_CONFIGS: Record<RunTier, RunTierConfig> = {
  'quick-smoke': {
    tier: 'quick-smoke',
    label: 'Quick smoke',
    description: 'Fast code-health check with directional dynamics only.',
    nHouseholds: QUICK_SMOKE_HOUSEHOLDS,
    nFirms: scaleFirmsForHouseholds(QUICK_SMOKE_HOUSEHOLDS),
    seeds: [42],
    periods: HEALTH_STEPS,
    warmupMonths: HEALTH_WARMUP_MONTHS,
  },
  'scale-smoke': {
    tier: 'scale-smoke',
    label: 'Scale smoke',
    description: 'Single-seed realism-scale check at 20k households / 920 firms.',
    nHouseholds: 20_000,
    nFirms: 920,
    seeds: [42],
    periods: HEALTH_STEPS,
    warmupMonths: HEALTH_WARMUP_MONTHS,
  },
  'real-batch': {
    tier: 'real-batch',
    label: 'Real batch',
    description: '20-seed realism-scale gate run (20k households / 920 firms).',
    nHouseholds: 20_000,
    nFirms: 920,
    seeds: [...DEFAULT_REAL_BATCH_SEEDS],
    periods: HEALTH_STEPS,
    warmupMonths: HEALTH_WARMUP_MONTHS,
  },
};

export function getRunTierConfig(tier: RunTier): RunTierConfig {
  const config = RUN_TIER_CONFIGS[tier];
  return {
    ...config,
    seeds: [...config.seeds],
  };
}

function average(values: number[]): number {
  if (values.length === 0) {
    return 0;
  }
  return values.reduce((sum, value) => sum + value, 0) / values.length;
}

function clampToFinalStep(step: StepMetrics): StepMetrics {
  return step;
}

export function evaluateSeedHealth(
  seed: number,
  finalStepRaw: StepMetrics,
  thresholds: SimulationHealthThresholds = DEFAULT_HEALTH_THRESHOLDS
): SeedHealthResult {
  const finalStep = clampToFinalStep(finalStepRaw);
  const unemploymentRate = finalStep.unemployment_rate ?? 0;
  const unemploymentRateU3 = finalStep.unemployment_rate_u3 ?? unemploymentRate;
  const unemploymentRateU6 = finalStep.unemployment_rate_u6 ?? unemploymentRate;
  const activeFirms = finalStep.active_firm_count ?? 0;
  const annualGdp = (finalStep.gdp ?? 0) * 12;

  const inTargetBand =
    unemploymentRate >= thresholds.targetUnemploymentMin &&
    unemploymentRate <= thresholds.targetUnemploymentMax;
  const inAcceptableBand =
    unemploymentRate >= thresholds.acceptableUnemploymentMin &&
    unemploymentRate <= thresholds.acceptableUnemploymentMax;
  const hardUnemploymentViolation = unemploymentRate > thresholds.hardUnemploymentMax;
  const activeFirmsViolation = activeFirms < thresholds.minActiveFirms;
  const annualGdpViolation = annualGdp <= 0;
  const anyHardViolation = hardUnemploymentViolation || activeFirmsViolation || annualGdpViolation;

  const status: SeedStatus = anyHardViolation
    ? 'HARD_FAIL'
    : inTargetBand
      ? 'TARGET'
      : inAcceptableBand
        ? 'ACCEPTABLE'
        : 'OUTLIER';

  return {
    seed,
    status,
    unemploymentRate,
    unemploymentRateU3,
    unemploymentRateU6,
    activeFirms,
    annualGdp,
    firmsInDistress: finalStep.firms_in_distress ?? 0,
    bankingStressedCount: finalStep.banking_stressed_count ?? 0,
    bankingInsolventCount: finalStep.banking_insolvent_count ?? 0,
    totalForeclosures: finalStep.total_foreclosures ?? 0,
    fedCrisisMode: Boolean(finalStep.fed_is_crisis_mode),
    checks: {
      inTargetBand,
      inAcceptableBand,
      hardUnemploymentViolation,
      activeFirmsViolation,
      annualGdpViolation,
    },
  };
}

export function buildSimulationHealthReport(
  runTier: RunTier,
  config: RunTierConfig,
  seedResults: SeedHealthResult[],
  thresholds: SimulationHealthThresholds = DEFAULT_HEALTH_THRESHOLDS
): SimulationHealthReport {
  const counts: Record<SeedStatus, number> = {
    TARGET: 0,
    ACCEPTABLE: 0,
    OUTLIER: 0,
    HARD_FAIL: 0,
  };

  for (const result of seedResults) {
    counts[result.status] += 1;
  }

  const totalSeeds = seedResults.length;
  const targetPassCount = seedResults.filter((result) => result.checks.inTargetBand).length;
  const acceptablePassCount = seedResults.filter((result) => result.checks.inAcceptableBand).length;
  const hardViolationCount = seedResults.filter(
    (result) =>
      result.checks.hardUnemploymentViolation ||
      result.checks.activeFirmsViolation ||
      result.checks.annualGdpViolation
  ).length;

  const requiredTargetPass = Math.min(
    totalSeeds,
    Math.max(1, Math.floor(thresholds.minTargetPassFraction * totalSeeds))
  );

  const targetPassFraction = totalSeeds > 0 ? targetPassCount / totalSeeds : 0;
  const acceptableOutliers = totalSeeds - acceptablePassCount;

  const gates: GateStatus[] = [
    {
      id: 'target-pass-fraction',
      label: 'Target pass fraction',
      passed: targetPassCount >= requiredTargetPass,
      actual: targetPassCount,
      required: requiredTargetPass,
      detail: `${(targetPassFraction * 100).toFixed(1)}% in target band`,
    },
    {
      id: 'acceptable-outliers',
      label: 'Acceptable outliers',
      passed: acceptableOutliers <= thresholds.maxAcceptableOutliers,
      actual: acceptableOutliers,
      required: thresholds.maxAcceptableOutliers,
      detail: `${acceptablePassCount}/${totalSeeds} within acceptable band`,
    },
    {
      id: 'hard-limit-violations',
      label: 'Hard-limit violations',
      passed: hardViolationCount <= thresholds.maxHardLimitViolations,
      actual: hardViolationCount,
      required: thresholds.maxHardLimitViolations,
      detail: 'Must be zero structural hard failures',
    },
  ];

  const summary: SimulationHealthSummary = {
    avgUnemployment: average(seedResults.map((result) => result.unemploymentRate)),
    minUnemployment: seedResults.length
      ? Math.min(...seedResults.map((result) => result.unemploymentRate))
      : 0,
    maxUnemployment: seedResults.length
      ? Math.max(...seedResults.map((result) => result.unemploymentRate))
      : 0,
    avgActiveFirms: average(seedResults.map((result) => result.activeFirms)),
    avgU3Unemployment: average(seedResults.map((result) => result.unemploymentRateU3)),
    avgU6Unemployment: average(seedResults.map((result) => result.unemploymentRateU6)),
    avgFirmsInDistress: average(seedResults.map((result) => result.firmsInDistress)),
    avgBankingStressedCount: average(seedResults.map((result) => result.bankingStressedCount)),
    avgBankingInsolventCount: average(seedResults.map((result) => result.bankingInsolventCount)),
    avgTotalForeclosures: average(seedResults.map((result) => result.totalForeclosures)),
    fedCrisisSeedCount: seedResults.filter((result) => result.fedCrisisMode).length,
  };

  return {
    runTier,
    config,
    thresholds,
    generatedAt: new Date().toISOString(),
    seedResults: [...seedResults].sort((a, b) => {
      const statusOrder: Record<SeedStatus, number> = {
        HARD_FAIL: 0,
        OUTLIER: 1,
        ACCEPTABLE: 2,
        TARGET: 3,
      };
      if (statusOrder[a.status] !== statusOrder[b.status]) {
        return statusOrder[a.status] - statusOrder[b.status];
      }
      return b.unemploymentRate - a.unemploymentRate;
    }),
    counts,
    targetPassCount,
    acceptablePassCount,
    hardViolationCount,
    gates,
    overallPass: gates.every((gate) => gate.passed),
    summary,
  };
}
