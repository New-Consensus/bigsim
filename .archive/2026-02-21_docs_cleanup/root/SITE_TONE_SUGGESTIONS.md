# CrashLab Site Content — Tone & Structure Suggestions

**Goal:** Make the site credible to academics and business journalists while still making a strong argument. Shift from "we already know the answer" to "we built a tool that illustrates how the economy actually works — play with it and see for yourself."

**The key insight:** CrashLab is not a crystal ball. It's a **wind tunnel**. It doesn't predict the future — it makes invisible economic dynamics visible. It shows you *why* you can't just say "UBI for everyone!" without answering where the money comes from. It shows you *how* inflation eats into transfers, *why* borrowing has a ceiling, *how* pumping public money through private markets concentrates wealth among owners. These aren't predictions. They're mechanisms — and most people haven't thought them through.

**Guiding principles:**
- CrashLab is an **educational and illustrative tool**, not a forecasting engine
- The value is in **showing people the dynamics** they haven't considered — not in claiming to know what will happen
- Frame the simulator as a way to **think through policy problems**, not as proof that specific outcomes are inevitable
- The strongest move is always: "You probably haven't thought through how this actually works. Here — try it."
- Keep the "test it yourself" angle front and center — that's the credibility differentiator
- Tone down absolutism without hedging into meaninglessness

**What NOT to touch:** Simulator UI (`/simulate`), Replicator visualization, Methodology page content.

---

## 1. Page Metadata & SEO (layout.tsx)

### Current
```
title: "CrashLab — AI Is Coming for Jobs. We Did the Math."
description: "...UBI can't work. Doing nothing leads to collapse. Shared ownership is the only path..."
```

### Suggested
```
title: "CrashLab — An Open Economic Simulator for the Age of AI"
description: "CrashLab is an open-source economic simulator that lets you explore what happens when AI displaces a large share of workers. Test any policy response you can think of — UBI, shared ownership, do nothing, or your own mix. See where the money comes from, where it goes, and why some approaches break down."
```

**Why:** The current title gives away three conclusions before anyone sees the evidence. The suggested version describes what the tool *does* — it lets you explore and understand dynamics. Mentioning multiple scenario types signals flexibility; "see where the money comes from" promises insight, not a lecture.

### OpenGraph description (for social sharing)
```
"Everyone says 'just do UBI' when AI takes the jobs. But where does the money come from? What happens to prices? What happens to the tax base? We built an economic simulator so you can think through the dynamics yourself."
```

---

## 2. Footer Blurb (layout.tsx)

### Current
> CrashLab is an open economic simulator that tests what happens when AI displaces a large share of all workers. Our findings: UBI can't work, doing nothing leads to collapse, and shared ownership is the only path to shared prosperity. Run the scenarios yourself. Built by New Consensus.

### Suggested
> CrashLab is an open-source economic simulator that lets you explore what happens when AI displaces a large share of workers. Try preset scenarios or build your own. See for yourself why the answers aren't as simple as they sound. Built by New Consensus.

**Why:** "Our findings: X, Y, Z" tells people what to think. "See for yourself why the answers aren't as simple as they sound" invites them to discover it. The second is more respectful of the audience and more compelling.

---

## 3. Homepage (page.tsx)

### 3a. Hero headline & subtext

**Current headline:** "AI is coming for our jobs. What will we do about it?"

**Suggested:** Keep this. It's direct without being preachy. Good hook.

**Current subtext:**
> We built an economic simulator to test whether UBI can save us. It can't. The math doesn't work, the politics don't hold, and what you actually get isn't prosperity — it's purgatory. The bare minimum forever.
>
> But there is a path that works. And it's simpler than you think.

**Suggested:**
> Everyone has an opinion. "Just do UBI." "The market will adapt." "Tax the robots." But has anyone actually thought through how these would work?
>
> We built an economic simulator so you can. A million households. Fifty thousand firms. Dozens of policy levers. See where the money comes from, where it goes, and why some paths break down.
>
> [Explore the Scenarios →]

**Why:** The current version leads with the punchline. The suggested version does something much more powerful — it calls out the shallow thinking that dominates this conversation, then offers a tool to go deeper. "Has anyone actually thought through how these would work?" is a genuine question that most honest readers will answer "no" to. Then you hand them the tool.

### 3b. Three Futures Cards

**A note on "three":** CrashLab can test any combination of policy levers — the site will ship with 5-6 presets, and the open-source version is fully configurable. But our research suggests the landscape of possible futures clusters into three broad categories. These cards represent those categories, not the only things you can test.

**Card titles — current:** "Laissez-Faire" / "UBI" / "Utopia"

**Suggested:** "Do Nothing" / "Tax & Redistribute (UBI)" / "Shared Ownership"

Frame these as: "Our research suggests the possible futures fall into three broad categories:" — then present the cards. This makes clear these are analytical categories emerging from exploration, not the only three buttons on the machine.

- "Laissez-Faire" is fine for economists but most readers won't know the term
- "UBI" is too short — "Tax & Redistribute" explains the mechanism
- **"Utopia" is the biggest problem.** Calling your preferred outcome "Utopia" before anyone has explored the dynamics signals advocacy, not education. "Shared Ownership" is descriptive and neutral — let the simulator make the case.

**Card descriptions** — these are actually quite good. The demand spiral explanation on Card 1 is clear and compelling. The UBI critique on Card 2 is sharp. Card 3 is solid.

One change on Card 2:
> "You can't tax what doesn't exist."

This is a great line but it's doing a lot of work for a card summary. Consider:
> The plan everyone's pushing: tax AI companies, fund a universal basic income. But think it through — when AI drives the cost of production toward zero, what exactly are you taxing? And when displaced workers spend their UBI checks at private companies, where does that money end up?

**Why the rewrite:** The original says "our model shows the tax base collapses" — that's a prediction claim. The rewrite asks the reader to *think through the mechanism themselves*. "Where does that money end up?" is a question that teaches. The reader figures out the answer (back in the hands of owners) and that's far more persuasive than being told.

**Card 3 — color:** Currently blue, but the scenarios page uses green for Shared Ownership. Consider making it green here too for consistency. (Minor.)

### 3c. "Core concepts" section heading

**Current:** "Core concepts for understanding the crisis of mass replacement"

**Suggested:** "Two dynamics you need to understand"

**Why:** "Crisis of mass replacement" assumes the conclusion. "Two dynamics you need to understand" promises education — it says "here's something you're missing" rather than "here's why you should be scared." The content itself (Scalable Human Equivalent, Demand Spiral) does the work of establishing urgency.

### 3d. Concept text — both are strong

The Scalable Human Equivalent and Demand Spiral explanations are genuinely well-written and accessible. I'd leave these largely as-is. One small tweak:

**Demand Spiral, last paragraph — current:**
> This isn't speculation. It's what happened in the Great Depression. But here's the critical difference: the Great Depression eventually bottomed out because rebuilding still required human workers. With AI, the jobs are gone forever.

**Suggested:**
> This dynamic isn't theoretical — it's what happened in the Great Depression. But there's a critical difference: the Depression eventually bottomed out because rebuilding still required human workers. When AI can do the work permanently, the usual recovery mechanism doesn't kick in. The simulator lets you see exactly how this plays out.

**Why:** "The jobs are gone forever" is a prediction. "The usual recovery mechanism doesn't kick in" describes a dynamic. And adding "the simulator lets you see exactly how this plays out" keeps pointing people toward the tool.

### 3e. "Backed by a Serious Model" section

**Current heading:** "We did the math. Nobody else was doing it."

**Suggested:** "A tool for thinking clearly about this"

**Why:** "We did the math" claims predictive authority. "A tool for thinking clearly" frames CrashLab as what it actually is — something that helps you reason through dynamics that are hard to reason about in your head. And "Nobody else was doing it" is demonstrably false — there are agent-based economic models in academic literature. What's distinctive about CrashLab is the accessibility, the open-source nature, and the focus on letting non-economists explore these dynamics themselves.

**Current first paragraph:**
> Everyone's talking about AI replacing jobs. Tech leaders say "we'll figure it out." Politicians propose UBI. Economists wave their hands about "creative destruction." But nobody was actually simulating what happens...

**Suggested:**
> It's easy to say "just do UBI" or "the market will figure it out." It's much harder to think through what that actually looks like — where the money comes from and goes, what happens to prices, how the tax base changes, what displaced workers can actually afford. These are dynamic systems with feedback loops that are genuinely hard to reason about without a model.
>
> That's what CrashLab is for. It's not a prediction engine — it's a way to explore how economic dynamics actually play out under different policy choices.

**Why:** This is the most important reframe in the whole document. The old version says "we ran the numbers and here's what they show." The new version says "these problems are genuinely hard to think through, and this tool helps you do it." That's a much more honest and more compelling pitch. It respects the audience's intelligence while pointing out that they probably haven't thought this through as carefully as they think.

**Keep (with small edit):** "But you don't have to take our word for it. CrashLab is an open tool — run the scenarios yourself." → Change to: "CrashLab is an open tool. Adjust the assumptions. Change the parameters. See if you can make UBI work — and if you can, we'd genuinely love to see how."

### 3f. Bottom CTA — this is the biggest problem

**Current:**
> The people who own the AI companies are already making their choice.
>
> They're lobbying for UBI. You know why? Because UBI keeps them in charge. They own the machines and you get the scraps. Same structure as every other time some jerks seized control of the means of making a living and said, "Don't worry, we'll take care of you."
>
> We know how that goes. We've known for ten thousand years.
>
> The question is whether we're going to let them make this choice for us — or whether we're going to make it ourselves.

**Suggested:**
> Most people haven't thought through the economics of AI displacement beyond "just do UBI" or "the market will adapt."
>
> When you actually trace the flows — where the money comes from, who captures the productivity gains, what happens to the tax base when production costs approach zero — the standard answers start to break down. And one variable matters more than any other: who owns the AI.
>
> We built CrashLab so you can see this for yourself. Run the scenarios. Change the assumptions. Follow the money.

**Why:** The current CTA is a political speech. It will lose academics and business journalists instantly. "Some jerks seized control" — no one who takes economics seriously will share a page with that language.

The suggested version makes the same core point (ownership is the key variable, standard answers are insufficient) but frames it as an invitation to *think harder* rather than an accusation. "Follow the money" is a much better call to action than "here's what we already concluded."

**Alternative if you want to keep some edge:**
> The question nobody in Washington is asking: when AI does most of the work, who captures the value?
>
> Right now the default answer is: the companies that own the AI. UBI doesn't change that — it just adds a public subsidy that flows right back to those same companies. The simulator shows you exactly how that dynamic works.
>
> Try it. Change the parameters. See if there's a version of UBI that doesn't become an inequality engine. We haven't found one yet — but the tool is open.

---

## 4. Scenarios Page (scenarios/page.tsx)

### 4a. Page header

**Current:** "Three Futures. Only One of Them Is Good."

**Suggested:** "Three Categories of Future. Follow the Money."

**Why:** "Only one of them is good" tells the reader what to think. "Follow the money" tells them what to *do*. And "categories" signals that these are analytical groupings emerging from a much larger space of possibilities — not the only three options.

**Subtext suggestion:** "Every policy combination we've tested produces outcomes that fall into one of these three patterns. Explore the presets, or build your own scenario in the simulator."

### 4b. Amber disclaimer box

**Current:**
> These scenarios model what happens when AI permanently displaces a large share of all workers, with additional demand spiral effects

**Suggested:**
> These scenarios represent three broad categories of policy response to large-scale AI displacement. The simulator isn't predicting the future — it's showing you how different policies interact with real economic forces like inflation, tax revenue, borrowing costs, and demand feedback loops. The site includes several preset scenarios, but you can adjust any assumption and test your own combinations in the simulator.

**Why:** This is the most important disclaimer on the site. Be explicit that this is an illustrative tool, not a forecast. Then immediately point people to the simulator to adjust assumptions. That's the credibility move.

### 4c. Baseline "Do Nothing" tab

The "What This Future Looks Like" section is evocative but reads like fiction/prediction. Consider framing it as mechanism illustration:

**Current:**
> What makes this future terrifying isn't the final collapse. It's how normal everything still looks while it's falling apart...

**Suggested:**
> What the simulator illustrates is a gradual unraveling rather than a sudden crash. The demand spiral is the key dynamic: as workers lose income, they spend less; as spending drops, businesses lose revenue and lay off more workers; as the spiral continues, the tax base erodes and government buffers run out. By the time the effects are unmistakable, the stabilizers are already exhausted.

**Why:** "The simulation shows" → "The simulator illustrates." Small word change, big frame shift. One claims a result; the other describes a dynamic being made visible.

**Rest of the tab** (Premise, Causal Chain, Key Insight, Timeline, Stats) — largely fine. These are analytical and data-driven. Good.

### 4d. UBI tab — mostly strong, one issue

The tax paradox analysis, profit collapse argument, failure flow diagrams — all genuinely rigorous. These are the kind of arguments that will get an economist's attention. Keep them.

**The accountant/construction worker section** — this is a great thought experiment. Effective and concrete. Keep it.

**One tone issue — "Why Corporate Profits Will CRASH" heading:**

**Suggested:** "Why Corporate Profits Collapse in the AI Economy"

No need for caps. The argument is strong enough without shouting.

**Another:** "$1,000/month UBI is a joke" — consider "$1,000/month UBI is grossly insufficient" — same point, more credible voice.

**Big reframe opportunity on this tab:** The UBI critique is the strongest substantive content on the whole site. But right now it's framed as "our model proves UBI fails." Reframe it as: "Here's what happens when you try to trace the money flows of a UBI program. Where does the revenue come from? What happens when AI drives production costs toward zero — what's left to tax? When UBI recipients spend their checks at private companies, who captures that money? The simulator lets you watch these dynamics play out." This is much more powerful because it's *teaching* rather than *claiming*.

### 4e. Shared Ownership tab

**"What This Future Looks Like"** — this section is well-written. The logical pivot from "prices dropping to zero was catastrophic under UBI" to "under public ownership, that's the point" is genuinely clever. Keep it.

**"We already do this. All the time."** — the public roads / GPS / Internet examples are strong. Keep them.

**One issue — the closing question:**
> Are we going to make the same smart choice with AI that we made with roads and GPS and the Internet? Or are we going to let five companies own the infrastructure of all human civilization and hope they're feeling generous?

Consider adjusting:
> The question is whether AI infrastructure follows the model of roads, GPS, and the Internet — public investments that created enormous shared prosperity — or whether it gets privatized in a way that concentrates the productivity gains. The simulator lets you compare both dynamics directly.

**Why:** Point back to the tool. Always point back to the tool.

**Mission for America callout** — fine as-is. Clean and factual.

### 4f. Bottom CTA on scenarios page

**Current:**
> These aren't predictions. They're simulations.

This is actually great — but sharpen it further:

**Suggested:**
> These aren't predictions. They're explorations of how real economic dynamics play out under different policy choices. Change the assumptions. Adjust the parameters. See what happens.

---

## 5. About Page (about/page.tsx)

### 5a. Hero subtitle

**Current:**
> Everyone's talking about AI and jobs. Nobody was running the numbers. So we did. The results are stark: UBI can't work, doing nothing leads to collapse, and the only path to shared prosperity is shared ownership.

**Suggested:**
> Everyone has an opinion about AI and jobs — but has anyone actually thought through the economics? Where does the money come from for UBI? What happens to the tax base when AI drives production costs to zero? Who captures the productivity gains? CrashLab is an open-source simulator that lets you explore these dynamics yourself — with preset scenarios or your own custom configurations.

**Why:** Instead of "here are our conclusions," this says "here are the questions nobody's answering — and here's a tool to help you think them through." That's a much more honest and more compelling frame.

### 5b. "Why CrashLab exists" section

**Current numbered findings:**
1. "Without intervention, the economy collapses." — the demand spiral is "mathematically inevitable"
2. "UBI can't stop it."
3. "Public ownership is the only path that works."

**Suggested:**
1. **The demand spiral is real and it's hard to stop.** When workers lose income, they stop spending. When spending drops, businesses lose revenue and cut more workers. The simulator shows how this feedback loop plays out — and why "the market will adapt" is harder to believe once you've watched it unfold.
2. **UBI runs into problems most people haven't considered.** Where does the money come from when AI drives production costs (and therefore profits and tax revenue) toward zero? And when UBI recipients spend their checks at private companies, who ends up with the money? The simulator lets you trace these flows.
3. **Ownership structure is the variable that changes everything.** When AI productivity gains flow to the public rather than to private shareholders, the dynamics shift fundamentally. The simulator shows you why.

**Why:** The originals are proclamations — "the economy collapses," "UBI can't stop it." The rewrites are invitations to understand a dynamic. Each one says "here's something you probably haven't thought through" and then points to the tool. This is both more honest (a simulator can't prove the future) and more compelling (it respects the audience enough to let them figure it out).

### 5c. "Those are our findings" paragraph

**Current:**
> Those are our findings. But CrashLab isn't a black box that only outputs our conclusions...

This is actually the best paragraph on the entire site. Leave it exactly as-is. The "test it yourself" framing is CrashLab's single strongest credibility move.

### 5d. CrashLab + Mission for America connection

**Current:**
> CrashLab is the evidence. New Consensus's Mission for America is the policy framework. Together, they're an answer to the question everyone is asking and nobody has been willing to do the hard work to answer.

**Suggested:**
> CrashLab is the modeling tool — a way to think through the economics of AI displacement rigorously. New Consensus's Mission for America is the policy framework informed by what the simulator reveals. Explore the dynamics in CrashLab, then see how Mission for America applies them.

**Why:** "CrashLab is the evidence" overclaims — a simulator isn't evidence in the scientific sense, it's a tool for reasoning. "Nobody has been willing to do the hard work" is unnecessarily dismissive of everyone else. The rewrite is more precise about what each piece actually is.

---

## 6. How It Works / Explained Page (explained/page.tsx)

### 6a. Hero — fine as-is

"How the Economy Actually Works — and How AI Breaks It" is a strong title. The description is good.

### 6b. "The economy is a circle" — good

The plain-language explanation is genuinely clear and accessible. Keep it.

### 6c. "Why AI makes this harder" section

**Current opening:**
> Very soon, an AI is going to be able to do your job. All of it. Better than you do it. Maybe it already can.

**Suggested:**
> AI is getting capable very fast. Not just at narrow tasks — at the kind of broad, judgment-intensive work (accounting, marketing, customer service, legal research, software engineering) that used to be automation-proof. The question the simulator helps you explore isn't whether this will happen, but what the economic consequences look like under different policy responses.

**Why:** The original is punchy but it makes a definitive prediction that many readers will push back on. The rewrite makes the same point while framing CrashLab as a tool for exploring the consequences. It keeps the focus on "use the tool to understand the dynamics" rather than "believe our forecast."

**Second paragraph — current:**
> We've seen automation before. This time is different. The Great Depression eventually bottomed out because rebuilding still required human workers at every level. With AI, the professional managerial class will never work in the jobs they were trained for again.

**Suggested:**
> Previous waves of automation displaced workers from specific tasks while creating new categories of work. The critical difference with AI is generality — an AI system that can handle one knowledge task can typically handle many. The simulator lets you explore what happens when displaced workers can't simply move to new industries, because AI is already there too.

**Why:** "Will never work in the jobs they were trained for again" is a prediction stated as certainty. The rewrite describes the structural challenge and — again — points to the simulator as the tool for thinking it through.

### 6d. Rest of the page — strong

The stabilizers section, markets section, and simulation walkthrough are all well-done. Educational, clear, analytical. These are the sections that will give the site credibility. Don't change them.

---

## 7. Structural Suggestion: Reorder the Homepage

The current flow is:
1. Hero (conclusion-heavy)
2. Three futures cards
3. Core concepts (Scalable Human Equivalent, Demand Spiral)
4. "We did the math" (model description)
5. Bottom CTA (political speech)

**Suggested flow:**
1. Hero (question-driven: "has anyone actually thought this through?")
2. Core concepts (Scalable Human Equivalent, Demand Spiral) — **move up**
3. "A tool for thinking clearly about this" (what CrashLab is and why it exists)
4. Three categories of future — **move down, after the reader understands the dynamics**
5. Bottom CTA (invitation to explore, point to simulator)

**Why:** The current order assumes the reader already cares about the three futures. But the strongest content on the page is the core concepts section — the demand spiral explanation is genuinely compelling and educational. Lead with the *dynamics people haven't thought through*, explain why they matter, *then* present the three categories as the landscape of outcomes you discover when you explore those dynamics. This mirrors how good teaching works: establish the framework, then apply it.

---

## 8. Global Patterns to Watch For

### Replace throughout:
| Current | Suggested | Why |
|---------|-----------|-----|
| "UBI can't work" | "UBI runs into structural problems most people haven't considered" | Invites thinking, not belief |
| "the only path" | "the only category of scenario where the dynamics stabilize" | Describes what emerges from exploration, not a predetermined answer |
| "Nobody was doing X" | "Most people haven't thought through X" | Invites the reader in instead of dismissing others |
| "mathematically inevitable" | "a dynamic you can watch unfold in the simulator" | Points to the tool, not a verdict |
| "Our model shows X" | "The simulator illustrates how X works" | Illustration, not prediction |
| "the results are stark" | "the dynamics are surprising" or "the dynamics are harder to avoid than you'd think" | Discovery, not proclamation |
| ALL CAPS emphasis (e.g., "CRASH", "PERMANENT") | Regular emphasis or bold | Caps read as shouting, not analysis |
| "some jerks" / "hope they're feeling generous" | (remove or replace with analytical language) | Loses the serious audience instantly |

### Keep throughout:
- "Run the scenarios yourself" / "test it yourself" / "CrashLab is an open tool" — this is your best asset
- The specific numbers (1M households, 50K firms, $6T/yr cost) — specificity signals rigor
- The demand spiral explanation — genuinely clear and educational
- The UBI money-flow analysis — strong analytical content
- The public goods precedents (roads, GPS, Internet) — historically grounded
- Questions that teach: "Where does the money come from?" / "Who captures the gains?" / "What happens to the tax base?"

### New pattern — add throughout:
After making any substantive point, point back to the simulator. "The simulator lets you see this." "Explore this dynamic yourself." "Change the assumptions and see what happens." Every claim should lead to an invitation.

---

## Summary: What Changes and What Doesn't

**The argument doesn't change.** The three categories of future, the UBI critique, the case for public ownership — all of that stays. The substance is strong. And the tool's flexibility (presets + fully open-source configurability) is now a visible feature, not hidden behind a "three scenarios" frame.

**What changes is the fundamental claim about what CrashLab is.** Instead of:
> "We built a model that proves X. Here are our findings."

It becomes:
> "Most people haven't thought through the economics of this. We built a tool that lets you. Here's what we found surprising — but don't take our word for it."

**The previous version** of this document moved from "we know the answer" to "our model shows X." That was an improvement, but "our model shows X" is still making predictive claims that a simulator can't really support.

**This version** moves to "this tool illustrates dynamics that are hard to reason about without a model." That's:
- **More honest** — a simulator really is an illustrative tool, not a forecasting engine
- **More credible** — academics and journalists know the difference between a model and a proof
- **More compelling** — "you haven't thought this through, here's a tool to help" is a much stronger hook than "we already figured it out"
- **More respectful** — it treats the audience as people capable of understanding dynamics, not as people who need to be told what to think

The core rhetorical move is: **"Where does the money come from?"** That single question, applied to UBI, applied to "do nothing," applied to any policy response — is the most powerful thing CrashLab can offer. It's a question most people can't answer, and the simulator helps them answer it. That's the site's pitch.
