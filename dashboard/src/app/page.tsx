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
              AI is coming for our jobs.<br />
              <span className="text-[var(--nc-yellow)]">What will we do about it?</span>
            </h1>
            <p className="text-xl text-gray-300 mb-4 leading-relaxed max-w-3xl mx-auto">
              We built an economic simulator to test whether UBI can save us. It can&apos;t. The math doesn&apos;t work, the politics don&apos;t hold, and what you actually get isn&apos;t prosperity — it&apos;s purgatory. The bare minimum forever.
            </p>
            <p className="text-lg text-gray-400 leading-relaxed max-w-3xl mx-auto">
              But there is a path that works. And it&apos;s simpler than you think.
            </p>
          </div>

          {/* Sub-CTA */}
          <div className="text-center mb-10">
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

          {/* Three Futures Cards */}
          <div className="grid md:grid-cols-3 gap-6 max-w-5xl mx-auto">
            {/* Do Nothing Card */}
            <Link href="/scenarios" className="group">
              <div className="bg-gradient-to-br from-red-900/80 to-red-950/90 rounded-2xl p-6 border border-red-500/30 hover:border-red-500/60 transition-all duration-300 hover:-translate-y-1 h-full">
                <div className="text-4xl mb-4">💀</div>
                <h3 className="text-xl font-bold text-white mb-3">
                  Laissez-Faire
                </h3>
                <p className="text-gray-300 text-sm mb-4">
                  AI replaces workers. Those workers were also customers. They stop spending.
                  Businesses that depended on that spending fail. Their workers get laid off too.
                  It feeds on itself and accelerates. This is the demand spiral — and unlike the
                  Great Depression, the jobs never come back.
                </p>
                <div className="flex items-center gap-4 text-xs">
                  <span className="text-red-400 font-bold">50% unemployment</span>
                  <span className="text-red-400 font-bold">-50% GDP</span>
                </div>
              </div>
            </Link>

            {/* Tax & Redistribute Card */}
            <Link href="/scenarios" className="group">
              <div className="bg-gradient-to-br from-amber-900/80 to-amber-950/90 rounded-2xl p-6 border border-amber-500/30 hover:border-amber-500/60 transition-all duration-300 hover:-translate-y-1 h-full">
                <div className="text-4xl mb-4">🏰</div>
                <h3 className="text-xl font-bold text-white mb-3">
                  UBI
                </h3>
                <p className="text-gray-300 text-sm mb-4">
                  The plan everyone&apos;s pushing: tax the AI companies, send everyone a check.
                  Sounds smart. But when AI makes everything nearly free, profits collapse to
                  nearly zero. You can&apos;t tax what doesn&apos;t exist. And even if you could — people
                  with no jobs have no bargaining power. They&apos;ll get scraps, not salaries.
                  This is purgatory.
                </p>
                <div className="flex items-center gap-4 text-xs">
                  <span className="text-amber-400 font-bold">$6T/yr needed</span>
                  <span className="text-amber-400 font-bold">Debt spiral</span>
                </div>
              </div>
            </Link>

            {/* Shared Ownership Card */}
            <Link href="/scenarios" className="group">
              <div className="bg-gradient-to-br from-blue-900/80 to-blue-950/90 rounded-2xl p-6 border border-blue-500/30 hover:border-blue-500/60 transition-all duration-300 hover:-translate-y-1 h-full">
                <div className="text-4xl mb-4">🚀</div>
                <h3 className="text-xl font-bold text-white mb-3">
                  Utopia
                </h3>
                <p className="text-gray-300 text-sm mb-4">
                  What if the public owned the AI? Not Soviet-style central planning — more like
                  public roads, GPS, the Internet. When the public owns the thing that does all
                  the work, prices dropping to zero isn&apos;t a catastrophe. It&apos;s the whole point.
                  That&apos;s abundance. That&apos;s how you get 25-hour work weeks and stable prosperity.
                </p>
                <div className="flex items-center gap-4 text-xs">
                  <span className="text-blue-400 font-bold">4% unemployment</span>
                  <span className="text-blue-400 font-bold">+40% GDP/capita</span>
                </div>
              </div>
            </Link>
          </div>
        </div>
      </section>

      {/* Core Concepts Section */}
      <section className="py-24 bg-white">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="max-w-3xl mx-auto text-center mb-16">
            <h2 className="text-3xl md:text-5xl font-bold mb-6 text-[var(--nc-dark)]">
              Core concepts for understanding the crisis of mass replacement
            </h2>
          </div>

          {/* Concept 1: The Scalable Human Equivalent */}
          <div className="max-w-5xl mx-auto mb-24">
            <div className="inline-flex items-center gap-2 px-4 py-2 rounded-full text-sm font-bold uppercase tracking-wider mb-6" style={{ backgroundColor: 'rgba(59, 130, 246, 0.1)', color: '#3b82f6' }}>
              <Bot className="w-4 h-4" />
              Concept 1
            </div>
            <h3 className="text-2xl md:text-4xl font-bold mb-8 text-[var(--nc-dark)]">
              The Scalable Human Equivalent
            </h3>

            <div className="text-xl text-[var(--nc-dark-70)] space-y-4 max-w-3xl">
              <p>
                AI doesn&apos;t need to be smarter than you to replace you. It just needs to be good enough — able to operate a keyboard and screen, read and write, follow instructions, handle context. Once it crosses that threshold for a given job, something dramatic happens.
              </p>
              <p>
                A single AI that can do your job is impressive. But it&apos;s not just one. It&apos;s thousands of copies running in parallel, 24 hours a day, 7 days a week, never taking a break, never calling in sick. The value isn&apos;t in being better than a human — it&apos;s in being <em>scalable</em>.
              </p>
              <p>
                One bot that can do what a person does is a curiosity. That same bot running in a thousand parallel processes around the clock is a workforce replacement. And unlike every previous technology, this one doesn&apos;t create new jobs that require humans. The AI that replaces you can also do the new jobs.
              </p>
            </div>
          </div>

          {/* Concept 2: Demand Spiral */}
          <div className="max-w-5xl mx-auto">
            <div className="inline-flex items-center gap-2 px-4 py-2 rounded-full text-sm font-bold uppercase tracking-wider mb-6" style={{ backgroundColor: 'rgba(238, 57, 46, 0.1)', color: '#ee392e' }}>
              <TrendingDown className="w-4 h-4" />
              Concept 2
            </div>
            <h3 className="text-2xl md:text-4xl font-bold mb-8 text-[var(--nc-dark)]">
              The downward demand-employment doom spiral
            </h3>

            <div className="text-xl text-[var(--nc-dark-70)] space-y-4 max-w-3xl mb-12">
              <p>
                Our economy is a loop. You work, you get paid, you buy stuff. That money becomes someone else&apos;s paycheck. They buy stuff. The money keeps moving.
              </p>
              <p>
                AI breaks this loop. Companies replace workers with AI. Costs plummet. Profits soar — temporarily. But those millions of people who just lost their jobs? They were also customers. They were buying things. Paying rent. Going to restaurants. Getting their cars fixed.
              </p>
              <p>
                When they stop spending, the businesses that depended on that spending start failing. Those businesses lay off their workers. Who stop spending. Which causes more businesses to fail.
              </p>
              <p>
                This isn&apos;t speculation. It&apos;s what happened in the Great Depression. But here&apos;s the critical difference: the Great Depression eventually bottomed out because rebuilding still required human workers. With AI, the jobs are gone forever.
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
              We did the math. Nobody else was doing it.
            </h2>
            <div className="text-xl text-[var(--nc-dark-70)] mb-4 space-y-4 text-left max-w-3xl mx-auto">
              <p>
                Everyone&apos;s talking about AI replacing jobs. Tech leaders say &quot;we&apos;ll figure it out.&quot; Politicians propose UBI. Economists wave their hands about &quot;creative destruction.&quot; But nobody was actually simulating what happens to the economy when a large share of workers are permanently displaced.
              </p>
              <p>
                So we did. CrashLab is an agent-based economic simulator — 1 million households and 50,000 firms making their own decisions, hiring, firing, spending, saving, going bankrupt. No hand-waving. No assumptions about equilibrium. Just the math.
              </p>
              <p>
                The results are stark. But you don&apos;t have to take our word for it. CrashLab is an open tool — run the scenarios yourself. Try to make UBI work. Try to make business-as-usual hold. See what the numbers say.
              </p>
            </div>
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
            The people who own the AI companies are already making their choice.
          </h2>
          <div className="text-xl text-gray-300 mb-10 max-w-2xl mx-auto space-y-4">
            <p>
              They&apos;re lobbying for UBI. You know why? Because UBI keeps them in charge. They own the machines and you get the scraps. Same structure as every other time some jerks seized control of the means of making a living and said, &quot;Don&apos;t worry, we&apos;ll take care of you.&quot;
            </p>
            <p>
              We know how that goes. We&apos;ve known for ten thousand years.
            </p>
            <p className="text-white font-semibold">
              The question is whether we&apos;re going to let them make this choice for us — or whether we&apos;re going to make it ourselves.
            </p>
          </div>
          <div className="flex flex-wrap justify-center gap-4">
            <Link href="/scenarios" className="btn btn-primary text-lg">
              See The Three Futures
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
