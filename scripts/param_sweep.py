#!/usr/bin/env python3
"""
Parameter sweep for CrashLab initial conditions.

Tries one parameter change at a time, scores each run against target ranges,
and tracks the best configuration found.

Usage:
    python3 scripts/param_sweep.py [--api URL] [--seed 42] [--steps 120]
"""

import json
import sys
import time
import urllib.request
import urllib.error
from copy import deepcopy
from datetime import datetime

API_URL = sys.argv[1] if len(sys.argv) > 1 else "http://localhost:8181"
SEED = 42
STEPS = 120  # 10 years

# =============================================================================
# TARGET RANGES — what "good" looks like
# Each metric has: (min_ok, max_ok) for the AVERAGE over months 12-120
# Plus transient targets for months 1-12
# =============================================================================
TARGETS = {
    # Metric name from API → (min, max) for steady-state average (months 12+)
    "unemployment_rate":       (0.04, 0.08),    # 4-8%
    "avg_profit_margin":       (0.06, 0.14),    # 6-14%
    "inventory_months":        (2.0,  3.5),     # 2-3.5 months
    "avg_capacity_utilization": (0.70, 0.85),   # 70-85%
    "inflation":               (-0.01, 0.05),   # 0-5% (monthly)
    "consumption_rate":        (0.80, 1.00),     # 80-100%
}

# Debt/GDP uses annual GDP (special calc)
DEBT_GDP_TARGET = (0.30, 0.80)  # 30-80%

# Transient penalty: how bad are the FIRST 12 months?
TRANSIENT_TARGETS = {
    "unemployment_rate":       (0.03, 0.10),    # Allow up to 10% in transient
    "avg_profit_margin":       (0.04, 0.20),    # Wider band
    "inventory_months":        (1.5,  4.0),
}

# Bank loans: should never be zero for more than 3 consecutive months
LOANS_ZERO_MAX = 3

# =============================================================================
# BASELINE PARAMETERS (the known good defaults)
# =============================================================================
BASELINE = {
    "n_households": 1000,
    "n_firms": 100,
    "n_steps": STEPS,
    "seed": SEED,
    # Init params at their defaults:
    "initial_wealth": 100.0,
    "initial_firm_cash": 1000.0,
    "base_markup": 0.172,
    "wealth_inequality": 0.5,
    "output_buffer": 0.2,
    "init_employment_rate": 0.965,
    "init_inventory_months": 2.9,
    "init_debt_multiplier": 7.0,
    "init_loan_fraction": 0.30,
    "init_loan_months": 2.0,
    "init_retained_earnings": 1.5,
    "init_borrower_cash": 1.0,
}

# =============================================================================
# PARAMETER SEARCH SPACE
# Each param: list of values to try (including the baseline)
# =============================================================================
SEARCH_SPACE = {
    "initial_wealth":        [80, 100, 125, 150],
    "initial_firm_cash":     [500, 800, 1000, 1300, 1600],
    "base_markup":           [0.15, 0.172, 0.20, 0.25],
    "init_employment_rate":  [0.935, 0.945, 0.955, 0.965, 0.975],
    "init_inventory_months": [2.0, 2.5, 2.9, 3.2, 3.5],
    "init_debt_multiplier":  [3.0, 5.0, 7.0, 9.0],
    "init_loan_fraction":    [0.20, 0.30, 0.40, 0.50],
    "init_loan_months":      [1.0, 2.0, 4.0, 6.0, 8.0],
    "init_retained_earnings": [1.0, 1.5, 2.0, 3.0],
    "init_borrower_cash":    [0.3, 0.5, 0.7, 1.0],
    "output_buffer":         [0.1, 0.15, 0.2, 0.25, 0.3],
}


def run_sim(params):
    """Run a simulation and return the history."""
    try:
        data = json.dumps(params).encode("utf-8")
        req = urllib.request.Request(
            f"{API_URL}/api/simulate",
            data=data,
            headers={"Content-Type": "application/json"},
            method="POST",
        )
        with urllib.request.urlopen(req, timeout=300) as resp:
            return json.loads(resp.read())["history"]
    except Exception as e:
        print(f"  ERROR: {e}")
        return None


def score_run(history):
    """Score a simulation run. Lower is better. 0 = perfect."""
    if not history or len(history) < 24:
        return float("inf"), {}

    total_penalty = 0.0
    details = {}

    # Steady-state scoring (months 12+)
    steady = history[12:]
    for metric, (lo, hi) in TARGETS.items():
        values = [s[metric] for s in steady if metric in s]
        if not values:
            continue
        avg = sum(values) / len(values)
        if avg < lo:
            penalty = ((lo - avg) / max(lo, 0.01)) ** 2 * 100
        elif avg > hi:
            penalty = ((avg - hi) / max(hi, 0.01)) ** 2 * 100
        else:
            penalty = 0
        total_penalty += penalty
        details[f"{metric}_avg"] = round(avg, 4)
        details[f"{metric}_penalty"] = round(penalty, 2)

    # Debt/GDP (special calculation)
    debt_gdp_values = []
    for s in steady:
        annual_gdp = s["gdp"] * 12
        if annual_gdp > 0:
            debt_gdp_values.append(s["government_debt"] / annual_gdp)
    if debt_gdp_values:
        avg_dg = sum(debt_gdp_values) / len(debt_gdp_values)
        lo, hi = DEBT_GDP_TARGET
        if avg_dg < lo:
            penalty = ((lo - avg_dg) / lo) ** 2 * 100
        elif avg_dg > hi:
            penalty = ((avg_dg - hi) / hi) ** 2 * 100
        else:
            penalty = 0
        total_penalty += penalty
        details["debt_gdp_avg"] = round(avg_dg, 4)
        details["debt_gdp_penalty"] = round(penalty, 2)

    # Transient scoring (months 1-12) — lower weight
    transient = history[:12]
    for metric, (lo, hi) in TRANSIENT_TARGETS.items():
        values = [s[metric] for s in transient if metric in s]
        if not values:
            continue
        avg = sum(values) / len(values)
        if avg < lo:
            penalty = ((lo - avg) / max(lo, 0.01)) ** 2 * 50  # Half weight
        elif avg > hi:
            penalty = ((avg - hi) / max(hi, 0.01)) ** 2 * 50
        else:
            penalty = 0
        total_penalty += penalty
        details[f"transient_{metric}_avg"] = round(avg, 4)

    # Loans-zero penalty
    consecutive_zero = 0
    max_zero_streak = 0
    for s in history:
        if s.get("bank_loans", 0) < 1:
            consecutive_zero += 1
            max_zero_streak = max(max_zero_streak, consecutive_zero)
        else:
            consecutive_zero = 0
    if max_zero_streak > LOANS_ZERO_MAX:
        penalty = (max_zero_streak - LOANS_ZERO_MAX) * 5
        total_penalty += penalty
    details["loans_zero_streak"] = max_zero_streak
    
    # Stability penalty: high variance in unemployment is bad
    unemp_values = [s["unemployment_rate"] for s in steady]
    if unemp_values:
        unemp_std = (sum((v - sum(unemp_values)/len(unemp_values))**2 for v in unemp_values) / len(unemp_values)) ** 0.5
        if unemp_std > 0.03:  # More than 3pp std dev
            penalty = (unemp_std - 0.03) * 100
            total_penalty += penalty
        details["unemployment_std"] = round(unemp_std, 4)

    return round(total_penalty, 2), details


def print_summary(params_changed, score, details):
    """Print a readable summary of a run."""
    key_metrics = [
        ("unemployment_rate_avg", "Unemp"),
        ("avg_profit_margin_avg", "Profit"),
        ("inventory_months_avg", "Inv Mo"),
        ("debt_gdp_avg", "Debt/GDP"),
        ("loans_zero_streak", "Loans→0"),
        ("unemployment_std", "Unemp σ"),
    ]
    parts = []
    for key, label in key_metrics:
        v = details.get(key)
        if v is not None:
            if "rate" in key or "margin" in key or "gdp" in key:
                parts.append(f"{label}={v*100:.1f}%")
            else:
                parts.append(f"{label}={v}")
    print(f"  Score: {score:8.2f} | {' | '.join(parts)}")


def main():
    print(f"=" * 80)
    print(f"CrashLab Parameter Sweep — {datetime.now().strftime('%Y-%m-%d %H:%M')}")
    print(f"API: {API_URL} | Seed: {SEED} | Steps: {STEPS}")
    print(f"=" * 80)

    # Run baseline first
    print(f"\n🎯 BASELINE RUN")
    history = run_sim(BASELINE)
    if not history:
        print("FATAL: Baseline sim failed!")
        sys.exit(1)
    baseline_score, baseline_details = score_run(history)
    print_summary("baseline", baseline_score, baseline_details)

    best_params = deepcopy(BASELINE)
    best_score = baseline_score
    best_details = baseline_details

    results_log = [{
        "param": "BASELINE",
        "value": None,
        "score": baseline_score,
        "details": baseline_details,
    }]

    # Sweep one parameter at a time
    for param, values in SEARCH_SPACE.items():
        print(f"\n📊 Sweeping {param} ({len(values)} values)")
        print(f"   Current best value: {best_params[param]}")

        param_best_score = float("inf")
        param_best_value = best_params[param]

        for value in values:
            if value == best_params[param]:
                # Skip — we already know this score
                continue

            test_params = deepcopy(best_params)
            test_params[param] = value

            print(f"   {param}={value}: ", end="", flush=True)
            history = run_sim(test_params)
            if not history:
                print("FAILED")
                continue

            score, details = score_run(history)
            print(f"score={score:.2f}", end="")

            results_log.append({
                "param": param,
                "value": value,
                "score": score,
                "details": details,
            })

            if score < best_score:
                print(f" ✅ NEW BEST (was {best_score:.2f})")
                best_score = score
                best_params[param] = value
                best_details = details
                param_best_score = score
                param_best_value = value
            else:
                print(f" (best still {best_score:.2f})")

        print(f"   → Best {param}={param_best_value}")

    # Final summary
    print(f"\n{'=' * 80}")
    print(f"🏆 BEST CONFIGURATION FOUND")
    print(f"{'=' * 80}")
    print(f"Score: {best_score:.2f} (baseline was {baseline_score:.2f})")
    print(f"\nParameters (only non-default shown):")
    for k, v in best_params.items():
        if k in ["n_households", "n_firms", "n_steps", "seed"]:
            continue
        default = BASELINE[k]
        marker = " ← CHANGED" if v != default else ""
        print(f"  {k}: {v}{marker}")

    print(f"\nKey metrics:")
    print_summary("BEST", best_score, best_details)

    # Save results
    output = {
        "timestamp": datetime.now().isoformat(),
        "baseline_score": baseline_score,
        "best_score": best_score,
        "best_params": best_params,
        "best_details": best_details,
        "all_runs": results_log,
    }
    outfile = f"scripts/sweep_results_{datetime.now().strftime('%Y%m%d_%H%M')}.json"
    with open(outfile, "w") as f:
        json.dump(output, f, indent=2)
    print(f"\nResults saved to: {outfile}")


if __name__ == "__main__":
    main()
