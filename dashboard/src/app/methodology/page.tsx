import Link from "next/link";
import {
  BookOpen,
  FileText,
  Users,
  Factory,
  Landmark,
  Banknote,
  TrendingUp,
  Home,
  ArrowRight,
  Github,
  Layers,
  Cpu,
  Calendar,
  GitBranch,
  Database,
  Target,
  Wallet,
  Globe,
  GraduationCap,
  Building2,
} from "lucide-react";

export default function MethodologyPage() {
  return (
    <div className="min-h-screen bg-[var(--nc-cream)]">
      {/* Hero */}
      <section className="bg-[var(--nc-dark)] text-white py-20">
        <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="inline-flex items-center gap-2 px-4 py-1.5 rounded-full text-sm font-medium mb-6 bg-white/10 border border-white/20">
            <FileText className="w-4 h-4" />
            <span>Methodology</span>
          </div>
          <h1 className="heading-display text-4xl md:text-5xl mb-6 max-w-4xl">
            How BigSim models the economy
          </h1>
          <p className="text-xl text-gray-300 max-w-3xl mb-8">
            BigSim is an agent-based macroeconomic simulator. Instead of assuming an idealized,
            frictionless economy, we encode observed real-world behavior in agents, institutions,
            and rules — then let macro outcomes emerge from the bottom up.
          </p>
          <div className="flex flex-wrap gap-4">
            <Link href="/registry" className="btn btn-primary flex items-center gap-2">
              <Database className="w-4 h-4" />
              Browse the Registry
            </Link>
            <a
              href="https://github.com/New-Consensus/bigsim"
              target="_blank"
              rel="noopener noreferrer"
              className="btn btn-outline border-white text-white hover:bg-white hover:text-[var(--nc-dark)] flex items-center gap-2"
            >
              <Github className="w-4 h-4" />
              Source Code
            </a>
          </div>
        </div>
      </section>

      {/* TOC */}
      <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8 py-12">
        <nav className="bg-white rounded-2xl shadow-sm p-6 mb-10 border border-[var(--color-border)]">
          <h2 className="font-semibold text-lg mb-4">On this page</h2>
          <div className="grid sm:grid-cols-2 gap-2 text-sm">
            <Anchor href="#why-abm">1. Why Agent-Based Modeling</Anchor>
            <Anchor href="#agents">2. The Agents</Anchor>
            <Anchor href="#time">3. Time &amp; Simulation Flow</Anchor>
            <Anchor href="#expectations">4. Expectations &amp; Perception</Anchor>
            <Anchor href="#parameters">5. Parameters &amp; Calibration</Anchor>
            <Anchor href="#historical">6. Historical Grounding</Anchor>
            <Anchor href="#scenarios">7. Scenario Testing</Anchor>
            <Anchor href="#architecture">8. Technical Architecture</Anchor>
            <Anchor href="#limitations">9. Limitations &amp; Transparency</Anchor>
          </div>
        </nav>

        <div className="space-y-16">
          {/* 1. Why ABM */}
          <Section id="why-abm" title="1. Why agent-based modeling" icon={<Target className="w-5 h-5" />}>
            <p>
              Most macroeconomic models used by governments and central banks are <strong>DSGE models</strong>{" "}
              (Dynamic Stochastic General Equilibrium). They assume a single &ldquo;representative agent&rdquo;
              who optimizes perfectly over an infinite time horizon. They&apos;re elegant, but they can&apos;t
              capture what we need:
            </p>
            <div className="grid md:grid-cols-2 gap-4 mt-5">
              <CompareCard
                title="DSGE Models"
                items={[
                  "One representative agent",
                  "Perfect rationality assumed",
                  "Equilibrium by construction",
                  "Can't model unemployment well",
                  "Distribution is invisible",
                ]}
                variant="muted"
              />
              <CompareCard
                title="Agent-Based (BigSim)"
                items={[
                  "Millions of individual agents",
                  "Bounded rationality, heuristics",
                  "Equilibrium is emergent (or not)",
                  "Unemployment arises naturally",
                  "Distributional effects visible",
                ]}
                variant="highlight"
              />
            </div>
            <p className="mt-5">
              When AI displaces 30% of jobs, the question isn&apos;t &ldquo;what happens to the representative
              agent&rdquo; — it&apos;s &ldquo;what happens to the truck driver, the copywriter, the bank teller, each
              in different cities with different savings and different options.&rdquo; That requires an
              agent-based model.
            </p>
          </Section>

          {/* 2. The Agents */}
          <Section id="agents" title="2. The agents" icon={<Users className="w-5 h-5" />}>
            <p className="mb-6">
              BigSim models the US economy through interacting agent types. Each agent has state
              (properties that change over time) and behavior (rules for how it acts each month).
              The model can run at reduced scale for faster iteration, or scale up to a full-size
              model of the US with millions of households and hundreds of millions of individuals.
            </p>

            <h3 className="text-lg font-semibold mt-8 mb-4">People</h3>
            <div className="grid sm:grid-cols-2 gap-4">
              <AgentCard icon={<Users className="w-5 h-5" />} name="Individuals" description="Each person has an age, education, occupation, wage, health status, credit score, and AI exposure risk. They earn wages, look for work, and make spending decisions based on their situation." />
              <AgentCard icon={<Home className="w-5 h-5" />} name="Households" description="Groups of individuals who share housing and pool finances. Households consume, save, invest, pay rent or mortgages, and respond to economic shocks as a unit." />
            </div>

            <h3 className="text-lg font-semibold mt-8 mb-4">Firms</h3>
            <div className="grid sm:grid-cols-2 gap-4">
              <AgentCard icon={<Factory className="w-5 h-5" />} name="Firms" description="Millions of firms distributed across 20+ NAICS industry sectors. They hire workers, produce goods, set prices, take loans, pay wages, and go bankrupt when they can't cover costs. Each firm has its own productivity level, workforce, and financial position." />
              <AgentCard icon={<Building2 className="w-5 h-5" />} name="Landlords &amp; REITs" description="From small individual landlords with a couple of rental units to institutional REITs with thousands. They set rents, manage vacancies, and face their own cash-flow pressures when tenants can't pay." />
            </div>

            <h3 className="text-lg font-semibold mt-8 mb-4">Financial system</h3>
            <div className="grid sm:grid-cols-2 gap-4">
              <AgentCard icon={<Banknote className="w-5 h-5" />} name="Commercial banks" description="A set of named large banks modeled individually (JPMorgan, Bank of America, etc.) based on real market share data — plus an aggregate community banking sector that represents the thousands of smaller local and regional banks." />
              <AgentCard icon={<Landmark className="w-5 h-5" />} name="Federal Reserve" description="A realistic central bank agent with historically grounded behavior (including patterns like the Greenspan put), crisis tools, and policy quirks observed in practice. Fed behavior is configurable per scenario, so you can run both historical replays and counterfactual policy regimes." />
            </div>

            <h3 className="text-lg font-semibold mt-8 mb-4">Government</h3>
            <div className="grid sm:grid-cols-2 gap-4">
              <AgentCard icon={<Landmark className="w-5 h-5" />} name="Federal government" description="Sets fiscal policy, runs transfer programs (unemployment insurance, SNAP, Social Security, EITC), collects federal taxes, issues debt, and applies regulatory settings. Budget deficits accumulate as national debt." />
              <AgentCard icon={<Building2 className="w-5 h-5" />} name="Local government" description="State and local taxation (property, sales, income), public services, and local spending. Separated from federal to capture the distinct fiscal dynamics and constraints faced by sub-national governments." />
            </div>

            <h3 className="text-lg font-semibold mt-8 mb-4">Markets &amp; institutions</h3>
            <div className="grid sm:grid-cols-2 lg:grid-cols-3 gap-4">
              <AgentCard icon={<TrendingUp className="w-5 h-5" />} name="Stock market" description="Tracks aggregate equity valuation, P/E ratios, bubble dynamics. Wealth effects flow to households." />
              <AgentCard icon={<Home className="w-5 h-5" />} name="Housing market" description="Tracks home prices, mortgage rates, foreclosures, rental vacancy rates. Connects to banks (mortgages), landlords (rental income), and households (shelter costs)." />
              <AgentCard icon={<Banknote className="w-5 h-5" />} name="MBS pools" description="Mortgage-backed securities that bundle residential mortgages into tradeable instruments. Connects bank origination to investor risk, with prepayment and default pass-through." />
              <AgentCard icon={<Wallet className="w-5 h-5" />} name="Pension &amp; retirement funds" description="DB and DC plans invest in stocks and bonds; losses cascade to retiree wealth and spending." />
              <AgentCard icon={<Users className="w-5 h-5" />} name="Gig economy" description="Platform-based work with independent contractors — lower benefits, higher flexibility, different labor dynamics than traditional employment." />
              <AgentCard icon={<Globe className="w-5 h-5" />} name="Foreign sector" description="Trade balance, capital flows, and foreign holdings of US debt. Intentionally coarse — a scope boundary rather than a claim that global dynamics are simple." />
              <AgentCard icon={<GraduationCap className="w-5 h-5" />} name="Universities &amp; education" description="Degree production, student debt, retraining capacity. Critical for modeling how displaced workers can (or can't) adapt." />
            </div>

            <p className="text-sm text-[var(--nc-dark-60)] mt-6">
              Agents are initialized from real data: BLS occupational employment statistics,
              NAICS industry counts, Census income distributions, Federal Reserve balance sheets,
              and FDIC banking data.{" "}
              <Link href="/registry?type=entity" className="text-[var(--nc-blue)] hover:underline">
                Browse all entities in the registry →
              </Link>
            </p>
          </Section>

          {/* 3. Time */}
          <Section id="time" title="3. Time &amp; simulation flow" icon={<Calendar className="w-5 h-5" />}>
            <p className="mb-5">
              The simulation runs in <strong>monthly time steps</strong>. Each month, every agent acts
              according to its rules. Within a time step, the system is solved simultaneously —
              all agents act based on the same snapshot of the world, and their actions are
              reconciled together. This avoids artifacts from arbitrary ordering and reflects how
              real economic activity unfolds concurrently.
            </p>
            <p className="mb-5">
              Each monthly step runs through 10 phases in order:
            </p>
            <div className="space-y-3">
              <ProcessCard
                title="1. Banking"
                text="Banks assess capital ratios, set lending rates, and process loan applications. The Fed sets monetary policy — interest rates, reserve requirements, and crisis tools like QE and bailouts. Credit conditions propagate to every other phase."
              />
              <ProcessCard
                title="2. Production"
                text="Firms decide how much to produce based on current workforce, capacity, inventory levels, and their expectations of future demand. Pricing is adaptive: firms use markups, competitive pressure, and sticky adjustment rules that reflect observed real-world behavior."
              />
              <ProcessCard
                title="3. Wages &amp; labor"
                text="Firms adjust their workforce — hiring when they expect growth, laying off when revenue falls. Workers search for jobs, weighing offers against their reservation wage. Wages respond to labor market tightness, firm ability to pay, bargaining power, and well-documented downward stickiness."
              />
              <ProcessCard
                title="4. Taxation"
                text="Federal and local governments collect income taxes, payroll taxes, property taxes, capital gains taxes, and corporate taxes. Tax structures are parameterized — brackets, rates, and deductions can change via policy events."
              />
              <ProcessCard
                title="5. Transfers"
                text="Government transfer programs distribute funds: unemployment insurance, SNAP, Social Security, EITC, and stimulus payments. Each program has its own eligibility rules and phase-in/phase-out rates."
              />
              <ProcessCard
                title="6. Housing &amp; goods"
                text="Home prices and rents respond to demand, interest rates, and inventory — with real-world frictions like price stickiness and financing constraints. Households consume goods based on income, wealth, and their marginal propensity to consume. Renters pay landlords; mortgage payments flow to banks and MBS pools."
              />
              <ProcessCard
                title="7. Profit &amp; investment"
                text="Firms calculate profits, pay dividends, and decide on capital investment. Stock prices respond to earnings, expectations, liquidity, and bubble/crash dynamics. Pension funds gain or lose value. Wealth effects feed back into consumption and confidence."
              />
              <ProcessCard
                title="8. Accounting close"
                text="All balance sheets update. Firms that can't cover costs enter insolvency. Banks absorb loan losses. Budget deficits accumulate as national debt."
              />
              <ProcessCard
                title="9. Events"
                text="Historical regime events and structural trends fire based on the simulation date — policy changes, crises, technology shocks. Each event modifies specific parameters through documented transmission mechanisms."
              />
              <ProcessCard
                title="10. Invariant check"
                text="The system verifies stock-flow consistency constraints: no money created or destroyed, all balance sheets balance, all flows have matching sources and sinks. Violations flag model bugs rather than silently corrupting results."
              />
            </div>
          </Section>

          {/* 4. Expectations */}
          <Section id="expectations" title="4. Expectations &amp; perception" icon={<TrendingUp className="w-5 h-5" />}>
            <p>
              A key feature of BigSim — and a core Keynesian insight — is that{" "}
              <strong>agents don&apos;t just respond to current conditions. They act on their
              expectations about the future.</strong> These expectations can be self-fulfilling:
            </p>
            <div className="grid md:grid-cols-2 gap-4 mt-5">
              <InfoCard title="Firm expectations">
                Firms don&apos;t just produce based on current orders. They form expectations
                about future demand based on recent trends, economy-wide signals, and their own
                sales history. A firm that <em>expects</em> a downturn may preemptively cut hiring —
                which reduces household income, which reduces demand, which confirms the expectation.
              </InfoCard>
              <InfoCard title="Consumer confidence">
                Households don&apos;t just spend based on current income. When people feel insecure
                about their jobs or the economy, they cut spending and increase savings — even before
                anything bad has actually happened to them. This precautionary behavior can amplify
                downturns.
              </InfoCard>
              <InfoCard title="Bank lending sentiment">
                Banks tighten lending standards when they perceive rising risk — even for creditworthy
                borrowers. This credit contraction can choke off investment and recovery precisely
                when the economy needs it most.
              </InfoCard>
              <InfoCard title="Why this matters">
                Standard economic models often treat expectations as &ldquo;rational&rdquo; —
                agents perfectly predict the future on average. BigSim uses adaptive, imperfect
                expectations: agents learn from the recent past, overreact to shocks, and can
                collectively create booms and busts through their own beliefs.
              </InfoCard>
            </div>
          </Section>

          {/* 5. Parameters */}
          <Section id="parameters" title="5. Parameters &amp; calibration" icon={<Layers className="w-5 h-5" />}>
            <p>
              BigSim has over 400 parameters that govern how agents behave, how markets adjust,
              and how institutions operate in practice. We prioritize empirical realism over
              theoretical elegance: parameters are chosen to match observed behavior, not to force
              textbook equilibrium conditions. These fall into several categories:
            </p>

            <div className="space-y-4 mt-5">
              <ParamCategory
                title="Empirical parameters"
                description="Values drawn directly from data — tax rates, wage distributions, industry employment shares, bank capital ratios. These have real-world benchmarks we can validate against."
                examples="Income tax brackets, FICA rate, SOC occupation distribution, NAICS industry GDP shares"
              />
              <ParamCategory
                title="Behavioral parameters"
                description="Coefficients that govern agent decision-making — how much do firms adjust prices when demand shifts? How quickly do unemployed workers lower their reservation wage? These are calibrated against observed macro behavior."
                examples="Marginal propensity to consume, wage adjustment speed, firm markup targets, hiring/firing thresholds"
              />
              <ParamCategory
                title="Historical events"
                description="Toggleable regime events — things that actually happened in the real economy. These can be turned on or off to test counterfactual histories: what if the 2008 bank bailout hadn't happened? What if the dot-com bubble hadn't burst?"
                examples="Tax Reform Act of 1986, dot-com crash, 2008 financial crisis, COVID pandemic, stock buyback legalization"
              />
              <ParamCategory
                title="Policy interventions"
                description="Specific policy choices that can be dialed up, dialed down, or replaced. These are the main experimental levers — the things you change to test 'what if' scenarios."
                examples="Earned Income Tax Credit, unemployment insurance duration, minimum wage, capital gains tax rate, stimulus payments"
              />
              <ParamCategory
                title="Structural parameters"
                description="Architectural features of the model — how many industries, how banks are structured, time step length. Changed less often but important for understanding model assumptions."
                examples="Number of industry sectors, bank count, simulation start year, scaling ratio"
              />
            </div>

            <p className="mt-5">
              All parameters are defined in YAML files that serve as the single source of truth.
              The simulation engine reads these directly — no hardcoded values in application code.
              Each parameter is documented with its source, plausible range, and audit status (green/yellow/red).
              This means anyone can inspect, question, or propose changes to any assumption the
              model makes.
            </p>

            <div className="mt-5 p-5 bg-blue-50 rounded-xl border border-blue-200">
              <p className="text-sm font-medium text-blue-900 mb-2">💡 Policy experiments you can run</p>
              <p className="text-sm text-blue-800">
                Because policies are just parameter configurations, you can test scenarios like:
                bailing out only banks vs. only homeowners vs. both during a housing crisis;
                replacing unemployment insurance with a universal basic income; changing how
                capital gains are taxed during an AI productivity boom. The model shows you
                not just aggregate GDP but who benefits and who gets hurt.
              </p>
            </div>
          </Section>

          {/* 6. Historical Grounding */}
          <Section id="historical" title="6. Historical grounding" icon={<TrendingUp className="w-5 h-5" />}>
            <p>
              To trust a model about the future, it needs to get the past right. BigSim is calibrated
              against US economic history from <strong>1986 to 2024</strong>, including:
            </p>
            <div className="grid md:grid-cols-2 gap-4 mt-5">
              <InfoCard title="Regime events">
                Tax reforms, financial deregulation (Glass-Steagall repeal), trade shocks (NAFTA, China WTO),
                the dot-com bubble, the 2008 financial crisis and its aftermath, the COVID pandemic,
                stimulus response, and central-bank reaction regimes (including backstop behavior)
                — each encoded with specific transmission mechanisms that describe how the event
                propagates through the model.
              </InfoCard>
              <InfoCard title="Structural trends">
                Declining union membership, rising housing costs, the shift from manufacturing to
                services, automation of blue-collar work, financialization of the economy, the
                growth of the gig economy, rising student debt — long-running parameter
                trajectories that shape the baseline.
              </InfoCard>
            </div>
            <p className="mt-5">
              Each regime event can be toggled on or off, enabling counterfactual analysis:
              <em> What if Glass-Steagall hadn&apos;t been repealed? What if the 2008 response had
              bailed out homeowners instead of banks? </em>
              These aren&apos;t just academic questions — they build intuition for how policy choices
              interact with economic structure.
            </p>
            <p className="mt-4">
              The model&apos;s job is to reproduce the broad shape of these 40 years. If it can track
              unemployment through the 2008 crisis and the COVID shock, we have more reason to trust
              its predictions about an AI displacement scenario.
            </p>
          </Section>

          {/* 7. Scenarios */}
          <Section id="scenarios" title="7. Scenario testing" icon={<GitBranch className="w-5 h-5" />}>
            <p className="mb-5">
              The point of BigSim isn&apos;t to predict one future — it&apos;s to compare
              possible futures under different policy choices. Every experiment follows the same
              structure:
            </p>
            <div className="bg-white rounded-xl border border-[var(--color-border)] p-6">
              <ol className="space-y-4">
                <li className="flex gap-4">
                  <span className="flex-shrink-0 w-8 h-8 rounded-full bg-[var(--nc-blue)] text-white flex items-center justify-center text-sm font-bold">1</span>
                  <div>
                    <p className="font-medium">Define a baseline</p>
                    <p className="text-sm text-[var(--nc-dark-70)]">Current policy settings, no intervention. This is the control.</p>
                  </div>
                </li>
                <li className="flex gap-4">
                  <span className="flex-shrink-0 w-8 h-8 rounded-full bg-[var(--nc-blue)] text-white flex items-center justify-center text-sm font-bold">2</span>
                  <div>
                    <p className="font-medium">Introduce a shock</p>
                    <p className="text-sm text-[var(--nc-dark-70)]">e.g., AI displaces 30% of white-collar jobs over 5 years.</p>
                  </div>
                </li>
                <li className="flex gap-4">
                  <span className="flex-shrink-0 w-8 h-8 rounded-full bg-[var(--nc-blue)] text-white flex items-center justify-center text-sm font-bold">3</span>
                  <div>
                    <p className="font-medium">Apply a policy response</p>
                    <p className="text-sm text-[var(--nc-dark-70)]">UBI, job guarantee, public investment, retraining programs, new tax structures — one at a time or in combination.</p>
                  </div>
                </li>
                <li className="flex gap-4">
                  <span className="flex-shrink-0 w-8 h-8 rounded-full bg-[var(--nc-blue)] text-white flex items-center justify-center text-sm font-bold">4</span>
                  <div>
                    <p className="font-medium">Compare trajectories</p>
                    <p className="text-sm text-[var(--nc-dark-70)]">Not just end-of-run numbers — the full path matters. How fast does unemployment spike? How quickly does recovery happen? Who gets left behind? Do cascading failures hit the banking system?</p>
                  </div>
                </li>
              </ol>
            </div>
            <p className="mt-5 text-sm text-[var(--nc-dark-60)]">
              All scenarios use fixed random seeds and identical run parameters so results are
              reproducible. The simulator is designed for <em>comparative</em> policy testing, not
              point predictions.
            </p>
          </Section>

          {/* 8. Architecture */}
          <Section id="architecture" title="8. Technical architecture" icon={<Cpu className="w-5 h-5" />}>
            <p className="mb-5">
              BigSim uses a <strong>declarative, data-driven architecture</strong>. The model&apos;s
              behavior is defined in YAML configuration files, not hardcoded in application logic.
              This makes the model transparent, auditable, and easy to experiment with.
            </p>
            <div className="bg-white rounded-xl border border-[var(--color-border)] p-5 font-mono text-sm overflow-x-auto mb-5">
              <pre className="text-[var(--nc-dark-70)]">{`┌─────────────────────────────────────────────────┐
│          Configuration Layer (YAML)              │
│  entities, rules, parameters, scenarios          │
└───────────────────────┬─────────────────────────┘
                        │
                        ▼
┌─────────────────────────────────────────────────┐
│          Simulation Engine (Julia)                │
│  Agent-based, monthly time steps                 │
│  Scales to millions of agents                    │
└───────────────────────┬─────────────────────────┘
                        │
                        ▼
┌─────────────────────────────────────────────────┐
│          Dashboard & Analysis (Next.js)           │
│  Registry browser, scenario comparison            │
└─────────────────────────────────────────────────┘`}</pre>
            </div>
            <div className="grid md:grid-cols-2 gap-4">
              <InfoCard title="Why Julia?">
                Julia combines Python-like ergonomics with compiled performance close to C.
                Its multiple dispatch system is a natural fit for agent-based models where
                different agent types share common interfaces but have distinct behavior.
                The prototype engine runs at scale with no GC pauses on the hot path.
              </InfoCard>
              <InfoCard title="Why declarative?">
                If you want to test &ldquo;what if wages were stickier downward?&rdquo; you should be
                able to change a YAML value, not edit compiled code. Declarative rules make the
                model accessible to economists, not just programmers.
              </InfoCard>
              <InfoCard title="Scaling">
                Useful results can be obtained from a scaled-down model (thousands of agents) that
                runs in seconds. But BigSim is being built with the capacity to simulate a full-scale
                model of the US — roughly 130 million households and over 330 million individuals — for
                maximum realism when it matters.
              </InfoCard>
              <InfoCard title="Open source">
                All code, data, and parameters are public on GitHub. We believe economic models
                used to inform policy should be transparent and reproducible. If you disagree with
                an assumption, you can see exactly where it lives and propose a change.
              </InfoCard>
            </div>
          </Section>

          {/* 9. Limitations */}
          <Section id="limitations" title="9. Limitations &amp; transparency" icon={<BookOpen className="w-5 h-5" />}>
            <p className="mb-5">
              We believe in being honest about what a model can and can&apos;t do. BigSim is not a
              crystal ball. Here&apos;s what to keep in mind:
            </p>
            <div className="space-y-3">
              <LimitationItem title="Models are simplifications">
                Every model makes choices about what to include and exclude. BigSim models the domestic
                US economy with separate federal and local government entities and a simplified
                foreign sector. It doesn&apos;t model individual states or cities. These are
                deliberate scope choices, not oversights.
              </LimitationItem>
              <LimitationItem title="Parameters are uncertain">
                Many of our parameters are calibrated from data, but some are estimated or
                borrowed from literature. We flag uncertainty levels explicitly and welcome
                challenges to any value.
              </LimitationItem>
              <LimitationItem title="Agent behavior is stylized">
                Real humans are more complex than any behavioral rule. Our agents use heuristics
                and adaptive expectations rather than full cognitive models.
                This is standard in ABM literature but worth remembering.
              </LimitationItem>
              <LimitationItem title="Comparative, not predictive">
                BigSim is designed to compare policy scenarios, not predict exact numbers. If
                scenario A shows 15% unemployment and scenario B shows 8%, the takeaway is the
                relative difference and the mechanisms that drive it — not that unemployment will be
                exactly 15%.
              </LimitationItem>
            </div>
          </Section>
        </div>

        {/* CTA */}
        <div className="mt-16 bg-[var(--nc-dark)] rounded-2xl p-8 text-white text-center">
          <h2 className="text-2xl font-bold mb-3">Help make this model better</h2>
          <p className="text-gray-400 mb-6 max-w-xl mx-auto">
            Browse the registry, review the parameters, or join the conversation. The more eyes
            on this, the more realistic it gets.
          </p>
          <div className="flex flex-wrap justify-center gap-4">
            <Link href="/registry" className="btn btn-primary inline-flex items-center gap-2">
              Browse the Registry <ArrowRight className="w-4 h-4" />
            </Link>
            <a
              href="https://github.com/New-Consensus/bigsim"
              target="_blank"
              rel="noopener noreferrer"
              className="btn btn-outline border-white text-white hover:bg-white hover:text-[var(--nc-dark)] inline-flex items-center gap-2"
            >
              <Github className="w-4 h-4" />
              GitHub
            </a>
          </div>
        </div>
      </div>
    </div>
  );
}

/* ---- Helper Components ---- */

function Anchor({ href, children }: { href: string; children: React.ReactNode }) {
  return (
    <a
      href={href}
      className="text-[var(--nc-dark-70)] hover:text-[var(--nc-blue)] transition rounded-md px-2 py-1 hover:bg-[var(--nc-smoke)]"
    >
      {children}
    </a>
  );
}

function Section({
  id,
  title,
  icon,
  children,
}: {
  id: string;
  title: string;
  icon: React.ReactNode;
  children: React.ReactNode;
}) {
  return (
    <section id={id} className="scroll-mt-24">
      <h2 className="text-2xl font-bold mb-4 flex items-center gap-2">
        <span className="text-[var(--nc-blue)]">{icon}</span>
        {title}
      </h2>
      <div className="text-[var(--nc-dark-70)] space-y-4">{children}</div>
    </section>
  );
}

function InfoCard({ title, children }: { title: string; children: React.ReactNode }) {
  return (
    <div className="bg-white rounded-xl border border-[var(--color-border)] p-4">
      <h3 className="font-semibold mb-2">{title}</h3>
      <p className="text-sm text-[var(--nc-dark-70)]">{children}</p>
    </div>
  );
}

function CompareCard({ title, items, variant }: { title: string; items: string[]; variant: "muted" | "highlight" }) {
  const bg = variant === "highlight" ? "bg-blue-50 border-blue-200" : "bg-gray-50 border-gray-200";
  const bullet = variant === "highlight" ? "text-green-600" : "text-gray-400";
  return (
    <div className={`rounded-xl border p-5 ${bg}`}>
      <h3 className="font-semibold mb-3">{title}</h3>
      <ul className="space-y-2 text-sm">
        {items.map((item, i) => (
          <li key={i} className="flex items-start gap-2">
            <span className={`mt-0.5 ${bullet}`}>{variant === "highlight" ? "✓" : "•"}</span>
            <span>{item}</span>
          </li>
        ))}
      </ul>
    </div>
  );
}

function AgentCard({ icon, name, description }: { icon: React.ReactNode; name: string; description: string }) {
  return (
    <div className="bg-white rounded-xl border border-[var(--color-border)] p-4">
      <div className="flex items-center gap-3 mb-2">
        <div className="w-8 h-8 rounded-lg bg-[var(--nc-smoke)] text-[var(--nc-blue)] flex items-center justify-center">
          {icon}
        </div>
        <h3 className="font-semibold text-sm">{name}</h3>
      </div>
      <p className="text-sm text-[var(--nc-dark-70)]">{description}</p>
    </div>
  );
}

function ProcessCard({ title, text }: { title: string; text: string }) {
  return (
    <div className="bg-white rounded-xl border border-[var(--color-border)] p-4">
      <h3 className="font-semibold mb-1">{title}</h3>
      <p className="text-sm text-[var(--nc-dark-70)]">{text}</p>
    </div>
  );
}

function ParamCategory({ title, description, examples }: { title: string; description: string; examples: string }) {
  return (
    <div className="bg-white rounded-xl border border-[var(--color-border)] p-5">
      <h3 className="font-semibold mb-2">{title}</h3>
      <p className="text-sm text-[var(--nc-dark-70)] mb-3">{description}</p>
      <p className="text-xs text-[var(--nc-dark-50)]">
        <span className="font-medium">Examples:</span> {examples}
      </p>
    </div>
  );
}

function LimitationItem({ title, children }: { title: string; children: React.ReactNode }) {
  return (
    <div className="bg-white rounded-xl border border-[var(--color-border)] p-4">
      <h3 className="font-semibold mb-1 text-sm">{title}</h3>
      <p className="text-sm text-[var(--nc-dark-70)]">{children}</p>
    </div>
  );
}
