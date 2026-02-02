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
  Rocket,
  Github,
  ExternalLink,
  Beaker,
  Sparkles,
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
        
        <div className="relative z-10 max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-24 md:py-32">
          <div className="max-w-3xl">
            <div className="inline-flex items-center gap-2 bg-[var(--nc-yellow)] text-[var(--nc-dark)] px-4 py-2 rounded-full text-sm font-bold uppercase tracking-wider mb-6">
              <FlaskConical className="w-4 h-4" />
              A project of New Consensus
            </div>
            <h1 className="heading-display text-4xl md:text-6xl mb-6 leading-tight text-white">
              What happens when AI<br />can do{' '}
              <span className="text-[var(--nc-yellow)]">most jobs</span>{' '}
              better than humans?
            </h1>
            <p className="text-xl text-gray-300 mb-10 leading-relaxed max-w-2xl">
              CrashLab is an economic simulator that helps policymakers, researchers, 
              and citizens understand AI's impact on the economy before it's too late to prepare.
            </p>
            <div className="flex flex-wrap gap-4">
              <Link 
                href="/simulate" 
                className="btn btn-primary text-lg flex items-center gap-2"
              >
                <Beaker className="w-5 h-5" />
                Launch Simulator
              </Link>
              <Link 
                href="/explained" 
                className="btn btn-outline-light text-lg flex items-center gap-2"
              >
                <BookOpen className="w-5 h-5" />
                How It Works
              </Link>
            </div>
          </div>
        </div>
      </section>

      {/* Problem Section */}
      <section className="py-24 bg-white">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="max-w-3xl mx-auto text-center mb-16">
            <div className="inline-flex items-center gap-2 px-4 py-2 rounded-full text-sm font-bold uppercase tracking-wider mb-6" style={{ backgroundColor: 'rgba(238, 57, 46, 0.1)', color: '#ee392e' }}>
              <TrendingDown className="w-4 h-4" />
              The Problem
            </div>
            <h2 className="text-3xl md:text-5xl font-bold mb-6 text-[var(--nc-dark)]">
              The demand spiral
            </h2>
            <p className="text-xl text-[var(--nc-dark-70)]">
              Our economy depends on workers earning wages and spending them. 
              AI threatens to break this fundamental cycle.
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

      {/* Solution Section */}
      <section className="py-24 bg-[var(--nc-dark)] text-white">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="max-w-3xl mx-auto text-center mb-16">
            <div className="inline-flex items-center gap-2 bg-[var(--nc-yellow)] text-[var(--nc-dark)] px-4 py-2 rounded-full text-sm font-bold uppercase tracking-wider mb-6">
              <FlaskConical className="w-4 h-4" />
              The Solution
            </div>
            <h2 className="text-3xl md:text-5xl font-bold mb-6 text-white">
              Simulation before reality
            </h2>
            <p className="text-xl text-gray-300">
              CrashLab lets you test economic scenarios and policy interventions 
              in a safe environment, before trying them in the real world.
            </p>
          </div>

          <div className="grid md:grid-cols-3 gap-8">
            <FeatureCard
              icon={<Beaker className="w-8 h-8" />}
              title="Test Policies"
              description="What happens with UBI? Job guarantees? Different tax structures? Find out in simulation."
              color="yellow"
            />
            <FeatureCard
              icon={<Sparkles className="w-8 h-8" />}
              title="Understand Dynamics"
              description="Watch how feedback loops amplify small changes into economic crises or stability."
              color="blue"
            />
            <FeatureCard
              icon={<Github className="w-8 h-8" />}
              title="Open Science"
              description="All assumptions visible. All code open source. Challenge our model, improve it."
              color="green"
            />
          </div>
        </div>
      </section>

      {/* How It Works Preview */}
      <section className="py-24 bg-white">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="max-w-3xl mx-auto text-center mb-16">
            <div className="inline-flex items-center gap-2 px-4 py-2 rounded-full text-sm font-bold uppercase tracking-wider mb-6" style={{ backgroundColor: 'rgba(124, 58, 237, 0.1)', color: '#7c3aed' }}>
              <Lightbulb className="w-4 h-4" />
              The Model
            </div>
            <h2 className="text-3xl md:text-5xl font-bold mb-6 text-[var(--nc-dark)]">
              Agent-based economics
            </h2>
            <p className="text-xl text-[var(--nc-dark-70)] mb-4">
              Unlike traditional models, CrashLab simulates individual households and firms 
              making decisions, then watches macroeconomic patterns emerge.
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

      {/* Partner Section */}
      <section className="py-16 bg-[var(--nc-smoke)] border-y border-[var(--color-border)]">
        <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="flex flex-col md:flex-row items-center justify-between gap-8">
            <div>
              <p className="text-[var(--nc-dark-50)] uppercase tracking-wider text-sm font-medium mb-2">Part of</p>
              <h3 className="text-2xl font-bold">The New Consensus Family</h3>
            </div>
            <div className="flex flex-wrap items-center gap-6">
              <a 
                href="https://newconsensus.com" 
                target="_blank"
                rel="noopener noreferrer"
                className="flex items-center gap-2 text-[var(--nc-dark-70)] hover:text-[var(--nc-blue)] transition"
              >
                <span className="font-semibold">New Consensus</span>
                <ExternalLink className="w-4 h-4" />
              </a>
              <a 
                href="https://newconsensus.com/mfa" 
                target="_blank"
                rel="noopener noreferrer"
                className="flex items-center gap-2 text-[var(--nc-dark-70)] hover:text-[var(--nc-blue)] transition"
              >
                <Rocket className="w-4 h-4" />
                <span className="font-semibold">Mission for America</span>
                <ExternalLink className="w-4 h-4" />
              </a>
            </div>
          </div>
        </div>
      </section>

      {/* CTA Section */}
      <section className="py-24 bg-gradient-to-br from-[var(--nc-blue)] to-[var(--nc-violet)] text-white relative overflow-hidden">
        <div className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 text-center relative">
          <h2 className="heading-display text-3xl md:text-5xl mb-6 text-white">
            Ready to explore?
          </h2>
          <p className="text-xl text-white/90 mb-10 max-w-2xl mx-auto">
            Whether you're a policymaker, researcher, or curious citizen, CrashLab 
            gives you the tools to understand our economic future.
          </p>
          <div className="flex flex-wrap justify-center gap-4">
            <Link 
              href="/simulate" 
              className="btn bg-white text-[var(--nc-violet)] hover:bg-[var(--nc-cream)] text-lg flex items-center gap-2"
            >
              <Beaker className="w-5 h-5" />
              Launch Simulator
            </Link>
            <Link 
              href="/methodology" 
              className="btn btn-outline-light text-lg flex items-center gap-2"
            >
              <BookOpen className="w-5 h-5" />
              Read the Docs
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

function FeatureCard({ icon, title, description, color }: { icon: React.ReactNode; title: string; description: string; color: string }) {
  const bgColorMap: Record<string, string> = {
    yellow: 'bg-[var(--nc-yellow)]',
    blue: 'bg-[var(--nc-blue)]',
    green: 'bg-[var(--nc-green)]',
  };
  const textColorMap: Record<string, string> = {
    yellow: 'text-[var(--nc-dark)]',
    blue: 'text-white',
    green: 'text-white',
  };

  return (
    <div className="bg-[var(--nc-dark-80)] rounded-2xl p-8 hover:transform hover:-translate-y-1 transition group border border-[var(--nc-dark-70)]">
      <div className={`${bgColorMap[color]} ${textColorMap[color]} w-16 h-16 rounded-2xl flex items-center justify-center mb-6 group-hover:scale-110 transition`}>
        {icon}
      </div>
      <h3 className="text-xl font-bold mb-3">{title}</h3>
      <p className="text-gray-400">{description}</p>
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
