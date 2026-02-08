# CrashLab Site Redesign — Implementation Log

**Date:** 2026-02-08  
**Build status:** ✅ Compiles successfully (Next.js 16.1.6 Turbopack)

---

## Phase 1: Navigation + Meta (Quick Wins)

### Files changed:
- `src/app/NavLinks.tsx` — Reordered nav: "Three Futures" first, renamed "Scenarios" → "Three Futures"
- `src/app/MobileMenu.tsx` — Same reorder and rename as NavLinks
- `src/app/layout.tsx`:
  - Updated `<title>` to "CrashLab — Three Futures for the AI Economy"
  - Bolder meta description: "AI will replace most knowledge workers. What happens next depends on policy..."
  - Updated OpenGraph title and description
  - Updated keywords to include "public ownership, three futures, Mission for America"
  - Footer: renamed "Scenarios" → "Three Futures", reordered links (Three Futures first)
  - Footer brand description: replaced generic copy with "CrashLab simulates what happens when AI replaces most knowledge workers. Three scenarios. Three very different outcomes."

---

## Phase 2: Homepage (Biggest Impact)

### Files changed:
- `src/app/page.tsx` — **Major rewrite**

### What changed:
- **New hero section** with centered layout, bold headline ("AI will replace most workers. What happens next?"), and three futures cards (Mad Max / Elysium / Star Trek) with gradient backgrounds and key stats
- **Primary CTA** is now "Explore the Three Futures" (was "Launch Simulator")
- **Demand spiral section** kept but tightened: badge renamed "Why This Matters" (was "The Problem"), headline changed to "The demand death spiral", added connecting sentence about policy determining outcomes
- **"Solution" section removed** — generic "Simulation before reality" cards replaced by the 3 futures cards in the hero
- **Agent-based model section kept** with minor copy edits: subheading changed to "Backed by a Serious Model", added "This isn't speculation" line
- **Partner section removed** (moved to footer/about page)
- **New CTA section**: "The future isn't written yet." with dual CTAs for Three Futures and Simulator
- Removed unused imports (Sparkles, Github, ExternalLink, Rocket, Beaker from hero section)

---

## Phase 3: Scenarios Page

### Files changed:
- `src/app/scenarios/page.tsx`

### What changed:
- **Tab labels renamed** to movie analogies:
  - "Business As Usual" → "Mad Max: Do Nothing" (short: "Mad Max")
  - "Tax and Redistribute (UBI)" → "Elysium: Tax & Redistribute" (short: "Elysium")
  - "Public Ownership Transition" → "Star Trek: Shared Ownership" (short: "Star Trek")
- **Hero section updated**: badge "Policy Laboratory" → "Three Futures", title "Three Futures for the AI Economy", new subtitle about the circular flow breaking
- **Movie analogy description boxes** added at the top of each tab:
  - BaselineTab: Mad Max analogy with red theme
  - UBITab: Elysium analogy with amber theme ("band-aid on a severed artery")
  - PublicOwnershipTab: Star Trek analogy with green theme
- **Bottom CTA updated**: "This is why we built CrashLab" → "These aren't predictions. They're simulations."
- **All existing economic arguments preserved** — UBI profit paradox, competition death spiral, tax math, public ownership mechanisms all untouched

---

## Phase 4: Simulator Page

### Files changed:
- `src/app/simulate/page.tsx`

### What changed:
- **Hero section simplified**: removed 4 scenario cards and "coming soon" note. New clean hero with "Run the Model Yourself" headline, brief description, and link to Three Futures for narrative context
- **"What the Model Tells Us" narrative section** added after all chart sections (Section 10: Sector Detail). Three scenarios with stat boxes and explanatory text:
  - Mad Max: demand spiral, 40-50% unemployment, permanent depression
  - Elysium: temporary stabilization, $6T/yr transfers, fiscal collapse by year 7-8
  - Star Trek: 4% unemployment, 25-hour work week, +40% GDP per capita
- **Simulator functionality completely untouched** — all form controls, API calls, chart components, presets, etc. remain identical
- Removed unused `Sparkles` import

---

## Phase 5: Merges + Redirects

### Files changed:
- `src/app/specification/page.tsx` — **Replaced with redirect** to `/methodology`
- `src/app/diagram/page.tsx` — **Replaced with redirect** to `/methodology`
- `src/app/explained/page.tsx` — Added "See the Three Futures →" link with description after the CrashLab callout in "Why AI makes this harder" section

---

## Phase 6: About Page

### Files changed:
- `src/app/about/page.tsx`

### What changed:
- **Hero subtitle rewritten**: "We built an economic simulator because nobody was doing the math on AI displacement."
- **Mission section completely rewritten**: heading "Our mission" → "Why CrashLab exists"
  - New story-driven copy: "We built CrashLab because nobody was doing the math"
  - Mentions the results being stark, UBI not working because profits collapse
  - Positions CrashLab as evidence, Mission for America as the policy framework
- **Removed mission cards** ("Simulate before reality" and "Open & Accessible") — the new prose is stronger
- Removed unused imports (`Sparkles`, `Users`)
- Partner section, get involved section, Discord callout, and action cards all kept as-is

---

## Summary of Key Decisions

1. **Kept `/scenarios` URL** — changed nav label only to "Three Futures" (less breaking than URL change)
2. **Did NOT merge specification/diagram content into methodology** — just redirected. The methodology page is already comprehensive; merging would have been scope creep.
3. **Preserved all economic arguments on scenarios page** — only additive changes (movie framing on top)
4. **Did NOT add images** — Phase 7 (images) noted in the redesign plan but not in the implementation scope
5. **All simulator functional code untouched** — only hero/narrative sections modified
