# CrashLab Site Tone Revision — Execution Plan

**Reference doc:** `SITE_TONE_SUGGESTIONS.md` (in repo root)
**Site root:** `dashboard/src/app/`

All changes are text/copy edits to existing React components. No structural refactors, no new files, no dependency changes. The homepage reorder (Section 7) is the one structural change — moving JSX blocks within `page.tsx`.

---

## File 1: `dashboard/src/app/layout.tsx` (~202 lines)

### 1a. Page title & meta description
- **Find:** `title` in metadata — currently "CrashLab — AI Is Coming for Jobs. We Did the Math."
- **Replace with:** "CrashLab — An Open Economic Simulator for the Age of AI"
- **Find:** `description` in metadata
- **Replace with:** "CrashLab is an open-source economic simulator that lets you explore what happens when AI displaces a large share of workers. Test any policy response you can think of — UBI, shared ownership, do nothing, or your own mix. See where the money comes from, where it goes, and why some approaches break down."

### 1b. OpenGraph description
- **Find:** OpenGraph description (may be same as meta description, or separate `openGraph` key)
- **Replace with:** "Everyone says 'just do UBI' when AI takes the jobs. But where does the money come from? What happens to prices? What happens to the tax base? We built an economic simulator so you can think through the dynamics yourself."

### 1c. Footer blurb
- **Find:** Footer text — "CrashLab is an open economic simulator that tests what happens..."
- **Replace with:** "CrashLab is an open-source economic simulator that lets you explore what happens when AI displaces a large share of workers. Try preset scenarios or build your own. See for yourself why the answers aren't as simple as they sound. Built by New Consensus."

---

## File 2: `dashboard/src/app/page.tsx` (~415 lines) — MOST CHANGES

### 2a. Hero subtext
- **Find:** "We built an economic simulator to test whether UBI can save us. It can't..."
- **Replace with:**
  > Everyone has an opinion. "Just do UBI." "The market will adapt." "Tax the robots." But has anyone actually thought through how these would work?
  >
  > We built an economic simulator so you can. A million households. Fifty thousand firms. Dozens of policy levers. See where the money comes from, where it goes, and why some paths break down.
- **CTA button text:** Change to "Explore the Scenarios" (from whatever it currently says)

### 2b. Three Futures card titles
- "Laissez-Faire" → "Do Nothing"
- "UBI" → "Tax & Redistribute (UBI)"
- "Utopia" → "Shared Ownership"
- **Add framing text above cards:** "Our research suggests the possible futures fall into three broad categories:"

### 2c. Card 2 description (UBI card)
- **Find:** "You can't tax what doesn't exist." (if used as card summary text)
- **Replace with:** "The plan everyone's pushing: tax AI companies, fund a universal basic income. But think it through — when AI drives the cost of production toward zero, what exactly are you taxing? And when displaced workers spend their UBI checks at private companies, where does that money end up?"

### 2d. Card 3 color
- If Card 3 (Shared Ownership) is blue, change to green for consistency with scenarios page. (Minor — check actual color classes.)

### 2e. Core concepts heading
- **Find:** "Core concepts for understanding the crisis of mass replacement"
- **Replace with:** "Two dynamics you need to understand"

### 2f. Demand Spiral last paragraph
- **Find:** "This isn't speculation. It's what happened in the Great Depression..."
- **Replace with:** "This dynamic isn't theoretical — it's what happened in the Great Depression. But there's a critical difference: the Depression eventually bottomed out because rebuilding still required human workers. When AI can do the work permanently, the usual recovery mechanism doesn't kick in. The simulator lets you see exactly how this plays out."

### 2g. "Backed by a Serious Model" section heading
- **Find:** "We did the math. Nobody else was doing it."
- **Replace with:** "A tool for thinking clearly about this"

### 2h. First paragraph of that section
- **Find:** "Everyone's talking about AI replacing jobs..."
- **Replace with:**
  > It's easy to say "just do UBI" or "the market will figure it out." It's much harder to think through what that actually looks like — where the money comes from and goes, what happens to prices, how the tax base changes, what displaced workers can actually afford. These are dynamic systems with feedback loops that are genuinely hard to reason about without a model.
  >
  > That's what CrashLab is for. It's not a prediction engine — it's a way to explore how economic dynamics actually play out under different policy choices.

### 2i. "Results are stark" paragraph
- **Find:** "The results are stark. But you don't have to take our word for it..."
- **Keep** but change to: "CrashLab is an open tool. Adjust the assumptions. Change the parameters. See if you can make UBI work — and if you can, we'd genuinely love to see how."

### 2j. Bottom CTA (entire block)
- **Find:** "The people who own the AI companies are already making their choice..."
- **Replace with:**
  > Most people haven't thought through the economics of AI displacement beyond "just do UBI" or "the market will adapt."
  >
  > When you actually trace the flows — where the money comes from, who captures the productivity gains, what happens to the tax base when production costs approach zero — the standard answers start to break down. And one variable matters more than any other: who owns the AI.
  >
  > We built CrashLab so you can see this for yourself. Run the scenarios. Change the assumptions. Follow the money.

### 2k. STRUCTURAL: Reorder homepage sections
Current order:
1. Hero
2. Three futures cards
3. Core concepts
4. Model description
5. Bottom CTA

New order:
1. Hero (updated)
2. Core concepts (moved up)
3. Model description ("A tool for thinking clearly")
4. Three futures cards (moved down)
5. Bottom CTA (updated)

This means moving JSX blocks around in `page.tsx`. The sections should be identifiable by their headings/content.

---

## File 3: `dashboard/src/app/scenarios/page.tsx` (~1195 lines)

### 3a. Page header
- **Find:** "Three Futures. Only One of Them Is Good."
- **Replace with:** "Three Categories of Future. Follow the Money."
- **Add subtext:** "Every policy combination we've tested produces outcomes that fall into one of these three patterns. Explore the presets, or build your own scenario in the simulator."

### 3b. Amber disclaimer box
- **Find:** "These scenarios model what happens when AI permanently displaces..."
- **Replace with:** "These scenarios represent three broad categories of policy response to large-scale AI displacement. The simulator isn't predicting the future — it's showing you how different policies interact with real economic forces like inflation, tax revenue, borrowing costs, and demand feedback loops. The site includes several preset scenarios, but you can adjust any assumption and test your own combinations in the simulator."

### 3c. Do Nothing tab — "What This Future Looks Like"
- **Find:** "What makes this future terrifying isn't the final collapse..."
- **Replace with:** "What the simulator illustrates is a gradual unraveling rather than a sudden crash. The demand spiral is the key dynamic: as workers lose income, they spend less; as spending drops, businesses lose revenue and lay off more workers; as the spiral continues, the tax base erodes and government buffers run out. By the time the effects are unmistakable, the stabilizers are already exhausted."

### 3d. UBI tab — heading
- **Find:** "Why Corporate Profits Will CRASH" (or similar ALL CAPS)
- **Replace with:** "Why Corporate Profits Collapse in the AI Economy"

### 3e. UBI tab — "$1,000/month" line
- **Find:** "$1,000/month UBI is a joke"
- **Replace with:** "$1,000/month UBI is grossly insufficient"

### 3f. Shared Ownership tab — closing question
- **Find:** "Are we going to make the same smart choice with AI that we made with roads and GPS..."
- **Replace with:** "The question is whether AI infrastructure follows the model of roads, GPS, and the Internet — public investments that created enormous shared prosperity — or whether it gets privatized in a way that concentrates the productivity gains. The simulator lets you compare both dynamics directly."

### 3g. Bottom CTA
- **Find:** "These aren't predictions. They're simulations."
- **Replace with:** "These aren't predictions. They're explorations of how real economic dynamics play out under different policy choices. Change the assumptions. Adjust the parameters. See what happens."

---

## File 4: `dashboard/src/app/about/page.tsx` (~276 lines)

### 4a. Hero subtitle
- **Find:** "Everyone's talking about AI and jobs. Nobody was running the numbers..."
- **Replace with:** "Everyone has an opinion about AI and jobs — but has anyone actually thought through the economics? Where does the money come from for UBI? What happens to the tax base when AI drives production costs to zero? Who captures the productivity gains? CrashLab is an open-source simulator that lets you explore these dynamics yourself — with preset scenarios or your own custom configurations."

### 4b. Three numbered findings
- **Find:** "Without intervention, the economy collapses" / "UBI can't stop it" / "Public ownership is the only path"
- **Replace with:**
  1. **The demand spiral is real and it's hard to stop.** When workers lose income, they stop spending. When spending drops, businesses lose revenue and cut more workers. The simulator shows how this feedback loop plays out — and why "the market will adapt" is harder to believe once you've watched it unfold.
  2. **UBI runs into problems most people haven't considered.** Where does the money come from when AI drives production costs (and therefore profits and tax revenue) toward zero? And when UBI recipients spend their checks at private companies, who ends up with the money? The simulator lets you trace these flows.
  3. **Ownership structure is the variable that changes everything.** When AI productivity gains flow to the public rather than to private shareholders, the dynamics shift fundamentally. The simulator shows you why.

### 4c. "Those are our findings" paragraph — KEEP AS-IS

### 4d. CrashLab + Mission for America connection
- **Find:** "CrashLab is the evidence. New Consensus's Mission for America..."
- **Replace with:** "CrashLab is the modeling tool — a way to think through the economics of AI displacement rigorously. New Consensus's Mission for America is the policy framework informed by what the simulator reveals. Explore the dynamics in CrashLab, then see how Mission for America applies them."

---

## File 5: `dashboard/src/app/explained/page.tsx` (~711 lines)

### 5a. "Why AI makes this harder" — opening
- **Find:** "Very soon, an AI is going to be able to do your job..."
- **Replace with:** "AI is getting capable very fast. Not just at narrow tasks — at the kind of broad, judgment-intensive work (accounting, marketing, customer service, legal research, software engineering) that used to be automation-proof. The question the simulator helps you explore isn't whether this will happen, but what the economic consequences look like under different policy responses."

### 5b. Second paragraph
- **Find:** "We've seen automation before. This time is different..."
- **Replace with:** "Previous waves of automation displaced workers from specific tasks while creating new categories of work. The critical difference with AI is generality — an AI system that can handle one knowledge task can typically handle many. The simulator lets you explore what happens when displaced workers can't simply move to new industries, because AI is already there too."

### 5c. Everything else on this page — KEEP AS-IS

---

## Global search-and-replace pass (all 5 files)

After the targeted edits above, do a sweep for any remaining instances of these patterns:

| Find | Replace with |
|------|-------------|
| "UBI can't work" | "UBI runs into structural problems most people haven't considered" |
| "the only path" (in context of shared ownership) | "the only category of scenario where the dynamics stabilize" |
| "mathematically inevitable" | "a dynamic you can watch unfold in the simulator" |
| "Nobody was doing" / "nobody was running" | "Most people haven't thought through" |
| Any remaining ALL CAPS emphasis words | Bold or regular emphasis |
| "some jerks" / "hope they're feeling generous" | Remove or replace with analytical language |

---

## What NOT to touch

- `/simulate` page (simulator UI)
- `/replicator` page
- `/methodology` page
- Any component logic, styling, or imports
- The "Those are our findings" paragraph on the About page (it's great as-is)
- The Demand Spiral / Scalable Human Equivalent concept explanations (keep body text, only change the heading and one paragraph as noted)
- The UBI tax math content (strong, keep it)
- The public goods examples (roads, GPS, Internet — keep them)
