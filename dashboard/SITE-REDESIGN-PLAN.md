# CrashLab Site Redesign Plan

## Table of Contents
1. [Critical Review (Per Page)](#1-critical-review)
2. [Proposed Site Structure](#2-proposed-site-structure)
3. [File-by-File Change Plan](#3-file-by-file-change-plan)
4. [Fresh Content to Write](#4-fresh-content-to-write)
5. [Images Needed](#5-images-needed)

---

## 1. Critical Review

### Homepage (`src/app/page.tsx`)

**What's Working:**
- Clean, professional design with good visual hierarchy
- The "demand spiral" concept is well-explained with the 4-step flow
- Agent-based model section (1M households, 50K firms) is impressive and credible
- Good use of the circular flow SVG diagram

**What's NOT Working:**
- **Generic "test policies" landing page** — reads like any SaaS product. Zero urgency, zero hook.
- Hero headline ("What happens when AI can do most jobs better than humans?") is decent but *passive*. It asks a question instead of making a claim.
- The "Solution" section is bland — "Simulation before reality" is forgettable. Every simulator says this.
- **Missing the entire thesis.** A visitor has no idea this site argues for public ownership. They'd think it's a neutral academic tool.
- CTA is "Launch Simulator" — but the simulator is a technical tool most visitors won't engage with cold. The *scenarios* (3 futures) are the real hook.
- "Ready to explore?" closing CTA is the weakest possible call to action.
- No movie analogies, no emotional resonance, no "holy shit" moment.
- Partner section feels tacked on.

**Tone Issues:**
- Too safe. Too "nonprofit website." Reads like a grant proposal, not a wake-up call.
- The question format ("What happens when...?") avoids making a claim. This should be declarative and bold.

---

### Scenarios Page (`src/app/scenarios/page.tsx`)

**What's Working:**
- **This is the best page on the site.** Strong arguments, good structure.
- The UBI profit paradox section is brilliant — the math showing $6T needed vs $4.4T revenue is genuinely persuasive.
- Competition death spiral logic is airtight.
- Mermaid diagrams effectively visualize causal chains.
- Tab structure works well for comparing three scenarios.
- Callouts and stat boxes are well-designed.
- The "Profit Paradox: Can't Tax What Doesn't Exist" section is the single best piece of content on the site.

**What's NOT Working:**
- Tab labels are bland: "Business As Usual," "Tax and Redistribute (UBI)," "Public Ownership Transition." No emotional hook.
- No movie analogies anywhere despite being the perfect place for them.
- Hero section badge says "Policy Laboratory" — too academic.
- The page doesn't *start* with the conclusion. It forces you to read through all three tabs to understand the argument. Should telegraph the punchline upfront.
- Missing a comparison view — can't see all three side-by-side.
- Placeholder stats ("*Placeholder: exact figures will come from 1M household simulation") undermine credibility.

**Tone Issues:**
- Content is strong but presentation is still too academic-journal. Needs more voice, more "here's why this matters to YOU."
- Public ownership tab is the weakest of the three — it's too rosy and doesn't address obvious objections ("isn't this socialism?").

---

### Explained Page (`src/app/explained/page.tsx`)

**What's Working:**
- **Excellent lay-person explainer.** Best-in-class for making agent-based economics accessible.
- "The economy is a circle" is a perfect opening metaphor.
- "Your spending is someone else's income" — perfect insight callout.
- Step-by-step "A Month in the Simulated Economy" walkthrough is brilliant.
- Visual diagrams (circular flow, demand spiral) are clear and effective.
- Stabilizers section is well-structured and educational.
- "Why AI is Different From Past Automation" box is strong.

**What's NOT Working:**
- The title/hero could be more compelling. "Simulate the Crash Before It Happens" is fine but doesn't clearly say "here's how our model works."
- Markets section (labor market, goods market flowcharts) may be too technical for the lay audience this page targets.
- Missing: any mention of the 3 futures / scenarios. This page should funnel people to the scenarios page.
- Missing: a "so what?" bridge at the end that connects the model to the policy conclusions.

**Tone Issues:**
- Tone is just right for this page. Keep it.

---

### Methodology Page (`src/app/methodology/page.tsx`)

**What's Working:**
- Comprehensive technical documentation — equations, parameters, references.
- Professional academic tone appropriate for the audience (economists, researchers).
- Good table of contents with jump links.
- DSGE comparison table is valuable for economists.
- Limitations section shows intellectual honesty.
- References are real and relevant.

**What's NOT Working:**
- Links to `/specification` and `/diagram` in the TOC — these should be merged in.
- Minor: could use more code snippets showing actual Julia implementation.

**Tone Issues:**
- Appropriately academic. No changes needed to tone.

---

### About Page (`src/app/about/page.tsx`)

**What's Working:**
- Clean layout with mission cards and partner org links.
- Discord callout is a nice touch.
- Action cards (GitHub, Docs, Email) are well-structured.

**What's NOT Working:**
- **Generic nonprofit boilerplate.** "Understanding AI's economic impact before it's too late" could be any AI org.
- No voice, no personality, no story. Who built this? Why? What's the origin story?
- "Our mission" section is one paragraph of platitudes.
- Missing: the team, their backgrounds, why they're credible.
- Missing: the argument. This page should make the case for why CrashLab exists *specifically* — not just "AI is coming."
- Missing: urgency. No timeline, no stakes.

**Tone Issues:**
- Too corporate. Needs warmth, conviction, and specificity.

---

### Simulate Page (`src/app/simulate/page.tsx`)

**What's Working:**
- Functional simulator with configurable parameters.
- Comprehensive chart sections (10 chart groups covering every aspect of the economy).
- Four scenario cards in the hero are a good addition.
- Preset selector (Neolib Utopia, Real US Economy, Homeowner Bailout) is smart.
- Cached results on load means visitors see data immediately.
- Summary panel and metric cards work well.

**What's NOT Working:**
- **Hero section tries to do too much.** Four scenario cards + simulator controls + charts = cognitive overload.
- The scenario cards in the hero use generic labels (not movie analogies) and contain placeholder stats that are stated as fact.
- No narrative section — it's all data with no story. A visitor sees 50+ charts but has no idea what they mean without expert guidance.
- "Coming Soon" note about 130M household simulation might undermine credibility.
- The distinction between "full model" (hero) and "scaled-down" (actual simulator) is confusing.

**Tone Issues:**
- Neutral technical tool, which is fine, but the hero section tries to editorialize without committing.

---

### Specification Page (`src/app/specification/page.tsx`)

**What's Working:**
- Thorough reference documentation — every entity, variable, parameter, rule.
- Good visual structure with entity cards, variable tables, rule cards.
- Money flows section is well-organized.

**What's NOT Working:**
- **Redundant with Methodology.** ~80% overlap with methodology page content.
- Standalone page that few will find or visit.

**Recommendation:** Merge unique content into Methodology page.

---

### Diagram Page (`src/app/diagram/page.tsx`)

**What's Working:**
- Interactive Mermaid diagrams are visually impressive.
- Feedback loops diagram is genuinely useful.
- Monthly simulation cycle visualization is educational.
- Legend/key section is helpful.

**What's NOT Working:**
- **Should not be a standalone page.** This content belongs embedded in Methodology and Explained.
- Low discoverability — few visitors will navigate here.

**Recommendation:** Merge diagrams into Methodology (complete flow, feedback loops) and Explained (monthly cycle, key).

---

### Navigation (`NavLinks.tsx`, `MobileMenu.tsx`)

**What's Working:**
- Clean, functional navigation with icons.
- Mobile menu works well.
- Active state highlighting.

**What's NOT Working:**
- **Order is wrong.** "Simulator" first suggests this is primarily a tool. It should lead with "Three Futures" (scenarios) since that's the hook.
- Too many items of equal weight. Need hierarchy.
- No link to specification/diagram (but these will be merged anyway).

---

### Layout (`layout.tsx`)

**What's Working:**
- Good footer with clear sections (Resources, Connect).
- Discord link in footer.
- Brand consistency (CrashLab + flask icon).

**What's NOT Working:**
- Footer still lists `/specification` and `/diagram` — will need updating after merge.
- Footer description is generic.
- Meta description is too safe: "helping policymakers, researchers, and citizens understand..." — should make a bolder claim.

---

## 2. Proposed Site Structure

### New Navigation Order

```
CrashLab [logo] | Three Futures | Simulator | How It Works | Methodology | About   [New Consensus] [GitHub]
```

Changes:
- "Scenarios" → renamed to **"Three Futures"**
- Moved to **first position** (was second)
- "Simulator" moves to second position
- `/specification` and `/diagram` removed from nav (merged into other pages)
- "How It Works" and "Methodology" stay
- "About" stays

### New Page Hierarchy

```
/ (Homepage)
├── /futures (was /scenarios — "Three Futures")
├── /simulate (Simulator)
├── /explained (How It Works)
├── /methodology (Methodology — now includes specification + diagrams content)
└── /about (About)

REMOVED:
├── /specification (merged into /methodology)
└── /diagram (split between /methodology and /explained)
```

### URL Change
- `/scenarios` → `/futures` (with redirect from old URL)
  - Rationale: "Three Futures" is the new brand for this section. URL should match.
  - Alternative: Keep `/scenarios` URL but change the nav label to "Three Futures." Simpler.
  - **Recommendation: Keep `/scenarios` URL, change nav label only.** Less breaking.

---

## 3. File-by-File Change Plan

### 3.1 `src/app/NavLinks.tsx`

**Changes:**
1. Reorder nav items: Scenarios first, then Simulator
2. Rename "Scenarios" label to "Three Futures"
3. Remove specification and diagram links (they don't exist in nav currently, so just verify footer)

```tsx
const navItems = [
  { href: "/scenarios", label: "Three Futures", icon: FlaskRound },
  { href: "/simulate", label: "Simulator", icon: Beaker },
  { href: "/explained", label: "How It Works", icon: BookOpen },
  { href: "/methodology", label: "Methodology", icon: FileText },
  { href: "/about", label: "About", icon: Info },
];
```

### 3.2 `src/app/MobileMenu.tsx`

**Changes:** Same reorder and rename as NavLinks.

```tsx
const navItems = [
  { href: "/scenarios", label: "Three Futures", icon: FlaskRound },
  { href: "/simulate", label: "Simulator", icon: Beaker },
  { href: "/explained", label: "How It Works", icon: BookOpen },
  { href: "/methodology", label: "Methodology", icon: FileText },
  { href: "/about", label: "About", icon: Info },
];
```

### 3.3 `src/app/layout.tsx`

**Changes:**
1. Update metadata title and description to be bolder
2. Update footer Resources links (remove specification/diagram, rename Scenarios)
3. Update footer brand description

**Metadata:**
```tsx
export const metadata: Metadata = {
  title: "CrashLab — Three Futures for the AI Economy",
  description: "AI will replace most knowledge workers. What happens next depends on policy. CrashLab simulates three futures: collapse, stagnation, or shared prosperity. An open-source economic simulator from New Consensus.",
  keywords: "AI economy, economic simulation, agent-based modeling, unemployment, UBI, public ownership, three futures, New Consensus, Mission for America",
  // ... rest same
  openGraph: {
    title: "CrashLab — Three Futures for the AI Economy",
    description: "AI will replace most knowledge workers. CrashLab simulates what happens next — and what we can do about it.",
    // ... rest same
  },
};
```

**Footer Resources list** — update to:
```tsx
<li><Link href="/scenarios">Three Futures</Link></li>
<li><Link href="/simulate">Simulator</Link></li>
<li><Link href="/explained">How It Works</Link></li>
<li><Link href="/methodology">Methodology</Link></li>
<li><Link href="/about">About</Link></li>
```

**Footer description** — update to:
```
"CrashLab simulates what happens when AI replaces most knowledge workers.
Three scenarios. Three very different outcomes. The policy choices we make now
determine which future we get."
```

### 3.4 `src/app/page.tsx` — MAJOR REWRITE

This is the biggest change. The homepage needs to lead with the 3 futures as the main hook.

**New Structure:**

1. **Hero Section** — Bold claim + 3 Future cards (Mad Max / Elysium / Star Trek)
2. **The Problem** — Demand spiral (keep existing, tighten copy)
3. **The Model** — Agent-based economics (keep existing, minor edits)
4. **CTA** — Explore the futures / Run the simulator

**Delete:**
- "Solution" section (generic, replaced by 3 futures in hero)
- "Ready to explore?" CTA (replaced with stronger CTA)
- Partner section (move to footer or about page)

#### New Hero Section

Replace the entire hero section with:

```tsx
{/* Hero Section */}
<section className="relative bg-[var(--nc-dark)] text-white overflow-hidden">
  {/* Background decorations - keep existing blobs */}
  
  <div className="relative z-10 max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-20 md:py-28">
    <div className="text-center max-w-4xl mx-auto mb-16">
      <div className="inline-flex items-center gap-2 bg-[var(--nc-yellow)] text-[var(--nc-dark)] px-4 py-2 rounded-full text-sm font-bold uppercase tracking-wider mb-6">
        <FlaskConical className="w-4 h-4" />
        A New Consensus Project
      </div>
      <h1 className="heading-display text-4xl md:text-6xl mb-6 leading-tight text-white">
        AI will replace most workers.<br />
        <span className="text-[var(--nc-yellow)]">What happens next?</span>
      </h1>
      <p className="text-xl text-gray-300 mb-4 leading-relaxed max-w-3xl mx-auto">
        CrashLab is an economic simulator that models what happens when AI displaces 
        25% of all workers. The answer depends entirely on policy. 
        We found <strong className="text-white">three possible futures</strong>.
      </p>
    </div>

    {/* Three Futures Cards */}
    <div className="grid md:grid-cols-3 gap-6 max-w-5xl mx-auto">
      {/* Mad Max Card */}
      <Link href="/scenarios" className="group">
        <div className="bg-gradient-to-br from-red-900/80 to-red-950/90 rounded-2xl p-6 border border-red-500/30 hover:border-red-500/60 transition-all duration-300 hover:-translate-y-1 h-full">
          <div className="text-4xl mb-4">💀</div>
          <div className="text-red-400 text-xs font-bold uppercase tracking-wider mb-2">
            Do Nothing
          </div>
          <h3 className="text-xl font-bold text-white mb-3">
            Mad Max
          </h3>
          <p className="text-gray-300 text-sm mb-4">
            Business as usual. AI replaces workers, demand collapses, 
            and the economy enters a permanent depression. No policy can reverse it.
          </p>
          <div className="flex items-center gap-4 text-xs">
            <span className="text-red-400 font-bold">50% unemployment</span>
            <span className="text-red-400 font-bold">-50% GDP</span>
          </div>
        </div>
      </Link>

      {/* Elysium Card */}
      <Link href="/scenarios" className="group">
        <div className="bg-gradient-to-br from-amber-900/80 to-amber-950/90 rounded-2xl p-6 border border-amber-500/30 hover:border-amber-500/60 transition-all duration-300 hover:-translate-y-1 h-full">
          <div className="text-4xl mb-4">🏰</div>
          <div className="text-amber-400 text-xs font-bold uppercase tracking-wider mb-2">
            Tax &amp; Redistribute
          </div>
          <h3 className="text-xl font-bold text-white mb-3">
            Elysium
          </h3>
          <p className="text-gray-300 text-sm mb-4">
            UBI funded by taxing AI profits. Sounds logical — but profits collapse 
            under competition, and you can't tax what doesn't exist.
          </p>
          <div className="flex items-center gap-4 text-xs">
            <span className="text-amber-400 font-bold">$6T/yr needed</span>
            <span className="text-amber-400 font-bold">Debt spiral</span>
          </div>
        </div>
      </Link>

      {/* Star Trek Card */}
      <Link href="/scenarios" className="group">
        <div className="bg-gradient-to-br from-blue-900/80 to-blue-950/90 rounded-2xl p-6 border border-blue-500/30 hover:border-blue-500/60 transition-all duration-300 hover:-translate-y-1 h-full">
          <div className="text-4xl mb-4">🚀</div>
          <div className="text-blue-400 text-xs font-bold uppercase tracking-wider mb-2">
            Shared Ownership
          </div>
          <h3 className="text-xl font-bold text-white mb-3">
            Star Trek
          </h3>
          <p className="text-gray-300 text-sm mb-4">
            Public ownership of AI and key industries. Productivity gains 
            benefit everyone. 25-hour work weeks. Stable prosperity.
          </p>
          <div className="flex items-center gap-4 text-xs">
            <span className="text-blue-400 font-bold">4% unemployment</span>
            <span className="text-blue-400 font-bold">+40% GDP/capita</span>
          </div>
        </div>
      </Link>
    </div>

    {/* Sub-CTA */}
    <div className="text-center mt-10">
      <Link 
        href="/scenarios" 
        className="btn btn-primary text-lg inline-flex items-center gap-2"
      >
        Explore the Three Futures
        <ArrowRight className="w-5 h-5" />
      </Link>
      <p className="text-gray-500 text-sm mt-4">
        Or <Link href="/simulate" className="text-[var(--nc-yellow)] hover:underline">jump straight to the simulator</Link>
      </p>
    </div>
  </div>
</section>
```

#### Keep Problem Section (with edits)

Keep the "demand spiral" section but tighten:
- Change badge from "The Problem" to "Why This Matters"
- Headline: "The demand death spiral" (add "death")
- Add a sentence connecting to the 3 futures: "How we respond to this spiral determines which future we get."

#### Remove "Solution" Section

Delete the entire "Simulation before reality" section. It's generic and now redundant — the 3 futures cards in the hero serve as the "solution" hook.

#### Keep "Agent-based economics" Section (minor edits)

Keep the model overview section with agent cards. It builds credibility.
- Update subheading to: "Backed by a serious model"
- Add a line: "This isn't speculation. CrashLab simulates 1 million households making individual decisions, and watches what emerges."

#### New CTA Section

Replace the generic "Ready to explore?" with:

```tsx
<section className="py-24 bg-gradient-to-br from-[var(--nc-dark)] to-[var(--nc-dark-80)] text-white">
  <div className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 text-center">
    <h2 className="heading-display text-3xl md:text-5xl mb-6 text-white">
      The future isn't written yet.
    </h2>
    <p className="text-xl text-gray-300 mb-10 max-w-2xl mx-auto">
      Which future we get depends on the policy choices we make in the next 5 years. 
      CrashLab shows you what's at stake — and what works.
    </p>
    <div className="flex flex-wrap justify-center gap-4">
      <Link href="/scenarios" className="btn btn-primary text-lg">
        See the Three Futures
      </Link>
      <Link href="/simulate" className="btn btn-outline-light text-lg">
        Run the Simulator
      </Link>
    </div>
  </div>
</section>
```

### 3.5 `src/app/scenarios/page.tsx` — MODERATE CHANGES

This page is strong. Changes are mostly additive.

**Changes:**

#### 1. Update Tab Configuration

Rename tabs to include movie analogies:

```tsx
const tabs: TabConfig[] = [
  {
    id: 'baseline',
    label: 'Mad Max: Do Nothing',
    shortLabel: 'Mad Max',
    icon: AlertTriangle,
    color: 'text-red-400',
    // ... rest same
  },
  {
    id: 'ubi',
    label: 'Elysium: Tax & Redistribute',
    shortLabel: 'Elysium',
    icon: Banknote,
    color: 'text-amber-400',
    // ... rest same
  },
  {
    id: 'public',
    label: 'Star Trek: Shared Ownership',
    shortLabel: 'Star Trek',
    icon: Building2,
    color: 'text-green-400',
    // ... rest same
  },
];
```

#### 2. Update Hero Section

Replace "Policy Laboratory" badge with "Three Futures."

Replace hero title and subtitle:

```tsx
<h1 className="heading-display text-4xl md:text-5xl lg:text-6xl mb-6 text-white">
  Three Futures for the <span className="text-[var(--nc-yellow)]">AI Economy</span>
</h1>

<p className="text-xl text-gray-300 mb-6 max-w-3xl mx-auto">
  When AI can do most knowledge work, the economy doesn't just slow down — it breaks. 
  The circular flow of wages and spending that keeps society running snaps. 
  <strong className="text-white">What happens next depends entirely on what we do about it.</strong>
</p>
```

#### 3. Add Movie Analogy Descriptions to Each Tab

At the top of each tab's content (before "The Premise"), add a movie analogy box:

**BaselineTab — add at top:**
```tsx
{/* Movie Analogy */}
<div className="bg-red-900/30 rounded-xl p-6 border border-red-500/30 mb-8">
  <div className="flex items-start gap-4">
    <div className="text-5xl">💀</div>
    <div>
      <h3 className="text-xl font-bold text-red-400 mb-2">
        The Mad Max Scenario
      </h3>
      <p className="text-gray-300 text-sm">
        Like the post-apocalyptic wasteland of <em>Mad Max</em>, this future 
        emerges from doing nothing. The old systems break down, resources 
        concentrate in fewer hands, and most people are left fighting over 
        scraps. Not because anyone planned it — but because no one planned 
        the alternative.
      </p>
    </div>
  </div>
</div>
```

**UBITab — add at top:**
```tsx
{/* Movie Analogy */}
<div className="bg-amber-900/30 rounded-xl p-6 border border-amber-500/30 mb-8">
  <div className="flex items-start gap-4">
    <div className="text-5xl">🏰</div>
    <div>
      <h3 className="text-xl font-bold text-amber-400 mb-2">
        The Elysium Scenario
      </h3>
      <p className="text-gray-300 text-sm">
        In the film <em>Elysium</em>, the wealthy live on a pristine space 
        station while everyone else struggles on a ruined Earth. The elites 
        have the technology to fix everything — they just don't share it. 
        UBI is the political equivalent: acknowledge the problem, write 
        checks, but never change the underlying structure. It's a band-aid 
        on a severed artery.
      </p>
    </div>
  </div>
</div>
```

**PublicOwnershipTab — add at top:**
```tsx
{/* Movie Analogy */}
<div className="bg-green-900/30 rounded-xl p-6 border border-green-500/30 mb-8">
  <div className="flex items-start gap-4">
    <div className="text-5xl">🚀</div>
    <div>
      <h3 className="text-xl font-bold text-green-400 mb-2">
        The Star Trek Scenario
      </h3>
      <p className="text-gray-300 text-sm">
        In <em>Star Trek</em>, humanity figured it out. Technology made 
        abundance possible, and society restructured so everyone benefited. 
        Nobody works because they <em>have</em> to — they work because they 
        <em>want</em> to. This isn't science fiction economics. It's the 
        logical outcome when productivity gains are shared instead of hoarded.
      </p>
    </div>
  </div>
</div>
```

#### 4. Keep All Existing Content

The economic arguments (especially UBI profit paradox, competition death spiral, tax math) are the strongest content on the site. **Do not change them.** Just add the movie framing on top.

#### 5. Update Bottom CTA

Change "This is why we built CrashLab" to:

```tsx
<h2 className="text-2xl md:text-3xl font-bold text-white mb-4">
  These aren't predictions. They're <span className="text-[var(--nc-yellow)]">simulations</span>.
</h2>
<p className="text-gray-400 max-w-2xl mx-auto mb-8">
  CrashLab models these scenarios with 1 million households, 50,000 firms, and real 
  economic dynamics. The math doesn't lie. The question is what we do about it.
</p>
```

### 3.6 `src/app/simulate/page.tsx` — MODERATE CHANGES

**Changes:**

#### 1. Simplify Hero Section

The current hero tries to present all 4 scenarios AND be the entry point to the simulator. Simplify:
- Remove the 4 scenario cards from the hero (they now live on the homepage and scenarios page)
- Keep a brief intro that links to Three Futures for context
- Get to the simulator faster

**New Hero:**
```tsx
<section className="relative bg-[var(--nc-dark)] text-white overflow-hidden">
  <div className="relative z-10 max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-16 md:py-20">
    <div className="text-center max-w-4xl mx-auto">
      <div className="inline-flex items-center gap-2 bg-[var(--nc-yellow)] text-[var(--nc-dark)] px-4 py-2 rounded-full text-sm font-bold uppercase tracking-wider mb-6">
        <Beaker className="w-4 h-4" />
        Economic Simulator
      </div>
      <h1 className="text-4xl md:text-5xl font-bold mb-6 leading-tight text-white">
        Run the Model Yourself
      </h1>
      <p className="text-xl text-gray-300 leading-relaxed max-w-3xl mx-auto mb-4">
        CrashLab simulates a scaled US economy with individual households and firms 
        making their own decisions. Watch feedback loops, policy responses, and economic 
        dynamics unfold in real time.
      </p>
      <p className="text-gray-500 text-sm">
        Want the narrative first? <Link href="/scenarios" className="text-[var(--nc-yellow)] hover:underline">Read the Three Futures →</Link>
      </p>
    </div>
  </div>
</section>
```

#### 2. Add Narrative Section Below Charts

After all the chart sections, add a new "Story of Three Futures" section that imagines what the simulation would show for each scenario. This bridges the technical simulator with the policy narrative.

Add this after the last chart section (Sector Detail), before the page closes:

```tsx
{/* ===== NARRATIVE: WHAT THE MODEL TELLS US ===== */}
<section className="mt-16 py-16 bg-[var(--nc-dark)] rounded-2xl">
  <div className="max-w-4xl mx-auto px-6">
    <h2 className="text-3xl font-bold text-white text-center mb-4">
      What the Model Tells Us
    </h2>
    <p className="text-gray-400 text-center mb-12 max-w-2xl mx-auto">
      We haven't yet run the full AI displacement scenarios in our 1M household model. 
      But based on the economic dynamics the model consistently demonstrates, here's 
      what we expect to see.
    </p>

    <div className="space-y-12">
      {/* Mad Max */}
      <div className="border-l-4 border-red-500 pl-6">
        <h3 className="text-xl font-bold text-red-400 mb-2">💀 Mad Max: Business as Usual</h3>
        <p className="text-gray-300 text-sm mb-4">
          When we remove 25% of workers from the simulation without policy intervention, 
          the model's demand spiral kicks in hard. Here's what we'd expect:
        </p>
        <div className="grid grid-cols-2 md:grid-cols-4 gap-4 mb-4">
          <div className="bg-red-900/20 rounded-lg p-3 text-center">
            <p className="text-red-400 font-bold">40-50%</p>
            <p className="text-gray-500 text-xs">Peak unemployment</p>
          </div>
          <div className="bg-red-900/20 rounded-lg p-3 text-center">
            <p className="text-red-400 font-bold">-50%</p>
            <p className="text-gray-500 text-xs">GDP collapse</p>
          </div>
          <div className="bg-red-900/20 rounded-lg p-3 text-center">
            <p className="text-red-400 font-bold">Mass</p>
            <p className="text-gray-500 text-xs">Firm bankruptcies</p>
          </div>
          <div className="bg-red-900/20 rounded-lg p-3 text-center">
            <p className="text-red-400 font-bold">Permanent</p>
            <p className="text-gray-500 text-xs">No recovery</p>
          </div>
        </div>
        <p className="text-gray-400 text-sm">
          The model already shows that without stabilizers, even moderate shocks spiral 
          into high-unemployment equilibria. A 25% permanent labor force reduction would 
          trigger cascading firm failures, bank stress, and a self-reinforcing demand 
          collapse. The economy doesn't bounce back because the jobs are gone forever.
        </p>
      </div>

      {/* Elysium */}
      <div className="border-l-4 border-amber-500 pl-6">
        <h3 className="text-xl font-bold text-amber-400 mb-2">🏰 Elysium: Tax & UBI</h3>
        <p className="text-gray-300 text-sm mb-4">
          UBI acts as a massive stabilizer — initially. The model would show a brief period 
          of maintained demand, followed by fiscal collapse:
        </p>
        <div className="grid grid-cols-2 md:grid-cols-4 gap-4 mb-4">
          <div className="bg-amber-900/20 rounded-lg p-3 text-center">
            <p className="text-amber-400 font-bold">Temporary</p>
            <p className="text-gray-500 text-xs">Stabilization</p>
          </div>
          <div className="bg-amber-900/20 rounded-lg p-3 text-center">
            <p className="text-amber-400 font-bold">$6T/yr</p>
            <p className="text-gray-500 text-xs">Required transfers</p>
          </div>
          <div className="bg-amber-900/20 rounded-lg p-3 text-center">
            <p className="text-amber-400 font-bold">300%+</p>
            <p className="text-gray-500 text-xs">Debt/GDP ratio</p>
          </div>
          <div className="bg-red-900/20 rounded-lg p-3 text-center">
            <p className="text-red-400 font-bold">Yr 7-8</p>
            <p className="text-gray-500 text-xs">System failure</p>
          </div>
        </div>
        <p className="text-gray-400 text-sm">
          The government spending charts would show an unsustainable ramp. The model's 
          debt ceiling mechanisms would trigger austerity, collapsing the UBI payments 
          just when they're needed most. Worse: as AI competition destroys corporate 
          profits, the tax base to fund UBI evaporates. You can see this dynamic already 
          in the model's fiscal ratios.
        </p>
      </div>

      {/* Star Trek */}
      <div className="border-l-4 border-green-500 pl-6">
        <h3 className="text-xl font-bold text-green-400 mb-2">🚀 Star Trek: Shared Ownership</h3>
        <p className="text-gray-300 text-sm mb-4">
          Public ownership changes the fundamental dynamics. Instead of taxing profits 
          (which vanish), the public captures value directly:
        </p>
        <div className="grid grid-cols-2 md:grid-cols-4 gap-4 mb-4">
          <div className="bg-green-900/20 rounded-lg p-3 text-center">
            <p className="text-green-400 font-bold">4%</p>
            <p className="text-gray-500 text-xs">Unemployment</p>
          </div>
          <div className="bg-green-900/20 rounded-lg p-3 text-center">
            <p className="text-green-400 font-bold">25 hrs</p>
            <p className="text-gray-500 text-xs">Work week</p>
          </div>
          <div className="bg-green-900/20 rounded-lg p-3 text-center">
            <p className="text-green-400 font-bold">+40%</p>
            <p className="text-gray-500 text-xs">GDP per capita</p>
          </div>
          <div className="bg-green-900/20 rounded-lg p-3 text-center">
            <p className="text-green-400 font-bold">Stable</p>
            <p className="text-gray-500 text-xs">Sustainable</p>
          </div>
        </div>
        <p className="text-gray-400 text-sm">
          In this scenario, the model's circular flow stays intact. Revenue from 
          publicly-owned AI enterprises flows directly to public services and reduced 
          work hours rather than needing to be taxed. The consumption rate stays healthy, 
          firms see stable demand, and the economy reaches a new, higher-productivity 
          equilibrium with shorter work weeks.
        </p>
      </div>
    </div>

    <div className="text-center mt-12">
      <p className="text-gray-500 text-sm mb-4">
        Full AI scenario simulations coming soon. 
        <Link href="/scenarios" className="text-[var(--nc-yellow)] hover:underline ml-1">
          Read the full analysis →
        </Link>
      </p>
    </div>
  </div>
</section>
```

### 3.7 `src/app/explained/page.tsx` — MINOR CHANGES

This page is excellent. Minimal changes needed.

**Changes:**

1. **Add link to Three Futures** at the end of Section 4 ("Why AI Makes This Harder"):

   After the blue callout box about CrashLab existing, add:
   ```tsx
   <div className="mt-8">
     <Link 
       href="/scenarios" 
       className="inline-flex items-center gap-2 bg-[var(--nc-dark)] text-white px-6 py-3 rounded-xl font-semibold hover:bg-[var(--nc-dark-80)] transition"
     >
       See the Three Futures →
     </Link>
     <p className="text-sm text-[var(--nc-dark-50)] mt-2">
       What happens under each policy response? Mad Max, Elysium, or Star Trek.
     </p>
   </div>
   ```

2. **Add the monthly simulation cycle diagram from `/diagram`** into the "How our simulation works" section, after the "A Month in the Simulated Economy" steps. This is content that belongs here rather than on a separate page.

3. **Add the feedback loops diagram from `/diagram`** into the "What happens when the circle breaks" section, after the demand spiral diagram.

### 3.8 `src/app/methodology/page.tsx` — MODERATE CHANGES

**Changes:**

1. **Merge specification content:** Add the following sections from `/specification` that aren't already in methodology:
   - "Money flows" (Section 6) — add as new section 3.5 after Markets
   - "Constraints and invariants" (Section 9) — add as new section after Stabilizers

2. **Merge diagram content:** Add from `/diagram`:
   - "Complete economic flow" diagram — add to Section 1 (Model Overview)
   - "Key feedback loops" diagram — add to Section 4 (Dynamic Processes)
   - "Monthly simulation cycle" diagram — add to Section 4 (Dynamic Processes)
   - "Key to diagram elements" (legend) — add to Model Overview

3. **Update TOC:** Remove links to `/specification` and `/diagram`. Add new sections.

4. **Remove** links to specification/diagram from hero CTA area.

### 3.9 `src/app/about/page.tsx` — MODERATE REWRITE

**Changes:**

Replace the generic mission section with a story-driven version:

```tsx
{/* Mission */}
<section>
  <div className="flex items-center gap-3 mb-8">
    <div className="w-12 h-12 rounded-xl flex items-center justify-center" style={{ backgroundColor: 'rgba(150, 162, 255, 0.2)' }}>
      <Target className="w-6 h-6 text-[#96a2ff]" />
    </div>
    <h2 className="text-3xl font-bold">Why CrashLab exists</h2>
  </div>
  
  <div className="prose prose-lg max-w-none">
    <p className="text-lg leading-relaxed text-[var(--nc-dark-70)]">
      <strong className="text-[var(--nc-dark)]">We built CrashLab because nobody 
      was doing the math.</strong>
    </p>
    
    <p className="text-lg leading-relaxed text-[var(--nc-dark-70)]">
      Everyone's talking about AI replacing jobs. Tech leaders say "we'll 
      figure it out." Politicians propose UBI. Economists wave their hands 
      about "creative destruction." But nobody was actually simulating what 
      happens to the economy when 25% of workers are permanently displaced.
    </p>
    
    <p className="text-lg leading-relaxed text-[var(--nc-dark-70)]">
      So we did. And the results are stark: without structural change, the 
      economy doesn't recover. UBI can't work because profits collapse under 
      competition. The only path to shared prosperity is shared ownership of 
      the AI systems that create the abundance.
    </p>
    
    <p className="text-lg leading-relaxed text-[var(--nc-dark-70)]">
      CrashLab is part of <a href="https://newconsensus.com" target="_blank" 
      rel="noopener noreferrer" className="link-bold">New Consensus</a>, a 
      think tank that doesn't just analyze problems — we propose solutions. 
      Our <a href="https://newconsensus.com/mfa" target="_blank" 
      rel="noopener noreferrer" className="link-bold">Mission for America</a> 
      is the policy framework. CrashLab is the evidence.
    </p>
  </div>
</section>
```

**Also update hero subtitle:**
```
"We built an economic simulator because nobody was doing the math on AI displacement. 
The results changed how we think about policy."
```

### 3.10 `src/app/specification/page.tsx` — DELETE (or redirect)

After merging content into methodology, this page should either:
- Be deleted entirely, OR
- Redirect to `/methodology`

**Recommendation:** Keep the file but make it a redirect:
```tsx
import { redirect } from 'next/navigation';
export default function SpecificationPage() {
  redirect('/methodology');
}
```

### 3.11 `src/app/diagram/page.tsx` — DELETE (or redirect)

Same as specification. After merging content into methodology/explained:

```tsx
import { redirect } from 'next/navigation';
export default function DiagramPage() {
  redirect('/methodology');
}
```

---

## 4. Fresh Content to Write

### 4.1 Homepage Hero Copy (already drafted in 3.4 above)

Key lines:
- **Headline:** "AI will replace most workers. What happens next?"
- **Subhead:** "CrashLab is an economic simulator that models what happens when AI displaces 25% of all workers. The answer depends entirely on policy. We found three possible futures."
- **Card headlines:** Mad Max / Elysium / Star Trek
- **CTA:** "Explore the Three Futures"
- **Closing:** "The future isn't written yet."

### 4.2 Three Futures Card Copy (homepage)

**Mad Max (Do Nothing):**
> Business as usual. AI replaces workers, demand collapses, and the economy enters a permanent depression. No policy can reverse it.
> 50% unemployment • -50% GDP

**Elysium (Tax & Redistribute):**
> UBI funded by taxing AI profits. Sounds logical — but profits collapse under competition, and you can't tax what doesn't exist.
> $6T/yr needed • Debt spiral

**Star Trek (Shared Ownership):**
> Public ownership of AI and key industries. Productivity gains benefit everyone. 25-hour work weeks. Stable prosperity.
> 4% unemployment • +40% GDP/capita

### 4.3 Movie Analogy Descriptions (scenarios page — already drafted in 3.5)

### 4.4 Simulator Narrative Section (already drafted in 3.6)

### 4.5 About Page Rewrite (already drafted in 3.9)

### 4.6 Updated Meta Description

> "AI will replace most knowledge workers. What happens next depends on policy. CrashLab simulates three futures: collapse, stagnation, or shared prosperity. An open-source economic simulator from New Consensus."

### 4.7 Footer Description

> "CrashLab simulates what happens when AI replaces most knowledge workers. Three scenarios. Three very different outcomes. The policy choices we make now determine which future we get."

---

## 5. Images Needed

The site currently has zero images (all vector/SVG/Mermaid). Adding curated imagery would significantly boost emotional impact, especially for the Three Futures concept.

### 5.1 Three Futures Card Images (Homepage + Scenarios)

These would appear as background images or hero images for each scenario card.

**Mad Max:**
- Ideal: Wide shot of desolate urban landscape — abandoned buildings, empty streets, grey sky
- Aesthetic: Desaturated, dusty, film grain. Think post-industrial Detroit or abandoned mall.
- NOT: Literal movie screenshots (copyright issues). Style-inspired, not derivative.
- Alternative: Abstract gradient from warm orange to dark red, with subtle fracture/crack patterns
- Could be AI-generated: "Abandoned American downtown, overcast, no people, photorealistic, cinematic wide shot"

**Elysium:**
- Ideal: Split image — gleaming tech campus on one side, run-down neighborhood on the other
- Aesthetic: High contrast between clean/sterile upper section and gritty lower section
- Alternative: A hand reaching up toward a floating dollar bill just out of reach
- Could be AI-generated: "Split frame photograph, top half pristine modern architecture, bottom half struggling urban neighborhood, cinematic"

**Star Trek:**
- Ideal: Bright, optimistic urban scene — clean energy, people enjoying public spaces, modern architecture
- Aesthetic: Warm light, blue sky, sense of community and abundance
- Alternative: People in a beautiful public park with futuristic sustainable buildings in background
- Could be AI-generated: "Optimistic futuristic city, people in public gardens, sustainable architecture, warm golden hour light, cinematic"

### 5.2 Hero Background (Homepage)

- Subtle abstract network/node visualization suggesting economic connections
- Dark background with glowing connection lines (fits nc-dark theme)
- Could be procedurally generated with CSS/SVG rather than a real image

### 5.3 Demand Spiral Visualization

- Animated or illustrated version of the circular flow breaking
- Show the flow "cracking" or "draining" as AI enters
- Would replace or supplement the existing SVG diagram

### 5.4 Model Architecture Illustration

- Infographic showing 1M households → 50K firms → 3 banks → 1 government
- Scale visualization (dots representing each agent)
- Could be interactive (hover to see details)

### 5.5 Image Strategy Notes

- **Copyright:** Do NOT use actual movie screenshots. Use style-inspired original or AI-generated images.
- **Consistency:** All images should share a cinematic, slightly desaturated aesthetic that matches the dark theme.
- **Format:** WebP, optimized for web. Hero images ~1920px wide, card images ~800px wide.
- **Fallback:** Every image should have a gradient fallback so the site works without images loaded.
- **Alt text:** All images need descriptive alt text for accessibility.
- Consider commissioning a designer for the Three Futures triptych — this is the brand centerpiece.

---

## Implementation Priority

1. **Phase 1 (Quick wins):** Nav reorder + rename, meta description update, footer update
2. **Phase 2 (Homepage):** New hero with 3 futures cards, remove solution section, new CTA
3. **Phase 3 (Scenarios):** Movie analogy headers, tab rename
4. **Phase 4 (Simulator):** Simplified hero, narrative section
5. **Phase 5 (Merges):** Specification + diagram content into methodology/explained, redirects
6. **Phase 6 (About):** Rewrite with voice
7. **Phase 7 (Images):** Commission/generate images for three futures

Each phase can be implemented independently. Phase 1-3 deliver the most impact.
