OUTER_STATUS: CONTINUE
ACTION: MODIFY_RULE
TARGET: process_labor_transitions! caregiver branch in src/econsim/step.jl — fix h.labor_status = :employed to h.labor_status = :unemployed
THEORY: Removing the caregiver-to-employed ratchet eliminates the LFPR impossible-state hard-fail and restores correct labor signals for all downstream mechanisms
INNER_LOOP_SPEC: docs/meta_loop/specs/iteration-1-MODIFY_RULE.md
METRICS_TARGETED: participation_state_impossible (primary), anchor.labor.participation, anchor.labor.unemployment_u3, anchor.fiscal.debt_to_gdp (indirect via corrected signals)
REVIEW_PANEL_RESPONSE: N/A (first iteration)
