'use client';

import React from 'react';
import Link from 'next/link';
import { useEffect, useRef, useState } from 'react';
import { 
  RefreshCcw, 
  TrendingDown, 
  Shield, 
  Bot, 
  FlaskConical,
  Rocket,
  ArrowRight,
  Lightbulb,
  AlertTriangle,
  CheckCircle2,
  Users,
  Factory,
  Building2,
  Landmark,
  Wallet,
  ShoppingCart,
  Briefcase,
  Banknote,
  CircleDollarSign,
  Cog,
  Layers,
  ExternalLink
} from 'lucide-react';

export default function ExplainedPage() {
  return (
    <div className="min-h-screen bg-[var(--nc-cream)]">
      {/* Hero */}
      <div className="bg-gradient-to-br from-[var(--nc-dark)] to-[var(--nc-dark-80)] text-white py-20 relative overflow-hidden">
        <div className="absolute top-0 right-0 w-96 h-96 bg-[var(--nc-green)] opacity-5 rounded-full blur-3xl translate-x-1/2 -translate-y-1/2 pointer-events-none" />
        
        <div className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 relative z-10">
          <div className="inline-flex items-center gap-2 bg-[var(--nc-yellow)] text-[var(--nc-dark)] px-4 py-1.5 rounded-full text-sm font-bold uppercase tracking-wider mb-6">
            <FlaskConical className="w-4 h-4" />
            <span>How It Works</span>
          </div>
          <h1 className="heading-display text-4xl md:text-5xl mb-6 text-white">Simulate the Crash<br />Before It Happens</h1>
          <p className="text-xl text-gray-300 max-w-2xl">
            A plain-English guide to CrashLab's economic model. Understand how money flows, 
            what can go wrong, and why AI makes everything more urgent.
          </p>
        </div>
      </div>

      <div className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 py-16">
        <div className="space-y-20">
          
          {/* Section 1: The Circular Flow */}
          <Section icon={<RefreshCcw className="w-6 h-6" />} title="The Economy is a Circle" color="blue">
            <p className="text-lg text-[var(--nc-dark-70)] mb-8">
              Think of the economy as a big loop. Money changes hands as a means of 
              facilitating economic relationships and making things happen. Money is a tool 
              for collaboration and creation — as well as a means of exercising power.
            </p>

            <div className="bg-white rounded-2xl shadow-lg p-8 mb-8 border border-[var(--color-border)]">
              <CircularFlowDiagram />
            </div>

            <div className="grid md:grid-cols-2 gap-6 mb-8">
              <InfoCard icon={<Users className="w-5 h-5" />} title="Households (That's You)" color="blue">
                <ul className="space-y-2 text-[var(--nc-dark-70)]">
                  <li className="flex items-start gap-2"><ArrowRight className="w-4 h-4 mt-1 text-[var(--nc-blue)]" />You work for companies and earn wages</li>
                  <li className="flex items-start gap-2"><ArrowRight className="w-4 h-4 mt-1 text-[var(--nc-blue)]" />You use that money to buy things</li>
                  <li className="flex items-start gap-2"><ArrowRight className="w-4 h-4 mt-1 text-[var(--nc-blue)]" />Whatever you don't spend, you save</li>
                  <li className="flex items-start gap-2"><ArrowRight className="w-4 h-4 mt-1 text-[var(--nc-blue)]" />If you lose your job, you spend less</li>
                </ul>
              </InfoCard>
              
              <InfoCard icon={<Factory className="w-5 h-5" />} title="Firms (Companies)" color="green">
                <ul className="space-y-2 text-[var(--nc-dark-70)]">
                  <li className="flex items-start gap-2"><ArrowRight className="w-4 h-4 mt-1 text-[var(--nc-green)]" />They hire workers to make products</li>
                  <li className="flex items-start gap-2"><ArrowRight className="w-4 h-4 mt-1 text-[var(--nc-green)]" />They pay wages out of their revenue</li>
                  <li className="flex items-start gap-2"><ArrowRight className="w-4 h-4 mt-1 text-[var(--nc-green)]" />Their revenue comes from... you buying things!</li>
                  <li className="flex items-start gap-2"><ArrowRight className="w-4 h-4 mt-1 text-[var(--nc-green)]" />If nobody buys, they cut workers</li>
                </ul>
              </InfoCard>
            </div>

            <CalloutBox color="blue" icon={<Lightbulb className="w-6 h-6" />}>
              <strong>The key insight:</strong> Your spending is someone else's income. 
              When you buy a coffee, that money becomes wages for the barista, rent for 
              the shop, and profits for the owner—who then spend it on other things. 
              The money keeps moving.
            </CalloutBox>
          </Section>

          {/* Full Model Diagram */}
          <Section icon={<Layers className="w-6 h-6" />} title="The Complete Flow" color="violet">
            <p className="text-lg text-[var(--nc-dark-70)] mb-8">
              Our model implements a complete circular flow economy with households, firms, 
              government, and banks. Money flows between agents in a closed loop.
            </p>
            
            <div className="bg-white rounded-2xl shadow-lg p-8 border border-[var(--color-border)]">
              <MermaidDiagram chart={`
flowchart TB
    subgraph Households["👥 HOUSEHOLDS (1000)"]
        HH_wealth["Wealth/Savings"]
        HH_income["Total Income<br/>Wages + Dividends + Benefits"]
        HH_consumption["Consumption<br/>MPC × Income + 2% Wealth"]
    end
    
    subgraph Firms["🏭 FIRMS (100)"]
        F_revenue["Revenue"]
        F_cash["Cash"]
        F_wages["Wage Bill"]
        F_profits["Profits"]
    end
    
    subgraph Government["🏛️ GOVERNMENT"]
        G_taxes["Tax Revenue<br/>16% Income + 10% Corporate"]
        G_spending["Counter-cyclical<br/>Spending"]
    end
    
    subgraph Banks["🏦 BANKS"]
        B_deposits["Deposits"]
        B_loans["Loans (7%)"]
    end
    
    HH_income --> HH_wealth
    HH_wealth --> HH_consumption
    HH_consumption -->|"Buy goods"| F_revenue
    F_revenue --> F_cash
    F_cash -->|"Pay workers"| F_wages
    F_wages --> HH_income
    
    F_profits -->|"Dividends"| HH_income
    
    HH_income -->|"Taxes"| G_taxes
    G_spending --> F_revenue
    
    HH_wealth --> B_deposits
    B_loans --> F_cash

    style Households fill:#96a2ff,color:#fff
    style Firms fill:#00b061,color:#fff
    style Government fill:#7c3aed,color:#fff
    style Banks fill:#f9da49,color:#191818
              `} />
            </div>
          </Section>

          {/* Section 2: What Can Go Wrong */}
          <Section icon={<TrendingDown className="w-6 h-6" />} title="What Happens When the Circle Breaks" color="red">
            <p className="text-lg text-[var(--nc-dark-70)] mb-8">
              The circular flow can spiral downward. It starts small, but gets worse and worse.
            </p>

            <div className="bg-white rounded-2xl shadow-lg p-8 mb-8 border border-[var(--color-border)]">
              <SpiralDiagram />
            </div>

            <Scenario 
              title="The Demand Death Spiral"
              steps={[
                { icon: <Briefcase className="w-5 h-5" />, text: "Companies start cutting jobs (maybe due to AI, recession, etc.)" },
                { icon: <Wallet className="w-5 h-5" />, text: "Laid-off workers have no income" },
                { icon: <ShoppingCart className="w-5 h-5" />, text: "With no income, they stop buying things" },
                { icon: <TrendingDown className="w-5 h-5" />, text: "Companies see falling sales" },
                { icon: <AlertTriangle className="w-5 h-5" />, text: "Companies cut MORE jobs to stay profitable" },
                { icon: <RefreshCcw className="w-5 h-5" />, text: "Repeat until disaster" },
              ]}
            />

            <CalloutBox color="red" icon={<AlertTriangle className="w-6 h-6" />}>
              <strong>In our simulations:</strong> Without any policy intervention, the economy 
              spirals into collapse. Our simulator shows consistently that no settings of variables 
              can avoid crashes without social intervention. This is a mathematically inevitable 
              outcome when the spiral has nothing to stop it.
            </CalloutBox>
          </Section>

          {/* Markets Section */}
          <Section icon={<Cog className="w-6 h-6" />} title="How Markets Work" color="violet">
            <p className="text-lg text-[var(--nc-dark-70)] mb-8">
              Every step of the simulation, agents interact through markets. Here's how labor and goods markets work:
            </p>

            <div className="grid md:grid-cols-2 gap-6">
              <div className="bg-white rounded-2xl shadow-lg p-6 border border-[var(--color-border)]">
                <h3 className="font-bold text-lg mb-4 text-[var(--nc-blue)] flex items-center gap-2">
                  <Briefcase className="w-5 h-5" />
                  Labor Market
                </h3>
                <MermaidDiagram chart={`
flowchart TD
    W[👤 Worker] -->|"Search 3 firms"| M[Job Market]
    M -->|"Best wage offer"| W
    W -->|"Quit if 10% better"| W
    
    F[🏭 Firm] -->|"Post wage"| M
    F -->|"Hire/Fire"| W
    
    U[Unemployment Rate] -.->|"Affects"| F
    T[Turnover Rate] -.->|"Affects"| F
                `} />
              </div>

              <div className="bg-white rounded-2xl shadow-lg p-6 border border-[var(--color-border)]">
                <h3 className="font-bold text-lg mb-4 text-[var(--nc-green)] flex items-center gap-2">
                  <ShoppingCart className="w-5 h-5" />
                  Goods Market
                </h3>
                <MermaidDiagram chart={`
flowchart TD
    H[👥 Households] -->|"Spending"| GM[Goods Market]
    GM -->|"Logit allocation"| F[🏭 Firms]
    F -->|"Set prices"| GM
    
    I[Inventory] -.->|"Affects markup"| F
    P[Productivity] -.->|"Affects cost"| F
    
    F -->|"Produce"| I
    I -->|"Sells"| GM
                `} />
              </div>
            </div>
          </Section>

          {/* Section 3: Stabilizers */}
          <Section icon={<Shield className="w-6 h-6" />} title="What Stops the Spiral in Real Life" color="green">
            <p className="text-lg text-[var(--nc-dark-70)] mb-4">
              Neoliberal economics claims that economies can reach equilibrium without intervention—that 
              markets naturally self-correct. But in all observed capitalist societies, equilibrium doesn't 
              hold naturally. Government must intervene to prevent spirals.
            </p>

            <p className="text-lg text-[var(--nc-dark-70)] mb-8">
              In the real world, we have tools that automatically kick in to stop death spirals. 
              They're called <strong>"automatic stabilizers."</strong>
            </p>

            <div className="grid md:grid-cols-2 gap-6 mb-8">
              <StabilizerCard 
                icon={<Building2 className="w-5 h-5" />}
                title="Unemployment Insurance"
                description="When you lose your job, you still get some income. You keep spending (less, but not zero), which keeps money flowing."
                effect="Prevents spending from collapsing entirely"
              />
              <StabilizerCard 
                icon={<CircleDollarSign className="w-5 h-5" />}
                title="Progressive Taxation"
                description="When you earn less, you pay less tax. When companies lose money, they pay less tax. More money stays in people's pockets."
                effect="Automatic tax cut during hard times"
              />
              <StabilizerCard 
                icon={<Landmark className="w-5 h-5" />}
                title="Counter-Cyclical Spending"
                description="The government keeps spending even when the economy slows. This creates demand even when private demand falls."
                effect="Guaranteed floor on demand"
              />
              <StabilizerCard 
                icon={<Banknote className="w-5 h-5" />}
                title="Bank Recapitalization"
                description="Government injects capital when banks are struggling, preventing credit crunch spirals."
                effect="Keeps credit available"
              />
            </div>

            <CalloutBox color="green" icon={<CheckCircle2 className="w-6 h-6" />}>
              <strong>The key insight:</strong> These stabilizers don't prevent all recessions, 
              but they prevent the worst spirals. They're why the Great Recession didn't become 
              another Great Depression.
            </CalloutBox>
          </Section>

          {/* Section 4: The AI Challenge */}
          <Section icon={<Bot className="w-6 h-6" />} title="Why AI Makes This Harder" color="violet">
            <p className="text-lg text-[var(--nc-dark-70)] mb-8">
              AI creates a new kind of problem: massive productivity gains that may 
              happen faster than our stabilizers can handle; and that will replace human 
              workers and leave them without any means of future employment.
            </p>

            <Scenario 
              title="The AI Displacement Scenario"
              steps={[
                { icon: <Bot className="w-5 h-5" />, text: "AI becomes capable of doing many jobs cheaper and better" },
                { icon: <TrendingDown className="w-5 h-5" />, text: "Companies adopt AI rapidly (competition forces them to)" },
                { icon: <Users className="w-5 h-5" />, text: "Workers are displaced faster than ever before" },
                { icon: <AlertTriangle className="w-5 h-5" />, text: "Traditional stabilizers weren't designed for this speed" },
                { icon: <Lightbulb className="w-5 h-5" />, text: "What happens next depends on policy choices we make NOW" },
              ]}
            />

            <div className="bg-amber-50 rounded-2xl p-6 border-2 border-amber-200 mb-8">
              <h4 className="font-bold text-amber-800 mb-3 flex items-center gap-2">
                <AlertTriangle className="w-5 h-5" />
                Why AI is Different From Past Automation
              </h4>
              <ul className="space-y-3 text-amber-700 list-none">
                <li className="flex items-start gap-2"><span className="text-amber-500 mt-1">•</span><span><strong>Universal Capability:</strong> When AI can do anything a human can do with a screen and keyboard, new firms will be staffed by AI, not humans.</span></li>
                <li className="flex items-start gap-2"><span className="text-amber-500 mt-1">•</span><span><strong>Management Too:</strong> Even managers and CEOs are replaceable. Entire companies will be run by AI (with human owners).</span></li>
                <li className="flex items-start gap-2"><span className="text-amber-500 mt-1">•</span><span><strong>Physical Work:</strong> Physical labor remains but is also being automated. And with knowledge workers laid off, demand for physical goods crashes.</span></li>
                <li className="flex items-start gap-2"><span className="text-amber-500 mt-1">•</span><span><strong>The Uncertainty:</strong> We're not sure how fast this transition may be. But we ARE sure AI will eventually make knowledge workers fully replaceable.</span></li>
              </ul>
            </div>

            <CalloutBox color="blue" icon={<FlaskConical className="w-6 h-6" />}>
              <strong>That's why CrashLab exists:</strong> To let policymakers test different 
              interventions in simulation before implementing them in the real world. 
              What tax rates work? When should interventions trigger? What combinations are stable?
            </CalloutBox>
          </Section>

          {/* Section 5: How Our Model Works */}
          <Section icon={<FlaskConical className="w-6 h-6" />} title="How Our Simulation Works" color="yellow">
            <p className="text-lg text-[var(--nc-dark-70)] mb-8">
              CrashLab simulates an economy with individual "agents" making their own decisions. 
              Big patterns emerge from millions of small interactions.
            </p>

            <div className="bg-white rounded-2xl shadow-lg p-8 mb-8 border border-[var(--color-border)]">
              <h4 className="font-semibold text-lg mb-6">A Month in the Simulated Economy</h4>
              <div className="space-y-4">
                <SimStep number={1} title="Morning: Production">
                  Firms decide how much to produce based on what they expect to sell.
                  They make products and add them to inventory.
                </SimStep>
                <SimStep number={2} title="Midday: Labor Market">
                  Firms hire or fire workers based on their production needs.
                  Workers accept jobs that pay more than their "reservation wage."
                </SimStep>
                <SimStep number={3} title="Afternoon: Wages Paid">
                  Employed workers receive their wages.
                  Unemployed workers receive benefits (if any).
                </SimStep>
                <SimStep number={4} title="Evening: Shopping">
                  Households decide how much to spend (based on their income and wealth).
                  They buy from firms with better prices.
                </SimStep>
                <SimStep number={5} title="Night: Accounting">
                  Firms count up profits or losses.
                  Banks handle loans and payments.
                  Government collects taxes and makes transfers.
                </SimStep>
              </div>
            </div>

            <p className="text-[var(--nc-dark-70)] mb-6">
              Every household and every firm makes its own decisions. There's no central planner 
              telling them what to do. The unemployment rate, GDP, inflation—these all <em>emerge</em> from 
              the interactions, just like in a real economy.
            </p>

            <Link 
              href="/methodology" 
              className="inline-flex items-center gap-2 text-[var(--nc-blue)] font-semibold hover:text-[var(--nc-violet)] transition"
            >
              Want the technical details? Read our Methodology 
              <ArrowRight className="w-4 h-4" />
            </Link>
          </Section>

          {/* Section 6: What Can You Do */}
          <Section icon={<Rocket className="w-6 h-6" />} title="What You Can Do" color="yellow">
            <div className="grid md:grid-cols-3 gap-6">
              <ActionCard 
                icon={<FlaskConical className="w-6 h-6" />}
                title="Run the Simulator"
                description="See the dynamics yourself. Watch how policy changes affect outcomes."
                link="/simulate"
                linkText="Launch Simulator"
                color="yellow"
              />
              <ActionCard 
                icon={<Cog className="w-6 h-6" />}
                title="Dive Deeper"
                description="Read the technical methodology if you want to understand (or challenge) our model."
                link="/methodology"
                linkText="Read Methodology"
                color="blue"
              />
              <ActionCard 
                icon={<ExternalLink className="w-6 h-6" />}
                title="Share & Discuss"
                description="Help policymakers and citizens understand what's coming."
                link="https://newconsensus.com"
                linkText="Visit New Consensus"
                color="green"
                external
              />
            </div>
          </Section>

        </div>
      </div>
    </div>
  );
}

// Client-side Mermaid rendering component
function MermaidDiagram({ chart }: { chart: string }) {
  const containerRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    import('mermaid').then((mermaid) => {
      mermaid.default.initialize({
        startOnLoad: false,
        theme: 'default',
        flowchart: {
          useMaxWidth: true,
          htmlLabels: true,
        },
      });

      if (containerRef.current) {
        const id = `mermaid-${Math.random().toString(36).substr(2, 9)}`;
        mermaid.default.render(id, chart.trim()).then(({ svg }) => {
          if (containerRef.current) {
            containerRef.current.innerHTML = svg;
          }
        }).catch((err) => {
          console.error('Mermaid render error:', err);
          if (containerRef.current) {
            containerRef.current.innerHTML = `<pre class="text-sm text-red-600">Diagram error: ${err.message}</pre>`;
          }
        });
      }
    });
  }, [chart]);

  return (
    <div 
      ref={containerRef} 
      className="mermaid-container flex justify-center items-center min-h-[200px]"
    >
      <div className="animate-pulse text-[var(--nc-dark-50)]">Loading diagram...</div>
    </div>
  );
}

function Section({ icon, title, children, color }: { icon: React.ReactNode; title: string; children: React.ReactNode; color: string }) {
  const colorMap: Record<string, string> = {
    blue: 'bg-[var(--nc-blue)]',
    green: 'bg-[var(--nc-green)]',
    red: 'bg-[var(--nc-red)]',
    violet: 'bg-[var(--nc-violet)]',
    yellow: 'bg-[var(--nc-yellow)]'
  };
  const iconColorMap: Record<string, string> = {
    blue: '#3b82f6',
    green: '#22c55e',
    red: '#ee392e',
    violet: '#7c3aed',
    yellow: '#191818'
  };

  return (
    <section className="scroll-mt-20">
      <div className="flex items-center gap-4 mb-8">
        <div className={`w-14 h-14 ${colorMap[color]} bg-opacity-15 rounded-2xl flex items-center justify-center`}>
          {React.cloneElement(icon as React.ReactElement, { style: { color: iconColorMap[color] } })}
        </div>
        <h2 className="text-2xl md:text-3xl font-bold text-[var(--nc-dark)]">{title}</h2>
      </div>
      {children}
    </section>
  );
}

function InfoCard({ icon, title, children, color }: { icon: React.ReactNode; title: string; children: React.ReactNode; color: string }) {
  const colorMap: Record<string, string> = {
    blue: 'text-[var(--nc-blue)]',
    green: 'text-[var(--nc-green)]',
  };

  return (
    <div className="card">
      <div className="flex items-center gap-3 mb-4">
        <div className={colorMap[color]}>{icon}</div>
        <h3 className="font-semibold text-lg">{title}</h3>
      </div>
      {children}
    </div>
  );
}

function CalloutBox({ color, icon, children }: { color: 'blue' | 'red' | 'green'; icon: React.ReactNode; children: React.ReactNode }) {
  const colors = {
    blue: 'bg-blue-50 border-[var(--nc-blue)] text-blue-800',
    red: 'bg-red-50 border-[var(--nc-red)] text-red-800',
    green: 'bg-green-50 border-[var(--nc-green)] text-green-800',
  };
  return (
    <div className={`rounded-2xl p-6 border-2 ${colors[color]}`}>
      <div className="flex gap-4">
        <div className="shrink-0 mt-1">{icon}</div>
        <div>{children}</div>
      </div>
    </div>
  );
}

function Scenario({ title, steps }: { title: string; steps: { icon: React.ReactNode; text: string }[] }) {
  return (
    <div className="bg-[var(--nc-smoke)] rounded-2xl p-6 mb-8">
      <h4 className="font-semibold text-lg mb-6">{title}</h4>
      <div className="space-y-4">
        {steps.map((step, i) => (
          <div key={i} className="flex items-start gap-4">
            <div className="w-10 h-10 bg-white rounded-xl flex items-center justify-center shrink-0 shadow-sm text-[var(--nc-dark-70)]">
              {step.icon}
            </div>
            <div className="flex items-center gap-3 pt-2">
              <span className="bg-[var(--nc-dark)] text-white px-2.5 py-0.5 rounded text-sm font-bold">
                {i + 1}
              </span>
              <span className="text-[var(--nc-dark-70)]">{step.text}</span>
            </div>
          </div>
        ))}
      </div>
    </div>
  );
}

function StabilizerCard({ icon, title, description, effect }: { icon: React.ReactNode; title: string; description: string; effect: string }) {
  return (
    <div className="card">
      <div className="flex items-center gap-3 mb-3">
        <div className="text-[var(--nc-green)]">{icon}</div>
        <h4 className="font-semibold">{title}</h4>
      </div>
      <p className="text-[var(--nc-dark-70)] text-sm mb-3">{description}</p>
      <p className="text-[var(--nc-green)] text-sm font-medium flex items-center gap-1">
        <ArrowRight className="w-4 h-4" /> {effect}
      </p>
    </div>
  );
}

function SimStep({ number, title, children }: { number: number; title: string; children: React.ReactNode }) {
  return (
    <div className="flex gap-4">
      <div className="w-10 h-10 bg-[var(--nc-yellow)] text-[var(--nc-dark)] rounded-xl flex items-center justify-center font-bold shrink-0">
        {number}
      </div>
      <div className="pt-1">
        <h5 className="font-semibold">{title}</h5>
        <p className="text-[var(--nc-dark-70)] text-sm">{children}</p>
      </div>
    </div>
  );
}

function ActionCard({ icon, title, description, link, linkText, color, external }: { 
  icon: React.ReactNode;
  title: string; 
  description: string; 
  link: string; 
  linkText: string;
  color: string;
  external?: boolean;
}) {
  const colorMap: Record<string, string> = {
    yellow: 'bg-[var(--nc-yellow)] text-[var(--nc-dark)]',
    blue: 'bg-[var(--nc-blue)] text-white',
    green: 'bg-[var(--nc-green)] text-white',
  };
  const iconColorMap: Record<string, string> = {
    yellow: 'text-[var(--nc-dark)]',
    blue: 'text-[var(--nc-blue)]',
    green: 'text-[var(--nc-green)]',
  };
  
  const LinkComponent = external ? 'a' : Link;
  const extraProps = external ? { target: '_blank', rel: 'noopener noreferrer' } : {};
  
  return (
    <div className="card flex flex-col">
      <div className={`w-12 h-12 ${colorMap[color]} bg-opacity-15 rounded-xl flex items-center justify-center mb-4 ${iconColorMap[color]}`}>
        {icon}
      </div>
      <h4 className="font-semibold text-lg mb-2">{title}</h4>
      <p className="text-[var(--nc-dark-70)] text-sm mb-4 flex-grow">{description}</p>
      <LinkComponent 
        href={link} 
        className={`${colorMap[color]} px-4 py-3 rounded-lg font-semibold text-center transition hover:opacity-90`}
        {...extraProps}
      >
        {linkText} {external && '↗'}
      </LinkComponent>
    </div>
  );
}

function CircularFlowDiagram() {
  return (
    <div className="text-center">
      <svg viewBox="0 0 500 300" className="w-full max-w-lg mx-auto">
        {/* Households */}
        <rect x="30" y="110" width="140" height="80" rx="12" fill="#96a2ff" />
        <text x="100" y="140" textAnchor="middle" fill="white" fontSize="14" fontWeight="bold">👥 Households</text>
        <text x="100" y="160" textAnchor="middle" fill="white" fontSize="11">Workers & Consumers</text>
        
        {/* Firms */}
        <rect x="330" y="110" width="140" height="80" rx="12" fill="#00b061" />
        <text x="400" y="140" textAnchor="middle" fill="white" fontSize="14" fontWeight="bold">🏭 Firms</text>
        <text x="400" y="160" textAnchor="middle" fill="white" fontSize="11">Producers & Employers</text>
        
        {/* Top arrow - Wages */}
        <path d="M 330 120 Q 250 40 170 120" fill="none" stroke="#96a2ff" strokeWidth="4" markerEnd="url(#arrowBlue3)"/>
        <text x="250" y="50" textAnchor="middle" fill="#96a2ff" fontSize="13" fontWeight="bold">💰 Wages</text>
        
        {/* Bottom arrow - Spending */}
        <path d="M 170 180 Q 250 260 330 180" fill="none" stroke="#00b061" strokeWidth="4" markerEnd="url(#arrowGreen3)"/>
        <text x="250" y="250" textAnchor="middle" fill="#00b061" fontSize="13" fontWeight="bold">🛒 Spending</text>
        
        {/* Side labels */}
        <text x="250" y="95" textAnchor="middle" fill="#7f7a7a" fontSize="10">Pay for work</text>
        <text x="250" y="210" textAnchor="middle" fill="#7f7a7a" fontSize="10">Buy goods</text>
        
        <defs>
          <marker id="arrowBlue3" markerWidth="10" markerHeight="7" refX="9" refY="3.5" orient="auto">
            <polygon points="0 0, 10 3.5, 0 7" fill="#96a2ff" />
          </marker>
          <marker id="arrowGreen3" markerWidth="10" markerHeight="7" refX="9" refY="3.5" orient="auto">
            <polygon points="0 0, 10 3.5, 0 7" fill="#00b061" />
          </marker>
        </defs>
      </svg>
      <p className="text-sm text-[var(--nc-dark-50)] mt-4">
        Money flows from firms to households as wages, then back to firms as spending.
        The circle keeps society working and surviving.
      </p>
    </div>
  );
}

function SpiralDiagram() {
  const [isOpen, setIsOpen] = useState(false);
  const [isMobile, setIsMobile] = useState(false);

  useEffect(() => {
    const checkMobile = () => setIsMobile(window.innerWidth < 768);
    checkMobile();
    window.addEventListener('resize', checkMobile);
    return () => window.removeEventListener('resize', checkMobile);
  }, []);

  useEffect(() => {
    if (isOpen) {
      document.body.style.overflow = 'hidden';
    } else {
      document.body.style.overflow = '';
    }
    return () => { document.body.style.overflow = ''; };
  }, [isOpen]);

  useEffect(() => {
    const handleEscape = (e: KeyboardEvent) => {
      if (e.key === 'Escape' && isOpen) setIsOpen(false);
    };
    document.addEventListener('keydown', handleEscape);
    return () => document.removeEventListener('keydown', handleEscape);
  }, [isOpen]);

  const SpiralSvg = ({ className = '' }: { className?: string }) => (
    <svg viewBox="-20 0 500 320" className={`overflow-visible ${className}`}>
      {/* Spiral path */}
      <path 
        d="M 320 50 Q 350 100 320 150 Q 290 200 250 180 Q 210 160 210 120 Q 210 80 250 60 Q 290 40 320 50" 
        fill="none" 
        stroke="#ee392e" 
        strokeWidth="3"
        strokeDasharray="5,5"
      />
      <path 
        d="M 250 60 Q 210 50 170 80 Q 130 110 150 150 Q 170 190 130 200 Q 90 210 70 180" 
        fill="none" 
        stroke="#ee392e" 
        strokeWidth="3"
      />
      
      {/* Labels - repositioned with proper margins */}
      <text x="310" y="35" fill="#ee392e" fontSize="12" fontWeight="bold">Job Cuts</text>
      <text x="345" y="160" fill="#ee392e" fontSize="12" fontWeight="bold">Less Income</text>
      <text x="120" y="55" fill="#ee392e" fontSize="12" fontWeight="bold">Less Spending</text>
      <text x="5" y="230" fill="#ee392e" fontSize="12" fontWeight="bold">Lower Demand</text>
      
      {/* Center - the bad equilibrium */}
      <circle cx="70" cy="160" r="45" fill="#fee2e2" stroke="#ee392e" strokeWidth="2" />
      <text x="70" y="152" textAnchor="middle" fill="#dc2626" fontSize="11" fontWeight="bold">High</text>
      <text x="70" y="168" textAnchor="middle" fill="#dc2626" fontSize="11" fontWeight="bold">Unemployment</text>
      
      {/* Arrow showing spiral direction */}
      <path d="M 310 100 L 330 100 L 320 115 Z" fill="#ee392e" />
    </svg>
  );

  return (
    <div className="text-center overflow-visible">
      <div 
        onClick={isMobile ? () => setIsOpen(true) : undefined}
        className={`relative ${isMobile ? 'cursor-pointer' : ''}`}
      >
        <SpiralSvg className="w-full max-w-lg mx-auto" />
        
        {/* Tap to expand hint on mobile */}
        {isMobile && (
          <div className="absolute bottom-2 right-2 bg-black/60 text-white text-xs px-2 py-1 rounded-full flex items-center gap-1">
            <svg className="w-3 h-3" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M4 8V4m0 0h4M4 4l5 5m11-1V4m0 0h-4m4 0l-5 5M4 16v4m0 0h4m-4 0l5-5m11 5l-5-5m5 5v-4m0 4h-4" />
            </svg>
            Tap to expand
          </div>
        )}
      </div>
      
      <p className="text-sm text-[var(--nc-dark-50)] mt-4">
        The demand death spiral: each round of job cuts leads to less spending, 
        which leads to more job cuts, until the economy settles at a high-unemployment equilibrium.
      </p>

      {/* Fullscreen Modal */}
      {isOpen && (
        <div 
          className="fixed inset-0 z-50 flex items-center justify-center"
          role="dialog"
          aria-modal="true"
          aria-label="Spiral diagram fullscreen view"
        >
          <div className="absolute inset-0 bg-black/90" onClick={() => setIsOpen(false)} />
          
          <button
            onClick={() => setIsOpen(false)}
            className="absolute top-4 right-4 z-10 bg-white/10 hover:bg-white/20 text-white p-2 rounded-full transition-colors"
            aria-label="Close fullscreen"
          >
            <svg className="w-6 h-6" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M6 18L18 6M6 6l12 12" />
            </svg>
          </button>

          <div className="relative w-full h-full flex items-center justify-center p-8">
            <div className="bg-white rounded-lg p-6 shadow-2xl max-w-2xl w-full">
              <SpiralSvg className="w-full" />
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
