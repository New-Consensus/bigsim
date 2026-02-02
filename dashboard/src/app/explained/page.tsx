'use client';

import Link from 'next/link';
import { useState } from 'react';

export default function ExplainedPage() {
  return (
    <div className="min-h-screen bg-slate-50">
      {/* Hero */}
      <div className="bg-gradient-to-br from-emerald-700 to-teal-800 text-white py-16">
        <div className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8">
          <h1 className="text-4xl font-bold mb-4">How the Economy Works</h1>
          <p className="text-xl text-emerald-100">
            A plain-English guide to CrashLab's economic model. No jargon, just understanding.
          </p>
        </div>
      </div>

      <div className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 py-12">
        <div className="space-y-16">
          
          {/* Section 1: The Circular Flow */}
          <Section id="circular-flow" icon="🔄" title="The Economy is a Circle">
            <p className="text-lg text-slate-600 mb-6">
              Think of the economy as a big loop. Money flows around and around, 
              keeping everyone connected.
            </p>

            <div className="bg-white rounded-xl shadow-lg p-8 mb-8">
              <CircularFlowDiagram />
            </div>

            <div className="grid md:grid-cols-2 gap-8">
              <InfoCard icon="👥" title="Households (That's You)">
                <ul className="space-y-2 text-slate-600">
                  <li>• You work for companies and earn wages</li>
                  <li>• You use that money to buy things</li>
                  <li>• Whatever you don't spend, you save</li>
                  <li>• If you lose your job, you spend less</li>
                </ul>
              </InfoCard>
              
              <InfoCard icon="🏭" title="Firms (Companies)">
                <ul className="space-y-2 text-slate-600">
                  <li>• They hire workers to make products</li>
                  <li>• They pay wages out of their revenue</li>
                  <li>• Their revenue comes from... you buying things!</li>
                  <li>• If nobody buys, they cut workers</li>
                </ul>
              </InfoCard>
            </div>

            <CalloutBox color="blue" icon="💡">
              <strong>The key insight:</strong> Your spending is someone else's income. 
              When you buy a coffee, that money becomes wages for the barista, rent for 
              the shop, and profits for the owner—who then spend it on other things. 
              The money keeps moving.
            </CalloutBox>
          </Section>

          {/* Section 2: What Can Go Wrong */}
          <Section id="demand-spiral" icon="📉" title="What Happens When the Circle Breaks">
            <p className="text-lg text-slate-600 mb-6">
              The circular flow can spiral downward. It starts small, but gets worse and worse.
            </p>

            <div className="bg-white rounded-xl shadow-lg p-6 mb-8">
              <SpiralDiagram />
            </div>

            <Scenario 
              title="The Demand Death Spiral"
              steps={[
                { icon: "💼", text: "Companies start cutting jobs (maybe due to AI, recession, etc.)" },
                { icon: "💸", text: "Laid-off workers have no income" },
                { icon: "🛒", text: "With no income, they stop buying things" },
                { icon: "📊", text: "Companies see falling sales" },
                { icon: "✂️", text: "Companies cut MORE jobs to stay profitable" },
                { icon: "🔄", text: "Repeat until disaster" },
              ]}
            />

            <CalloutBox color="red" icon="⚠️">
              <strong>In our simulations:</strong> Without any policy intervention, the economy 
              naturally settles at around 56% unemployment. Not because anything is "broken," 
              but because this is a mathematically stable point when the spiral has nothing to stop it.
            </CalloutBox>
          </Section>

          {/* Section 3: What Stops the Spiral */}
          <Section id="stabilizers" icon="🛡️" title="What Stops the Spiral in Real Life">
            <p className="text-lg text-slate-600 mb-6">
              In the real world, we have tools that automatically kick in to stop death spirals. 
              They're called "automatic stabilizers."
            </p>

            <div className="grid md:grid-cols-2 gap-6 mb-8">
              <StabilizerCard 
                icon="🏥"
                title="Unemployment Insurance"
                description="When you lose your job, you still get some income. You keep spending (less, but not zero), which keeps money flowing."
                effect="Prevents spending from collapsing entirely"
              />
              <StabilizerCard 
                icon="💳"
                title="Progressive Taxes"
                description="When you earn less, you pay less tax. When companies lose money, they pay less tax. More money stays in people's pockets."
                effect="Automatic tax cut during hard times"
              />
              <StabilizerCard 
                icon="🏛️"
                title="Government Spending"
                description="The government keeps spending even when the economy slows. This creates demand even when private demand falls."
                effect="Guaranteed floor on demand"
              />
              <StabilizerCard 
                icon="🏦"
                title="Central Bank"
                description="Can lower interest rates to encourage borrowing and spending, and provide emergency loans to keep money flowing."
                effect="Keeps credit available"
              />
            </div>

            <CalloutBox color="green" icon="✅">
              <strong>The key insight:</strong> These stabilizers don't prevent all recessions, 
              but they prevent the worst spirals. They're why the Great Recession didn't become 
              another Great Depression.
            </CalloutBox>
          </Section>

          {/* Section 4: The AI Challenge */}
          <Section id="ai-challenge" icon="🤖" title="Why AI Makes This Harder">
            <p className="text-lg text-slate-600 mb-6">
              AI creates a new kind of problem: massive productivity gains that could 
              happen faster than our stabilizers can handle.
            </p>

            <Scenario 
              title="The AI Displacement Scenario"
              steps={[
                { icon: "🤖", text: "AI becomes capable of doing many jobs cheaper and better" },
                { icon: "📈", text: "Companies adopt AI rapidly (competition forces them to)" },
                { icon: "👥", text: "Workers are displaced faster than ever before" },
                { icon: "⏰", text: "Traditional stabilizers weren't designed for this speed" },
                { icon: "❓", text: "What happens next depends on policy choices we make NOW" },
              ]}
            />

            <div className="bg-amber-50 rounded-xl p-6 border border-amber-200 mb-8">
              <h4 className="font-bold text-amber-800 mb-3">Why "Tax Robots for UBI" Might Not Be Enough</h4>
              <ul className="space-y-2 text-amber-700">
                <li>• <strong>Timing:</strong> By the time unemployment is visible, the spiral may be advanced</li>
                <li>• <strong>Politics:</strong> Getting policy consensus takes years; AI moves in months</li>
                <li>• <strong>Scale:</strong> The numbers may be bigger than current tax systems can handle</li>
                <li>• <strong>Meaning:</strong> UBI provides income, but not purpose or community</li>
              </ul>
            </div>

            <CalloutBox color="blue" icon="🔬">
              <strong>That's why CrashLab exists:</strong> To let policymakers test different 
              interventions in simulation before implementing them in the real world. 
              What tax rates work? When should interventions trigger? What combinations are stable?
            </CalloutBox>
          </Section>

          {/* Section 5: How Our Model Works */}
          <Section id="model" icon="🧪" title="How Our Simulation Works">
            <p className="text-lg text-slate-600 mb-6">
              CrashLab simulates an economy with individual "agents" making their own decisions. 
              Big patterns emerge from millions of small interactions.
            </p>

            <div className="bg-white rounded-xl shadow-lg p-6 mb-8">
              <h4 className="font-semibold text-lg mb-4">A Month in the Simulated Economy</h4>
              <div className="space-y-3">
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

            <p className="text-slate-600 mb-4">
              Every household and every firm makes its own decisions. There's no central planner 
              telling them what to do. The unemployment rate, GDP, inflation—these all <em>emerge</em> from 
              the interactions, just like in a real economy.
            </p>

            <Link 
              href="/methodology" 
              className="inline-flex items-center gap-2 text-emerald-700 font-medium hover:text-emerald-800"
            >
              Want the technical details? Read our Methodology →
            </Link>
          </Section>

          {/* Section 6: What Can You Do */}
          <Section id="action" icon="🚀" title="What You Can Do">
            <div className="grid md:grid-cols-3 gap-6">
              <ActionCard 
                icon="🧪"
                title="Run the Simulator"
                description="See the dynamics yourself. Watch how policy changes affect outcomes."
                link="/simulate"
                linkText="Launch Simulator"
              />
              <ActionCard 
                icon="📚"
                title="Dive Deeper"
                description="Read the technical methodology if you want to understand (or challenge) our model."
                link="/methodology"
                linkText="Read Methodology"
              />
              <ActionCard 
                icon="🔗"
                title="Share & Discuss"
                description="Help policymakers and citizens understand what's coming."
                link="https://newconsensus.com"
                linkText="Visit New Consensus"
                external
              />
            </div>
          </Section>

        </div>
      </div>
    </div>
  );
}

function Section({ id, icon, title, children }: { id: string; icon: string; title: string; children: React.ReactNode }) {
  return (
    <section id={id} className="scroll-mt-20">
      <div className="flex items-center gap-3 mb-6">
        <span className="text-4xl">{icon}</span>
        <h2 className="text-3xl font-bold text-slate-900">{title}</h2>
      </div>
      {children}
    </section>
  );
}

function InfoCard({ icon, title, children }: { icon: string; title: string; children: React.ReactNode }) {
  return (
    <div className="bg-white rounded-xl shadow p-6">
      <div className="flex items-center gap-2 mb-3">
        <span className="text-2xl">{icon}</span>
        <h3 className="font-semibold text-lg text-slate-900">{title}</h3>
      </div>
      {children}
    </div>
  );
}

function CalloutBox({ color, icon, children }: { color: 'blue' | 'red' | 'green' | 'amber'; icon: string; children: React.ReactNode }) {
  const colors = {
    blue: 'bg-blue-50 border-blue-200 text-blue-800',
    red: 'bg-red-50 border-red-200 text-red-800',
    green: 'bg-green-50 border-green-200 text-green-800',
    amber: 'bg-amber-50 border-amber-200 text-amber-800',
  };
  return (
    <div className={`rounded-xl p-6 border ${colors[color]}`}>
      <div className="flex gap-3">
        <span className="text-2xl shrink-0">{icon}</span>
        <div>{children}</div>
      </div>
    </div>
  );
}

function Scenario({ title, steps }: { title: string; steps: { icon: string; text: string }[] }) {
  return (
    <div className="bg-slate-100 rounded-xl p-6 mb-8">
      <h4 className="font-semibold text-lg mb-4 text-slate-900">{title}</h4>
      <div className="space-y-3">
        {steps.map((step, i) => (
          <div key={i} className="flex items-start gap-3">
            <span className="text-2xl shrink-0">{step.icon}</span>
            <div className="flex items-center gap-2">
              <span className="bg-slate-300 text-slate-700 px-2 py-0.5 rounded text-sm font-medium">
                Step {i + 1}
              </span>
              <span className="text-slate-700">{step.text}</span>
            </div>
          </div>
        ))}
      </div>
    </div>
  );
}

function StabilizerCard({ icon, title, description, effect }: { icon: string; title: string; description: string; effect: string }) {
  return (
    <div className="bg-white rounded-xl shadow p-6">
      <div className="flex items-center gap-2 mb-2">
        <span className="text-2xl">{icon}</span>
        <h4 className="font-semibold text-slate-900">{title}</h4>
      </div>
      <p className="text-slate-600 text-sm mb-3">{description}</p>
      <p className="text-emerald-700 text-sm font-medium">→ {effect}</p>
    </div>
  );
}

function SimStep({ number, title, children }: { number: number; title: string; children: React.ReactNode }) {
  return (
    <div className="flex gap-4">
      <div className="bg-emerald-600 text-white w-8 h-8 rounded-full flex items-center justify-center font-bold shrink-0">
        {number}
      </div>
      <div>
        <h5 className="font-semibold text-slate-900">{title}</h5>
        <p className="text-slate-600 text-sm">{children}</p>
      </div>
    </div>
  );
}

function ActionCard({ icon, title, description, link, linkText, external }: { 
  icon: string; 
  title: string; 
  description: string; 
  link: string; 
  linkText: string;
  external?: boolean;
}) {
  const LinkComponent = external ? 'a' : Link;
  const extraProps = external ? { target: '_blank', rel: 'noopener noreferrer' } : {};
  
  return (
    <div className="bg-white rounded-xl shadow p-6 flex flex-col">
      <span className="text-4xl mb-3">{icon}</span>
      <h4 className="font-semibold text-lg text-slate-900 mb-2">{title}</h4>
      <p className="text-slate-600 text-sm mb-4 flex-grow">{description}</p>
      <LinkComponent 
        href={link} 
        className="bg-emerald-600 hover:bg-emerald-700 text-white px-4 py-2 rounded-lg font-medium text-center transition"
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
        <rect x="30" y="110" width="140" height="80" rx="12" fill="#3b82f6" />
        <text x="100" y="140" textAnchor="middle" fill="white" fontSize="16" fontWeight="bold">👥 Households</text>
        <text x="100" y="165" textAnchor="middle" fill="white" fontSize="12">Workers & Consumers</text>
        
        {/* Firms */}
        <rect x="330" y="110" width="140" height="80" rx="12" fill="#10b981" />
        <text x="400" y="140" textAnchor="middle" fill="white" fontSize="16" fontWeight="bold">🏭 Firms</text>
        <text x="400" y="165" textAnchor="middle" fill="white" fontSize="12">Producers & Employers</text>
        
        {/* Top arrow - Wages */}
        <path d="M 330 120 Q 250 40 170 120" fill="none" stroke="#3b82f6" strokeWidth="4" markerEnd="url(#arrowBlue2)"/>
        <text x="250" y="50" textAnchor="middle" fill="#3b82f6" fontSize="14" fontWeight="bold">💰 Wages</text>
        
        {/* Bottom arrow - Spending */}
        <path d="M 170 180 Q 250 260 330 180" fill="none" stroke="#10b981" strokeWidth="4" markerEnd="url(#arrowGreen2)"/>
        <text x="250" y="250" textAnchor="middle" fill="#10b981" fontSize="14" fontWeight="bold">🛒 Spending</text>
        
        {/* Side labels */}
        <text x="250" y="100" textAnchor="middle" fill="#94a3b8" fontSize="11">Pay for work</text>
        <text x="250" y="210" textAnchor="middle" fill="#94a3b8" fontSize="11">Buy goods</text>
        
        <defs>
          <marker id="arrowBlue2" markerWidth="10" markerHeight="7" refX="9" refY="3.5" orient="auto">
            <polygon points="0 0, 10 3.5, 0 7" fill="#3b82f6" />
          </marker>
          <marker id="arrowGreen2" markerWidth="10" markerHeight="7" refX="9" refY="3.5" orient="auto">
            <polygon points="0 0, 10 3.5, 0 7" fill="#10b981" />
          </marker>
        </defs>
      </svg>
      <p className="text-sm text-slate-500 mt-4">
        Money flows from firms to households as wages, then back to firms as spending.
        The circle keeps everyone connected.
      </p>
    </div>
  );
}

function SpiralDiagram() {
  return (
    <div className="text-center">
      <svg viewBox="0 0 400 300" className="w-full max-w-md mx-auto">
        {/* Spiral path */}
        <path 
          d="M 350 50 Q 380 100 350 150 Q 320 200 280 180 Q 240 160 240 120 Q 240 80 280 60 Q 320 40 350 50" 
          fill="none" 
          stroke="#ef4444" 
          strokeWidth="3"
          strokeDasharray="5,5"
        />
        <path 
          d="M 280 60 Q 240 50 200 80 Q 160 110 180 150 Q 200 190 160 200 Q 120 210 100 180" 
          fill="none" 
          stroke="#ef4444" 
          strokeWidth="3"
        />
        
        {/* Labels */}
        <text x="340" y="35" fill="#ef4444" fontSize="12" fontWeight="bold">Job Cuts</text>
        <text x="360" y="160" fill="#ef4444" fontSize="12" fontWeight="bold">Less Income</text>
        <text x="150" y="80" fill="#ef4444" fontSize="12" fontWeight="bold">Less Spending</text>
        <text x="60" y="200" fill="#ef4444" fontSize="12" fontWeight="bold">Lower Demand</text>
        
        {/* Center - the bad equilibrium */}
        <circle cx="100" cy="160" r="40" fill="#fee2e2" stroke="#ef4444" strokeWidth="2" />
        <text x="100" y="155" textAnchor="middle" fill="#dc2626" fontSize="11" fontWeight="bold">High</text>
        <text x="100" y="170" textAnchor="middle" fill="#dc2626" fontSize="11" fontWeight="bold">Unemployment</text>
        
        {/* Arrow showing spiral direction */}
        <path d="M 340 100 L 360 100 L 350 115 Z" fill="#ef4444" />
      </svg>
      <p className="text-sm text-slate-500 mt-4">
        The demand death spiral: each round of job cuts leads to less spending, 
        which leads to more job cuts, until the economy settles at a high-unemployment equilibrium.
      </p>
    </div>
  );
}
