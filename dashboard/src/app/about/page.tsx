'use client';

import Link from 'next/link';
import { useEffect, useRef } from 'react';

export default function AboutPage() {
  return (
    <div className="min-h-screen bg-slate-50">
      {/* Hero */}
      <div className="bg-gradient-to-br from-purple-800 to-indigo-900 text-white py-16">
        <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8">
          <h1 className="text-4xl font-bold mb-4">About CrashLab</h1>
          <p className="text-xl text-purple-200">
            Model architecture, circular flow diagrams, and how our simulation works under the hood.
          </p>
        </div>
      </div>

      <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8 py-12">
        <div className="space-y-16">
          
          {/* Mission */}
          <section>
            <h2 className="text-3xl font-bold text-slate-900 mb-6">Our Mission</h2>
            <div className="prose prose-slate max-w-none">
              <p className="text-lg">
                CrashLab exists to help humanity understand and prepare for AI-driven economic transitions.
                We believe the best way to avoid crisis is to understand the dynamics <em>before</em> they unfold.
              </p>
              <p>
                This project is part of <a href="https://newconsensus.com" target="_blank" rel="noopener noreferrer" className="text-purple-700 hover:underline">New Consensus</a>, 
                a think tank building the intellectual foundation for a new economic paradigm. Our 
                <a href="https://missionforamerica.com" target="_blank" rel="noopener noreferrer" className="text-purple-700 hover:underline"> Mission for America</a> proposes 
                specific policies to ensure prosperity is shared—and CrashLab helps us test those proposals.
              </p>
            </div>
          </section>

          {/* Circular Flow Diagram */}
          <section>
            <h2 className="text-3xl font-bold text-slate-900 mb-6">The Circular Flow of Money</h2>
            <p className="text-slate-700 mb-6">
              Our model implements a complete circular flow economy. Money flows between agents in a closed loop:
              households earn wages and spend them; firms receive revenue and pay it out as wages and dividends.
            </p>
            
            <div className="bg-white rounded-xl shadow-lg p-8">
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

    style Households fill:#3b82f6,color:#fff
    style Firms fill:#10b981,color:#fff
    style Government fill:#8b5cf6,color:#fff
    style Banks fill:#f59e0b,color:#fff
              `} />
            </div>
          </section>

          {/* Agent Interactions */}
          <section>
            <h2 className="text-3xl font-bold text-slate-900 mb-6">Agent Interactions</h2>
            <p className="text-slate-700 mb-6">
              Every step of the simulation, agents interact through markets. Here's how labor and goods markets work:
            </p>

            <div className="grid md:grid-cols-2 gap-6">
              <div className="bg-white rounded-xl shadow-lg p-6">
                <h3 className="font-bold text-lg mb-4 text-blue-700">Labor Market</h3>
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

              <div className="bg-white rounded-xl shadow-lg p-6">
                <h3 className="font-bold text-lg mb-4 text-green-700">Goods Market</h3>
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
          </section>

          {/* Production & Pricing */}
          <section>
            <h2 className="text-3xl font-bold text-slate-900 mb-6">Production & Pricing</h2>
            <p className="text-slate-700 mb-6">
              Firms produce using a Leontief (fixed proportions) technology and set prices with sticky adjustment:
            </p>

            <div className="bg-white rounded-xl shadow-lg p-8">
              <MermaidDiagram chart={`
flowchart LR
    subgraph Production
        L[Labor L] --> MIN
        K[Capital K] --> MIN
        MIN["min(L×A, K/κ)"] --> Y[Output Y]
    end
    
    subgraph Pricing
        W[Wage w] --> UC["Unit Cost<br/>w/A"]
        A[Productivity A] --> UC
        UC --> CP["Cost Price<br/>UC × (1+μ)"]
        MU[Markup μ] --> CP
        CP --> SP["Sticky Price<br/>3%/period adjustment"]
    end
    
    Y --> I[Inventory]
    I -->|"Sales"| REV[Revenue]
    REV --> PROFIT[Profit]
    
    PROFIT -.->|"Adjusts"| MU
    I -.->|"Adjusts"| MU
              `} />
            </div>
          </section>

          {/* Stability Mechanisms */}
          <section>
            <h2 className="text-3xl font-bold text-slate-900 mb-6">Stability Mechanisms</h2>
            <p className="text-slate-700 mb-6">
              These guardrails prevent economic death spirals in the simulation:
            </p>

            <div className="grid md:grid-cols-2 gap-6">
              <StabilityCard 
                title="Bank Recapitalization"
                icon="🏦"
                description="Government injects capital when bank capital goes negative or lending capacity falls below threshold. Prevents credit crunch spirals."
                triggers={["Capital < 0", "Lending capacity < $5,000", "Capital ratio < 10%"]}
              />
              <StabilityCard 
                title="Unemployment Insurance"
                icon="🛡️"
                description="Funded by 2% payroll tax. Pays 40% of average wage to unemployed. Maintains consumption floor."
                triggers={["Worker loses job", "Fund balance > 0"]}
              />
              <StabilityCard 
                title="Government Employment"
                icon="🏛️"
                description="Emergency hiring when unemployment exceeds 10%. Pays 60% of market wage. Capped at 30% of workforce."
                triggers={["Unemployment > 10%", "Active firms exist"]}
              />
              <StabilityCard 
                title="Debt Ceiling"
                icon="📊"
                description="Tiered fiscal brake: spending reduced as debt/GDP rises. Hard restructuring at 300%."
                triggers={["Debt > 80% GDP", "Debt > 100% GDP", "Debt > 300% GDP"]}
              />
            </div>
          </section>

          {/* Monthly Step Sequence */}
          <section>
            <h2 className="text-3xl font-bold text-slate-900 mb-6">Simulation Step Sequence</h2>
            <p className="text-slate-700 mb-6">
              Each simulated month runs through 18 ordered phases:
            </p>

            <div className="bg-white rounded-xl shadow-lg p-6">
              <div className="grid grid-cols-2 md:grid-cols-3 gap-3 text-sm">
                <PhaseCard num={1} name="Observation" desc="Collect metrics" />
                <PhaseCard num={2} name="Banking" desc="Pay interest" />
                <PhaseCard num={3} name="Credit" desc="Process loans" />
                <PhaseCard num={4} name="Investment" desc="Capital spending" />
                <PhaseCard num={5} name="Production" desc="Make goods" />
                <PhaseCard num="5e" name="Job Search" desc="Workers look" />
                <PhaseCard num="5f" name="Wage Posting" desc="Firms adjust" />
                <PhaseCard num={6} name="Wage Dynamics" desc="Market rates" />
                <PhaseCard num={7} name="Labor Market" desc="Hire/fire" />
                <PhaseCard num={8} name="Wage Payment" desc="Pay workers" />
                <PhaseCard num={9} name="Fiscal" desc="Collect taxes" />
                <PhaseCard num="9b" name="Housing" desc="Rent flows" />
                <PhaseCard num={10} name="Consumption" desc="Demand calc" />
                <PhaseCard num={11} name="Market Clear" desc="Transactions" />
                <PhaseCard num={12} name="Inventory" desc="Update targets" />
                <PhaseCard num={13} name="Profits" desc="Calculate P/L" />
                <PhaseCard num="13b" name="Dividends" desc="Distribute" />
                <PhaseCard num={14} name="Firm Dynamics" desc="Exit/entry" />
              </div>
            </div>
          </section>

          {/* Team / Links */}
          <section>
            <h2 className="text-3xl font-bold text-slate-900 mb-6">Get Involved</h2>
            <div className="grid md:grid-cols-3 gap-6">
              <LinkCard 
                icon="📦"
                title="Source Code"
                description="CrashLab is open source. View, fork, and contribute."
                href="https://github.com/exzackley/beforeit-sim"
              />
              <LinkCard 
                icon="🏛️"
                title="New Consensus"
                description="The think tank behind CrashLab. Building a new economic paradigm."
                href="https://newconsensus.com"
              />
              <LinkCard 
                icon="🇺🇸"
                title="Mission for America"
                description="Policy proposals for shared prosperity in the age of AI."
                href="https://missionforamerica.com"
              />
            </div>
          </section>

        </div>
      </div>
    </div>
  );
}

// Client-side Mermaid rendering component
function MermaidDiagram({ chart }: { chart: string }) {
  const containerRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    // Dynamically import mermaid on client side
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
      <div className="animate-pulse text-slate-500">Loading diagram...</div>
    </div>
  );
}

function StabilityCard({ title, icon, description, triggers }: { 
  title: string; 
  icon: string; 
  description: string; 
  triggers: string[];
}) {
  return (
    <div className="bg-white rounded-xl shadow p-6">
      <div className="flex items-center gap-2 mb-3">
        <span className="text-2xl">{icon}</span>
        <h3 className="font-bold text-lg text-slate-900">{title}</h3>
      </div>
      <p className="text-slate-700 text-sm mb-3">{description}</p>
      <div className="text-xs text-slate-600">
        <strong>Triggers:</strong>
        <ul className="mt-1 space-y-0.5">
          {triggers.map((t, i) => (
            <li key={i}>• {t}</li>
          ))}
        </ul>
      </div>
    </div>
  );
}

function PhaseCard({ num, name, desc }: { num: number | string; name: string; desc: string }) {
  return (
    <div className="bg-slate-50 rounded-lg p-3">
      <div className="flex items-center gap-2">
        <span className="bg-purple-600 text-white text-xs font-bold w-6 h-6 rounded flex items-center justify-center">
          {num}
        </span>
        <span className="font-medium text-slate-900">{name}</span>
      </div>
      <p className="text-xs text-slate-600 mt-1 ml-8">{desc}</p>
    </div>
  );
}

function LinkCard({ icon, title, description, href }: { icon: string; title: string; description: string; href: string }) {
  return (
    <a 
      href={href} 
      target="_blank" 
      rel="noopener noreferrer"
      className="block bg-white rounded-xl shadow p-6 hover:shadow-lg transition group"
    >
      <span className="text-4xl block mb-3">{icon}</span>
      <h3 className="font-bold text-lg text-slate-900 group-hover:text-purple-700 transition">{title}</h3>
      <p className="text-slate-700 text-sm mt-2">{description}</p>
    </a>
  );
}
