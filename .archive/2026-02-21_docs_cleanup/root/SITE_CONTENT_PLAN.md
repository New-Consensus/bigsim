# CrashLab Site Content Overhaul — Implementation Plan

**Source spec:** `~/repos/exzackley/writer/scripts/crashlab-site-copy-proposal.md`
**Scope:** Content and layout changes only. No CSS/styling changes. No changes to methodology page content.

**Hard constraints:**
- **Simulator page (`/simulate`):** Do NOT touch the simulator UI/interface at all — another process is actively working on it. The entire `src/app/simulate/page.tsx` is off-limits.
- **Replicator page (`/replicator`):** Do NOT touch the replicator visualization itself, but surrounding text and content on that page CAN be updated to match the new voice.
- **Methodology page (`/methodology`):** Content stays as-is (technical documentation for verification audience).

**Execution model:** Sequential subagent steps. Each step is self-contained — a fresh agent can complete it by reading this plan plus the specified source files.

---

## Reference: File Map

| File | What it controls |
|------|-----------------|
| `src/app/NavLinks.tsx` | Desktop navigation labels and links |
| `src/app/MobileMenu.tsx` | Mobile navigation labels and links |
| `src/app/layout.tsx` | Root layout: `<meta>` tags, `Navigation()`, `Footer()` |
| `src/app/page.tsx` | Homepage: hero, three futures cards, problem section, model section, CTA |
| `src/app/scenarios/page.tsx` | Scenarios page: header, tab config, three tab content functions, bottom CTA |
| `src/app/about/page.tsx` | About page: hero, "Why CrashLab exists", partner orgs, get involved |
| `src/app/explained/page.tsx` | How It Works page: hero, 6+ content sections |
| `src/app/replicator/page.tsx` | Replicator page: hero text + iframe (visualization is off-limits) |
| `src/app/simulate/page.tsx` | Simulator page: **ENTIRELY OFF-LIMITS** (another process owns this) |

All paths below are relative to `~/repos/beforeit-sim/dashboard/`.

---

## Step 1: Update Navigation Labels

**Files to read:** `src/app/NavLinks.tsx`, `src/app/MobileMenu.tsx`
**Files to modify:** `src/app/NavLinks.tsx`, `src/app/MobileMenu.tsx`

### Changes

Both files contain an identical `navItems` array. Replace the current array in **both files** with:

```ts
const navItems = [
  { href: "/scenarios", label: "The Three Futures", icon: FlaskRound },
  { href: "/simulate", label: "Run the Simulator", icon: Beaker },
  { href: "/explained", label: "How It Works", icon: BookOpen },
  { href: "/methodology", label: "The Evidence", icon: FileText },
  { href: "/about", label: "About", icon: Info },
];
```

**What changed:**
- "Three Futures" → "The Three Futures"
- "Simulator" → "Run the Simulator"
- Removed "Replicator" entry entirely (the `/replicator` page still exists, just no longer in nav)
- "Methodology" label → "The Evidence" (route stays `/methodology`)
- "How It Works" and "About" labels unchanged

**In `MobileMenu.tsx` only:** Also remove the `Coins` import from the lucide-react import block (line 14), since Replicator is removed.

**In `NavLinks.tsx` only:** Also remove the `Coins` import from the lucide-react import block (line 11), since Replicator is removed.

### Acceptance Criteria
- Desktop nav shows exactly: `The Three Futures | Run the Simulator | How It Works | The Evidence | About`
- Mobile menu shows the same 5 items
- No `Coins` import warning (unused import removed)
- All nav links still route correctly

---

## Step 2: Update Footer

**Files to read:** `src/app/layout.tsx`
**Files to modify:** `src/app/layout.tsx`

### Changes

#### 2a. Footer brand blurb (lines 83-87)

Replace the current `<p>` text:
```
CrashLab simulates what happens when AI replaces most knowledge workers.
Three scenarios. Three very different outcomes. The policy choices we make now
determine which future we get.
```

With:
```
CrashLab is an open economic simulator that tests what happens when AI displaces
a large share of all workers. Our findings: UBI can't work, doing nothing leads
to collapse, and shared ownership is the only path to shared prosperity. Run the
scenarios yourself. Built by New Consensus.
```

#### 2b. Footer Resources links (lines 96-127)

Update labels and remove Replicator:

Current links:
- Three Futures → /scenarios
- Simulator → /simulate
- How It Works → /explained
- Methodology → /methodology
- About → /about

New links (remove Simulator's Replicator entry if one existed — actually there isn't one in the footer, but update labels to match nav):
- The Three Futures → /scenarios
- Run the Simulator → /simulate
- How It Works → /explained
- The Evidence → /methodology
- About → /about

Only "Three Futures" and "Methodology" labels change in the footer Resources column. "Simulator" label in the footer can stay "Simulator" or change to "Run the Simulator" — **judgment call: change to "Run the Simulator" for consistency with nav.**

#### 2c. Page metadata (lines 20-31)

Update the page `<title>` and `description` to reflect the new voice:

```ts
export const metadata: Metadata = {
  title: "CrashLab — AI Is Coming for Jobs. We Did the Math.",
  description: "CrashLab is an open economic simulator that tests what happens when AI displaces a large share of all workers. UBI can't work. Doing nothing leads to collapse. Shared ownership is the only path. Run the scenarios yourself.",
  keywords: "AI economy, economic simulation, agent-based modeling, unemployment, UBI, public ownership, shared ownership, three futures, New Consensus, Mission for America",
  authors: [{ name: "New Consensus" }],
  openGraph: {
    title: "CrashLab — AI Is Coming for Jobs. We Did the Math.",
    description: "An open economic simulator that tests what happens when AI displaces a large share of all workers. Run the scenarios yourself.",
    type: "website",
    url: "https://crashlab.newconsensus.com",
  },
};
```

### Acceptance Criteria
- Footer blurb matches proposal's "About CrashLab" footer text
- Footer resource links match new nav labels
- `<title>` tag updated; visible in browser tab
- OG metadata updated for social sharing

---

## Step 3: Rewrite Homepage

**Files to read:** `src/app/page.tsx`, the proposal (HOMEPAGE section)
**Files to modify:** `src/app/page.tsx`

This is the largest single-file change on the homepage. All content is inline JSX — no separate content files.

### Changes

#### 3a. Hero Section (lines 28-41)

**Current headline (lines 33-36):**
```
AI will replace most workers.
What happens next?
```

**New headline:**
```
AI is coming for our jobs.
What will we do about it?
```

**Current description (lines 37-41):**
```
CrashLab is an economic simulator that models what happens when AI displaces
25% of all workers. The answer depends entirely on policy.
We found three possible futures.
```

**New description (two paragraphs):**
```
We built an economic simulator to test whether UBI can save us. It can't. The math doesn't work, the politics don't hold, and what you actually get isn't prosperity — it's purgatory. The bare minimum forever.

But there is a path that works. And it's simpler than you think.
```

Implementation note: The second paragraph should be a separate `<p>` tag with similar styling but slightly lighter color (e.g., `text-gray-400`) to create visual breathing room. Keep the same max-width container.

#### 3b. Three Futures Cards (lines 44-108)

**Card 1 — Do Nothing (lines 46-65):**
- Remove movie title `<h3>` "Mad Max" (line 54). The subtitle "Do Nothing" already exists above it (line 51) — make "Do Nothing" the primary card title by moving it into the `<h3>` spot.
- Replace description text (lines 56-58) with:
  ```
  AI replaces workers. Those workers were also customers. They stop spending.
  Businesses that depended on that spending fail. Their workers get laid off too.
  It feeds on itself and accelerates. This is the demand spiral — and unlike the
  Great Depression, the jobs never come back.
  ```
- Keep stat line as-is (50% unemployment, -50% GDP).

**Card 2 — Tax & Redistribute (lines 67-86):**
- Remove movie title `<h3>` "Elysium" (line 75). Make "Tax & Redistribute" the primary title.
- Replace description text (lines 77-79) with:
  ```
  The plan everyone's pushing: tax the AI companies, send everyone a check.
  Sounds smart. But when AI makes everything nearly free, profits collapse to
  nearly zero. You can't tax what doesn't exist. And even if you could — people
  with no jobs have no bargaining power. They'll get scraps, not salaries.
  This is purgatory.
  ```
- Keep stat line as-is ($6T/yr needed, Debt spiral).

**Card 3 — Shared Ownership (lines 88-107):**
- Remove movie title `<h3>` "Star Trek" (line 96). Make "Shared Ownership" the primary title.
- Replace description text (lines 98-100) with:
  ```
  What if the public owned the AI? Not Soviet-style central planning — more like
  public roads, GPS, the Internet. When the public owns the thing that does all
  the work, prices dropping to zero isn't a catastrophe. It's the whole point.
  That's abundance. That's how you get 25-hour work weeks and stable prosperity.
  ```
- Keep stat line as-is (4% unemployment, +40% GDP/capita).

**Design note (do NOT implement now, just be aware):** The proposal calls for AI-generated imagery as card backgrounds in the future. Current gradient backgrounds stay for now.

#### 3c. Problem Section — "Why This Matters" (lines 126-179)

**Current heading (line 135):** "The demand death spiral"
**New heading:** "Your spending is someone else's paycheck"

**Current description (lines 137-140):**
```
Our economy depends on workers earning wages and spending them.
AI threatens to break this fundamental cycle. How we respond to this spiral determines which future we get.
```

**New content:** Replace the description paragraph with the full proposed text. This is significantly longer — 4 paragraphs. Structure it as multiple `<p>` tags within the same container:

```
Here's the thing almost nobody is talking about. Our entire economy is a loop. You work, you get paid, you buy stuff. That money becomes someone else's paycheck. They buy stuff. The money keeps moving.

AI breaks this loop. Companies replace workers with AI. Costs plummet. Profits soar — temporarily. But those millions of people who just lost their jobs? They were also customers. They were buying things. Paying rent. Going to restaurants. Getting their cars fixed.

When they stop spending, the businesses that depended on that spending start failing. Those businesses lay off their workers. Who stop spending. Which causes more businesses to fail.

This isn't speculation. It's what happened in the Great Depression. But here's the critical difference: the Great Depression eventually bottomed out because rebuilding still required human workers. With AI, the jobs are gone forever.
```

The FlowStep components and CircularFlowDiagram below the text can stay — they illustrate the concept well.

#### 3d. "Backed by a Serious Model" Section (lines 181-233)

**Current heading (line 190):** "Agent-based economics"
**New heading:** "We did the math. Nobody else was doing it."

**Current description (lines 192-196):**
```
This isn't speculation. CrashLab simulates 1 million households making individual
decisions, and watches what emerges. Unlike traditional models, we simulate individual
households and firms, then watch macroeconomic patterns emerge.
```

**New content (3 paragraphs):**
```
Everyone's talking about AI replacing jobs. Tech leaders say "we'll figure it out." Politicians propose UBI. Economists wave their hands about "creative destruction." But nobody was actually simulating what happens to the economy when a large share of workers are permanently displaced.

So we did. CrashLab is an agent-based economic simulator — 1 million households and 50,000 firms making their own decisions, hiring, firing, spending, saving, going bankrupt. No hand-waving. No assumptions about equilibrium. Just the math.

The results are stark. But you don't have to take our word for it. CrashLab is an open tool — run the scenarios yourself. Try to make UBI work. Try to make business-as-usual hold. See what the numbers say.
```

Keep the "Full simulation: 1M households..." stat line and the AgentCard grid below.

#### 3e. Bottom CTA Section (lines 235-254)

**Current headline (line 239):** "The future isn't written yet."
**New headline:** "The people who own the AI companies are already making their choice."

**Current description (lines 241-243):**
```
Which future we get depends on the policy choices we make in the next 5 years.
CrashLab shows you what's at stake — and what works.
```

**New content (3 paragraphs — this is the closing argument from the script):**
```
They're lobbying for UBI. You know why? Because UBI keeps them in charge. They own the machines and you get the scraps. Same structure as every other time some jerks seized control of the means of making a living and said, "Don't worry, we'll take care of you."

We know how that goes. We've known for ten thousand years.

The question is whether we're going to let them make this choice for us — or whether we're going to make it ourselves.
```

This is significantly longer and more confrontational than the current CTA. Structure as multiple `<p>` tags. The last line should be visually emphasized — consider making it a separate `<p>` with `text-white font-semibold` or similar.

Keep the two CTA buttons ("See the Three Futures" / "Run the Simulator") — but update the first button label to "See The Three Futures" (capitalize "The" for consistency with nav).

### Acceptance Criteria
- No movie title references ("Mad Max", "Elysium", "Star Trek") anywhere on the homepage
- Hero makes a claim (not neutral)
- "Why This Matters" section has 4 paragraphs of demand-spiral explanation
- "Backed by a Serious Model" section leads with urgency, not methodology
- Bottom CTA is confrontational and names the opposition
- All links still work
- Page renders without errors

---

## Step 4: Rewrite Scenarios Page

**Files to read:** `src/app/scenarios/page.tsx`, the proposal (SCENARIOS PAGE section)
**Files to modify:** `src/app/scenarios/page.tsx`

This is the largest change — the file is ~1100 lines. The changes touch the page header, tab configuration, and all three tab content functions.

### Changes

#### 4a. Tab Configuration (lines 59-90)

Update tab labels to remove movie names:

```ts
const tabs: TabConfig[] = [
  {
    id: 'baseline',
    label: 'Do Nothing',
    shortLabel: 'Do Nothing',
    // ... rest unchanged
  },
  {
    id: 'ubi',
    label: 'Tax & Redistribute',
    shortLabel: 'Tax & Redist.',
    // ... rest unchanged
  },
  {
    id: 'public',
    label: 'Shared Ownership',
    shortLabel: 'Shared Own.',
    // ... rest unchanged
  },
];
```

Remove "Mad Max:", "Elysium:", "Star Trek:" prefixes from `label` fields. Update `shortLabel` to remove movie names too.

#### 4b. Page Header (lines 998-1023)

**Current title (lines 1005-1006):**
```
Three Futures for the AI Economy
```

**New title:**
```
Three Futures. Only One of Them Is Good.
```

**Current description (lines 1009-1013):**
```
When AI can do most knowledge work, the economy doesn't just slow down — it breaks.
The circular flow of wages and spending that keeps society running snaps.
What happens next depends entirely on what we do about it.
```

**New description:**
```
Very soon, AI will be able to do a huge share of all jobs — better and cheaper than humans. What happens next depends on one question: who owns the machines that do the work?
```

Also update the badge text (line 1002) from "Three Futures" to "The Three Futures" for consistency.

Remove or rework the amber disclaimer box (lines 1015-1020) that says "These scenarios assume 25% of ALL workers permanently replaced..." — the new header doesn't reference a specific percentage. **Judgment call:** Keep the box but update text to: "These scenarios model what happens when AI permanently displaces a large share of all workers, with additional demand spiral effects" (replacing "25% of ALL workers" with "a large share of all workers" per the proposal's voice changes table).

#### 4c. BaselineTab — "Do Nothing" (lines 209-336)

**Replace the "Movie Analogy" box (lines 226-243)** with a new "What This Future Looks Like" section:

Remove the entire `bg-red-900/30` box that says "The Mad Max Scenario" and references the film. Replace with:

```tsx
{/* What This Future Looks Like */}
<div className="bg-red-900/30 rounded-xl p-6 border border-red-500/30 mb-8">
  <h3 className="text-xl font-bold text-red-400 mb-4">What This Future Looks Like</h3>
  <div className="space-y-4 text-gray-300 text-sm">
    <p>
      What makes this future terrifying isn't the final collapse. It's how normal
      everything still looks while it's falling apart. There are still roads. Still stores.
      Still courtrooms. But the institutions can't keep up. The social fabric is tearing,
      and you can feel it in every interaction.
    </p>
    <p>
      That's what the early stages of a demand spiral look like in human terms. Things hold
      together — barely, barely, barely — and then one bad year, one shock, one crisis,
      and the whole thing comes apart. Because all the buffers are gone. All the institutions
      are hollowed out. There's nothing left to absorb the hit.
    </p>
  </div>
</div>
```

Remove the skull emoji (💀) and "The Mad Max Scenario" title. Keep the rest of the BaselineTab (Premise, Causal Chain, Key Insight, Timeline, Outcome Stats, Chart Placeholder) as-is.

#### 4d. UBITab — "Tax & Redistribute" (lines 339-750)

**Replace the "Movie Analogy" box (lines 360-378)** with a new "What This Future Looks Like" section:

Remove the entire `bg-amber-900/30` box that references "Elysium." Replace with:

```tsx
{/* What This Future Looks Like */}
<div className="bg-amber-900/30 rounded-xl p-6 border border-amber-500/30 mb-8">
  <h3 className="text-xl font-bold text-amber-400 mb-4">What This Future Looks Like</h3>
  <div className="space-y-4 text-gray-300 text-sm">
    <p>
      Healthcare: you wait days for terrible care. Education: barely exists.
      Housing: crumbling. But there are food credits. There IS a hospital to go to.
      Nobody's starving to death. It's purgatory.
    </p>
    <p>
      This is what UBI actually delivers. Not a world where people make their old salaries
      and live well. The bare minimum. Because that's all the government can afford, and
      that's all the political system will be willing to give. When the economy doesn't
      need you, the people who run the economy don't have to listen to you.
    </p>
  </div>
</div>
```

**ADD new section: "The accountant and the construction worker"** — Insert AFTER the existing "Outcome by Year 10" stats section (around line 738), before the Chart Placeholder. This is a new content block:

```tsx
{/* The Killer Example */}
<div className="bg-[var(--nc-dark-80)] rounded-xl p-6 border border-amber-500/30">
  <h3 className="text-2xl font-bold text-white mb-4 flex items-center gap-3">
    <Users className="w-7 h-7 text-amber-400" />
    The accountant and the construction worker
  </h3>
  <div className="space-y-4 text-gray-300">
    <p>
      Let's say some genius cracks the tax code. Figures out a way to fund full salary
      replacement. You were an accountant making $95,000. Your job got automated. You're
      now sitting at home collecting $95,000 a year from the government. Watching
      AI-generated TV. Maybe you take up pottery.
    </p>
    <p>
      Meanwhile, your neighbor is a construction worker. Her job hasn't been automated yet,
      because robots still can't hang drywall in a crooked 90-year-old house. She's hauling
      materials in the July heat. Getting up at 5 AM. Wrecking her knees. Making $45,000.
    </p>
    <p className="text-amber-400 font-semibold text-lg">
      In what universe does she accept that?
    </p>
    <p>
      And then there's the kids. When the accountant's kids grow up, do THEY also get
      $95,000 a year to sit at home? You've just created a hereditary leisure class
      funded by the people who are still actually working. Every solution creates two
      new problems. The whole thing is economic whack-a-mole.
    </p>
  </div>
</div>
```

**ADD new section: "The Price Collapse Argument"** — Insert AFTER the accountant/construction worker section:

```tsx
{/* The Price Collapse Argument */}
<div className="bg-[var(--nc-dark-80)] rounded-xl p-6 border border-amber-500/30">
  <h3 className="text-2xl font-bold text-white mb-4 flex items-center gap-3">
    <TrendingDown className="w-7 h-7 text-amber-400" />
    When AI does all the work, prices collapse to nearly zero.
  </h3>
  <div className="space-y-4 text-gray-300">
    <p>
      Think about translation. Companies used to pay huge sums to professional translators
      for every document, every manual, every contract. Now AI does it for free. An entire
      profession hollowed out. The cost went from real money to zero. That's the preview
      of everything.
    </p>
    <p>
      Marketing, entertainment, legal services, accounting — without human labor, the cost
      to provide these things drops to nearly zero. Prices drop to nearly zero. Profits
      drop to nearly zero.
    </p>
    <p className="text-amber-400 font-semibold text-lg">
      And here's the question that blows up the entire UBI model: if profits are nearly
      zero, where does the tax revenue come from?
    </p>
  </div>
</div>
```

#### 4e. PublicOwnershipTab — "Shared Ownership" (lines 752-972)

**Replace the "Movie Analogy" box (lines 769-786)** with new content:

Remove the entire `bg-green-900/30` box referencing "Star Trek." Replace with:

```tsx
{/* What This Future Looks Like */}
<div className="bg-green-900/30 rounded-xl p-6 border border-green-500/30 mb-8">
  <h3 className="text-xl font-bold text-green-400 mb-4">What This Future Looks Like</h3>
  <div className="space-y-4 text-gray-300 text-sm">
    <p>
      Remember how prices dropping to zero was a catastrophe in the UBI model? Because it
      destroyed the tax base, and there was nothing left to redistribute?
    </p>
    <p>
      In the public ownership model, prices dropping to zero is the whole point.
    </p>
    <p>
      If the public owns the AI that produces everything, and the cost of producing
      everything is nearly zero — then the cost of everything to you is nearly zero.
      Housing maintenance? Your publicly-owned AI construction system handles it.
      Healthcare? AI diagnostics and robot-assisted surgery, available to everyone.
      Education? The best AI tutors ever created, personalized for every kid, free —
      because they belong to all of us.
    </p>
    <p>
      This isn't a fantasy. It's the logical outcome when the productivity gains from AI
      are shared instead of hoarded. It's what abundance actually looks like.
    </p>
  </div>
</div>
```

**ADD new section: "We Already Do This"** — Insert AFTER the "Key Mechanisms" section (around line 908), before the Timeline:

```tsx
{/* We Already Do This */}
<div className="bg-[var(--nc-dark-80)] rounded-xl p-6 border border-green-500/30">
  <h3 className="text-2xl font-bold text-white mb-4 flex items-center gap-3">
    <CheckCircle className="w-7 h-7 text-green-400" />
    We already do this. All the time.
  </h3>
  <div className="space-y-4 text-gray-300">
    <p>
      <strong className="text-white">Public roads.</strong> Nobody argues we should
      privatize the Interstate Highway System and charge people per mile. We built the
      roads publicly because it was the obviously efficient thing to do. Transportation
      is basically free at the point of use, and it makes everything else work better.
    </p>
    <p>
      <strong className="text-white">GPS.</strong> Built by the military. Given to the
      public for free. If GPS had been kept private, you'd be paying a monthly subscription
      just to know where you are. Instead, it's free, and it generated trillions in
      economic value for everyone.
    </p>
    <p>
      <strong className="text-white">The Internet itself.</strong> Started as a publicly
      funded research project.
    </p>
    <p>
      AI is about to become more fundamental than all of them. More fundamental than roads.
      More fundamental than electricity. It's going to be the thing that does all the work,
      makes all the stuff, provides all the services. It's going to be the means of making
      a living for the entire human species.
    </p>
    <p className="text-green-400 font-semibold">
      So the question is pretty simple. Are we going to make the same smart choice with AI
      that we made with roads and GPS and the Internet? Or are we going to let five companies
      own the infrastructure of all human civilization and hope they're feeling generous?
    </p>
  </div>
</div>
```

**Note:** `CheckCircle` is already imported in this file (line 18). If not available in scope, use the existing `CheckCircle` import or add it.

#### 4f. Update the "Mission for America" callout (lines 941-961)

Update the text to remove "science fiction" language:

Current: "This scenario isn't science fiction. It's the policy framework..."
New: "This scenario is the policy framework developed by New Consensus. Public ownership of key infrastructure has historical precedent and modern applications worldwide."

### Acceptance Criteria
- Zero references to "Mad Max", "Elysium", or "Star Trek" anywhere on the scenarios page
- Tab labels show "Do Nothing", "Tax & Redistribute", "Shared Ownership" (no movie prefixes)
- Each tab's "Movie Analogy" box replaced with "What This Future Looks Like" section using proposal text
- UBI tab has two new sections: "The accountant and the construction worker" and "When AI does all the work, prices collapse to nearly zero"
- Shared Ownership tab has new "We already do this" section
- Page header updated to "Three Futures. Only One of Them Is Good."
- All existing technical content (diagrams, stats, timelines, failure modes) preserved
- Page renders without errors

---

## Step 5: Rewrite About Page

**Files to read:** `src/app/about/page.tsx`, the proposal (ABOUT PAGE section)
**Files to modify:** `src/app/about/page.tsx`

### Changes

#### 5a. Hero text (lines 24-28)

**Current title (line 24):** "About CrashLab"
**Keep as-is** — the proposal doesn't change the title, only the subtitle.

**Current description (lines 25-28):**
```
We built an economic simulator because nobody was doing the math on AI displacement.
The results changed how we think about policy.
```

**New description:**
```
Everyone's talking about AI and jobs. Nobody was running the numbers. So we did. The results are stark: UBI can't work, doing nothing leads to collapse, and the only path to shared prosperity is shared ownership. But CrashLab is an open tool — test our conclusions yourself.
```

#### 5b. "Why CrashLab exists" section (lines 44-72)

Replace the entire prose content (the 4 `<p>` tags inside the `prose` div) with the proposal's full rewrite. This is substantially longer — 6 paragraphs plus a numbered list:

```tsx
<div className="prose prose-lg max-w-none">
  <p className="text-lg leading-relaxed text-[var(--nc-dark-70)]">
    <strong className="text-[var(--nc-dark)]">We built CrashLab because nobody
    was doing the math.</strong>
  </p>

  <p className="text-lg leading-relaxed text-[var(--nc-dark-70)]">
    Everyone has opinions about AI and the economy. Tech leaders say
    &quot;we&apos;ll figure it out.&quot; Politicians propose UBI. Economists wave their
    hands about &quot;creative destruction.&quot; But nobody was actually building
    rigorous simulations of what happens when a large share of all workers are
    permanently displaced.
  </p>

  <p className="text-lg leading-relaxed text-[var(--nc-dark-70)]">
    When you run the simulation, three things become clear:
  </p>

  <ol className="text-lg leading-relaxed text-[var(--nc-dark-70)] space-y-3 list-decimal list-inside">
    <li>
      <strong className="text-[var(--nc-dark)]">Without intervention, the economy
      collapses.</strong> The demand spiral — layoffs causing less spending causing
      more layoffs — is mathematically inevitable.
    </li>
    <li>
      <strong className="text-[var(--nc-dark)]">UBI can&apos;t stop it.</strong> When
      AI makes everything nearly free, profits collapse. You can&apos;t tax what
      doesn&apos;t exist. And even if you could, people with no jobs have no bargaining
      power. They&apos;ll get the bare minimum.
    </li>
    <li>
      <strong className="text-[var(--nc-dark)]">Public ownership is the only path
      that works.</strong> When the public owns the AI, prices dropping to zero
      isn&apos;t a catastrophe — it&apos;s abundance. That&apos;s how you get 25-hour
      work weeks, fully funded public services, and stable prosperity.
    </li>
  </ol>

  <p className="text-lg leading-relaxed text-[var(--nc-dark-70)]">
    Those are our findings. But CrashLab isn&apos;t a black box that only outputs our
    conclusions. It&apos;s an open simulator — anyone can run their own scenarios, adjust
    the policy parameters, and see what the model produces. If you think UBI can work,
    test it. If you think business-as-usual government response is enough, run that
    scenario. We&apos;re confident in our results because we&apos;ve stress-tested them.
    We want you to do the same.
  </p>

  <p className="text-lg leading-relaxed text-[var(--nc-dark-70)]">
    CrashLab is the evidence. New Consensus&apos;s{' '}
    <a href="https://newconsensus.com/mfa" target="_blank" rel="noopener noreferrer"
       className="link-bold">Mission for America</a> is the policy framework. Together,
    they&apos;re an answer to the question everyone is asking and nobody has been
    willing to do the hard work to answer.
  </p>
</div>
```

Note: The current version has a link to New Consensus and MFA at the end. The proposal's version only links MFA inline. Adjust links accordingly.

### Acceptance Criteria
- Hero subtitle updated to assertive, thesis-driven text
- "Why CrashLab exists" section contains the full rewrite with numbered findings list
- "Open tool" messaging present ("test our conclusions yourself", "run their own scenarios")
- Links to New Consensus and Mission for America still work
- Page renders without errors

---

## Step 6: Update How It Works / Explained Page

**Files to read:** `src/app/explained/page.tsx`, the proposal (HOW IT WORKS section)
**Files to modify:** `src/app/explained/page.tsx`

### Changes

#### 6a. Hero section (lines 43-53)

**Current title (line 48):** "Simulate the Crash Before It Happens"
**New title:** "How the Economy Actually Works — and How AI Breaks It"

**Current description (lines 49-51):**
```
A plain-English guide to CrashLab's economic model. Understand how money flows,
what can go wrong, and why AI makes everything more urgent.
```

**New description:**
```
A plain-English explanation of why AI displacement is different from every other economic disruption in history, and why the usual answers won't work. We'll keep the jargon to a minimum — but where technical concepts matter, we'll name them.
```

#### 6b. "The economy is a circle" opener (lines 61-65)

**Current text:**
```
Think of the economy as a big loop. Money changes hands as a means of
facilitating economic relationships and making things happen. Money is a tool
for collaboration and creation, as well as a means of exercising power.
```

**New text (two paragraphs):**
```
The economy is simpler than economists want you to believe. You work. You get paid. You buy stuff. That money becomes someone else's paycheck. They buy stuff. The money keeps moving.

Your spending is someone else's income. When you buy a coffee, that money becomes wages for the barista, rent for the shop, and profits for the owner — who then spend it on other things. Economists call this the circular flow of income. Break this loop, and everything falls apart.
```

Note: The second paragraph overlaps with the existing CalloutBox at line 91-96 which says nearly the same thing. **Judgment call:** Remove or simplify the CalloutBox since the key insight is now in the opening text. Replace the callout content with something that builds on it, like: "This is what economists call the 'circular flow of income.' Every dollar circulates multiple times. When the flow stops, the damage multiplies."

#### 6c. "Why AI is different" section (lines 285-333)

**Current opener (lines 286-289):**
```
AI creates a new kind of problem: massive productivity gains that may
happen faster than our stabilizers can handle; and that will replace human
workers and leave them without any means of future employment.
```

**New opener (3 paragraphs):**
```
Very soon, an AI is going to be able to do your job. All of it. Better than you do it. Maybe it already can. And not just your job — any job that can be done with a keyboard and a screen, plus many machine-operating jobs. Accounting, marketing, customer service, legal research, graphic design, software engineering, driving.

We've seen automation before. This time is different. The Great Depression eventually bottomed out because rebuilding still required human workers at every level. With AI, the professional managerial class will never work in the jobs they were trained for again. Neither will drivers, huge chunks of factory workers, and tons of service workers. And it never stops. The automation gets more powerful every year, eliminating whole new categories of workers.

Our existing economic stabilizers — unemployment insurance, stimulus spending, job retraining programs — were designed for cyclical downturns. This is a permanent structural change. That's why we need to actually model what happens, instead of assuming the old tools will work.
```

#### 6d. Remove movie references (line 330)

**Current text:** "What happens under each policy response? Mad Max, Elysium, or Star Trek."
**New text:** "What happens under each policy response? Collapse, purgatory, or abundance."

### Acceptance Criteria
- Hero title and description updated
- "Economy is a circle" section uses new plain-language opener
- "Why AI is different" section uses new confrontational, specific language
- No movie title references anywhere on the page
- All diagrams, interactive elements, and other sections preserved
- Page renders without errors

---

## Step 7: Final Verification Pass

**Files to read:** All modified files from steps 1-6
**Action:** Search all modified files for any remaining references that should have been removed or updated.

### Verification checklist:

1. **Movie references removed:** Search all files for "Mad Max", "Elysium", "Star Trek" — should return zero results in modified files
2. **"25% of all workers" language:** Search for "25%" — the proposal changes this to "a large share" in most contexts. Some technical/simulation contexts may keep the 25% figure (in the scenarios premise sections, timeline specifics). **Judgment call:** Keep "25%" in the scenarios page's Premise sections and technical stat callouts where it refers to the simulation parameter. Remove it from high-level descriptions and headers.
3. **Navigation consistency:** Verify nav labels match across NavLinks.tsx, MobileMenu.tsx, and footer
4. **Link integrity:** Verify all internal links (`/scenarios`, `/simulate`, `/explained`, `/methodology`, `/about`) still work
5. **"Open tool" messaging:** Confirm the "run it yourself" / "test our conclusions" language appears on: homepage ("Backed by a Serious Model" section), about page, and at least one mention on the scenarios page

### Acceptance Criteria
- No movie references in any modified file
- Nav labels consistent everywhere
- All internal links valid
- "Open tool" positioning present in at least 3 places

---

## Judgment Calls & Ambiguities

These are places where the proposal was ambiguous and I made a decision:

1. **"The Evidence" route:** The proposal suggests renaming "Methodology" to "The Evidence" in navigation. I kept the route as `/methodology` and only changed the display label. The page content itself is not modified (per the "What NOT to change" section of the proposal).

2. **Replicator removal from nav:** The proposal's nav spec doesn't include "Replicator." I removed it from nav but the `/replicator` page still exists — it's just not linked from the main navigation.

3. **"25% of workers" vs "a large share":** The proposal's voice changes table says to replace "25% of all workers" with "a large share of all workers." I applied this to high-level descriptions (hero, headers, about page) but kept "25%" in the scenarios page's Premise sections where it refers to the actual simulation parameter being modeled.

4. **Scenarios bottom CTA:** The proposal doesn't mention changing the bottom CTA on the scenarios page ("These aren't predictions. They're simulations."). I left it as-is since it's still on-message.

5. **AI-generated imagery:** The proposal's design notes call for AI-generated background images for each future's card/section. These are flagged as future work — this plan does not create or add any imagery. Current gradient backgrounds are preserved.

6. **Footer "Run the Simulator" label:** The proposal only specifies nav labels, not footer labels. I changed the footer to match for consistency.

7. **Page metadata:** The proposal doesn't specify `<title>` or OG tag changes, but the current metadata uses the old neutral framing. I updated it to match the new voice.

8. **Explained page CalloutBox overlap:** After updating the "economy is a circle" opener to include the "your spending is someone else's income" text, the existing CalloutBox (which says nearly the same thing) becomes redundant. I noted this should be simplified but didn't prescribe exact replacement text — the implementing agent should adjust to avoid repetition.

9. **Scenarios page amber disclaimer box:** Updated "25% of ALL workers" to "a large share of all workers" but kept the box structure since it serves as useful context.

10. **`CheckCircle` import for Shared Ownership tab:** The new "We already do this" section uses a `CheckCircle` icon. The file already imports `CheckCircle` from lucide-react (line 18). If the implementing agent finds it's not imported, they should add it.

11. **Replicator page content:** The proposal doesn't specify content changes for the replicator page. The page has a hero with text ("What happens when one company makes everything?") and an iframe embedding the visualization. The visualization iframe is off-limits, but the hero text COULD be updated to match the new voice if desired — not currently scoped since the proposal doesn't cover it. The page is also removed from the main nav (Step 1) but still accessible via direct URL.

12. **Simulator page:** Entirely off-limits — another process is actively working on the simulator UI. `src/app/simulate/page.tsx` should not be read or modified by any step in this plan.
