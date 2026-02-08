'use client';

import Link from 'next/link';
import { 
  FlaskConical, 
  Bot, 
  TrendingDown, 
  Lightbulb, 
  BookOpen, 
  Users, 
  Factory, 
  Landmark, 
  Banknote,
  ArrowRight,
  Zap
} from 'lucide-react';

export default function LandingPage() {
  return (
    <div className="bg-[var(--nc-cream)]">
      {/* Hero Section */}
      <section className="relative bg-[var(--nc-dark)] text-white overflow-hidden">
        {/* Decorative elements - subtle background blobs */}
        <div className="absolute top-0 right-0 w-[600px] h-[600px] bg-[var(--nc-blue)] opacity-5 rounded-full blur-[150px] translate-x-1/3 -translate-y-1/3 pointer-events-none"></div>
        <div className="absolute bottom-0 left-0 w-[500px] h-[500px] bg-[var(--nc-yellow)] opacity-5 rounded-full blur-[150px] -translate-x-1/3 translate-y-1/3 pointer-events-none"></div>
        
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
                  under competition, and you can&apos;t tax what doesn&apos;t exist.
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

      {/* Problem Section */}
      <section className="py-24 bg-white">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="max-w-3xl mx-auto text-center mb-16">
            <div className="inline-flex items-center gap-2 px-4 py-2 rounded-full text-sm font-bold uppercase tracking-wider mb-6" style={{ backgroundColor: 'rgba(238, 57, 46, 0.1)', color: '#ee392e' }}>
              <TrendingDown className="w-4 h-4" />
              Why This Matters
            </div>
            <h2 className="text-3xl md:text-5xl font-bold mb-6 text-[var(--nc-dark)]">
              The demand death spiral
            </h2>
            <p className="text-xl text-[var(--nc-dark-70)]">
              Our economy depends on workers earning wages and spending them. 
              AI threatens to break this fundamental cycle. How we respond to this spiral determines which future we get.
            </p>
          </div>

          <div className="grid md:grid-cols-2 gap-16 items-center">
            <div className="space-y-6">
              <FlowStep 
                number={1}
                icon={<Bot className="w-5 h-5" />}
                title="AI Replaces Workers"
                description="Firms adopt AI to reduce labor costs. Fewer workers are needed."
                color="red"
              />
              <FlowStep 
                number={2}
                icon={<TrendingDown className="w-5 h-5" />}
                title="Incomes Collapse"
                description="Displaced workers lose their wages. Unemployment rises."
                color="orange"
              />
              <FlowStep 
                number={3}
                icon={<TrendingDown className="w-5 h-5" />}
                title="Spending Falls"
                description="Without income, households cut consumption dramatically."
                color="yellow"
              />
              <FlowStep 
                number={4}
                icon={<Zap className="w-5 h-5" />}
                title="Demand Collapses"
                description="Businesses see falling revenue. They cut more workers. Repeat."
                color="red"
              />
            </div>
            <div className="bg-[var(--nc-smoke)] rounded-3xl p-10 border border-[var(--color-border)]">
              <CircularFlowDiagram />
            </div>
          </div>
        </div>
      </section>

      {/* How It Works Preview */}
      <section className="py-24 bg-white">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="max-w-3xl mx-auto text-center mb-16">
            <div className="inline-flex items-center gap-2 px-4 py-2 rounded-full text-sm font-bold uppercase tracking-wider mb-6" style={{ backgroundColor: 'rgba(124, 58, 237, 0.1)', color: '#7c3aed' }}>
              <Lightbulb className="w-4 h-4" />
              Backed by a Serious Model
            </div>
            <h2 className="text-3xl md:text-5xl font-bold mb-6 text-[var(--nc-dark)]">
              Agent-based economics
            </h2>
            <p className="text-xl text-[var(--nc-dark-70)] mb-4">
              This isn&apos;t speculation. CrashLab simulates 1 million households making individual 
              decisions, and watches what emerges. Unlike traditional models, we simulate individual 
              households and firms, then watch macroeconomic patterns emerge.
            </p>
            <p className="text-lg text-[var(--nc-dark-50)]">
              <strong>Full simulation:</strong> 1 million households • 50,000 firms • 3 banks • 1 government
            </p>
          </div>

          <div className="grid md:grid-cols-4 gap-6">
            <AgentCard
              icon={<Users className="w-8 h-8" />}
              count="1M"
              title="Households"
              items={['Earn wages', 'Spend money', 'Save wealth', 'Search for jobs']}
              color="blue"
            />
            <AgentCard
              icon={<Factory className="w-8 h-8" />}
              count="50K"
              title="Firms"
              items={['Hire workers', 'Produce goods', 'Set prices', 'Can go bankrupt']}
              color="green"
            />
            <AgentCard
              icon={<Banknote className="w-8 h-8" />}
              count="3"
              title="Banks"
              items={['Provide credit', 'Hold deposits', 'Can be recapitalized']}
              color="gold"
            />
            <AgentCard
              icon={<Landmark className="w-8 h-8" />}
              count="1"
              title="Government"
              items={['Collects taxes', 'Provides safety net', 'Counter-cyclical policy']}
              color="violet"
            />
          </div>
        </div>
      </section>

      {/* CTA Section */}
      <section className="py-24 bg-gradient-to-br from-[var(--nc-dark)] to-[var(--nc-dark-80)] text-white">
        <div className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 text-center">
          <h2 className="heading-display text-3xl md:text-5xl mb-6 text-white">
            The future isn&apos;t written yet.
          </h2>
          <p className="text-xl text-gray-300 mb-10 max-w-2xl mx-auto">
            Which future we get depends on the policy choices we make in the next 5 years. 
            CrashLab shows you what&apos;s at stake — and what works.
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
    </div>
  );
}

function FlowStep({ number, icon, title, description, color }: { 
  number: number; 
  icon: React.ReactNode;
  title: string; 
  description: string;
  color: string;
}) {
  const colorMap: Record<string, string> = {
    red: 'bg-[var(--nc-red)]',
    orange: 'bg-orange-500',
    yellow: 'bg-[var(--nc-gold)]',
  };
  const textColorMap: Record<string, string> = {
    red: 'text-white',
    orange: 'text-white',
    yellow: 'text-[var(--nc-dark)]',
  };

  return (
    <div className="flex gap-4 items-start">
      <div className={`${colorMap[color]} ${textColorMap[color]} w-12 h-12 rounded-xl flex items-center justify-center shrink-0`}>
        {icon}
      </div>
      <div>
        <h3 className="font-bold text-lg mb-1">{title}</h3>
        <p className="text-[var(--nc-dark-70)]">{description}</p>
      </div>
    </div>
  );
}

function CircularFlowDiagram() {
  return (
    <div className="text-center">
      <svg viewBox="0 0 400 300" className="w-full h-auto">
        {/* Households */}
        <rect x="20" y="120" width="100" height="60" rx="12" fill="#96a2ff" />
        <text x="70" y="145" textAnchor="middle" fill="white" fontSize="12" fontWeight="bold">Households</text>
        <text x="70" y="162" textAnchor="middle" fill="white" fontSize="10">Workers</text>
        
        {/* Firms */}
        <rect x="280" y="120" width="100" height="60" rx="12" fill="#00b061" />
        <text x="330" y="145" textAnchor="middle" fill="white" fontSize="12" fontWeight="bold">Firms</text>
        <text x="330" y="162" textAnchor="middle" fill="white" fontSize="10">Producers</text>
        
        {/* Top arrow - Wages */}
        <path d="M 280 130 Q 200 50 120 130" fill="none" stroke="#96a2ff" strokeWidth="3" markerEnd="url(#arrowBlueHome)"/>
        <text x="200" y="60" textAnchor="middle" fill="#96a2ff" fontSize="11" fontWeight="bold">💰 Wages</text>
        
        {/* Bottom arrow - Spending */}
        <path d="M 120 170 Q 200 250 280 170" fill="none" stroke="#00b061" strokeWidth="3" markerEnd="url(#arrowGreenHome)"/>
        <text x="200" y="240" textAnchor="middle" fill="#00b061" fontSize="11" fontWeight="bold">🛒 Spending</text>
        
        {/* Arrow markers */}
        <defs>
          <marker id="arrowBlueHome" markerWidth="10" markerHeight="7" refX="9" refY="3.5" orient="auto">
            <polygon points="0 0, 10 3.5, 0 7" fill="#96a2ff" />
          </marker>
          <marker id="arrowGreenHome" markerWidth="10" markerHeight="7" refX="9" refY="3.5" orient="auto">
            <polygon points="0 0, 10 3.5, 0 7" fill="#00b061" />
          </marker>
        </defs>
        
        {/* AI Disruption */}
        <text x="330" y="100" textAnchor="middle" fill="#ee392e" fontSize="24">🤖</text>
        <text x="330" y="200" textAnchor="middle" fill="#ee392e" fontSize="9" fontWeight="bold">AI replaces workers</text>
      </svg>
      <p className="text-sm text-[var(--nc-dark-50)] mt-4">
        The circular flow: workers earn wages and spend them. AI threatens to break this cycle.
      </p>
    </div>
  );
}

function AgentCard({ icon, count, title, items, color }: { 
  icon: React.ReactNode;
  count: string;
  title: string; 
  items: string[];
  color: string;
}) {
  const colorMap: Record<string, string> = {
    blue: '#3b82f6',
    green: '#22c55e',
    violet: '#7c3aed',
    gold: '#d97706',
  };

  return (
    <div className="card group">
      <div className="mb-4" style={{ color: colorMap[color] }}>{icon}</div>
      <div className="text-4xl font-bold mb-1">{count}</div>
      <h3 className="text-lg font-bold text-[var(--nc-dark-70)] mb-4">{title}</h3>
      <ul className="text-sm text-[var(--nc-dark-70)] space-y-2">
        {items.map((item, i) => (
          <li key={i} className="flex items-center gap-2">
            <ArrowRight className="w-4 h-4" style={{ color: colorMap[color] }} />
            {item}
          </li>
        ))}
      </ul>
    </div>
  );
}
