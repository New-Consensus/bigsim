'use client';

import { useState } from 'react';
import Link from 'next/link';
import dynamic from 'next/dynamic';
import { 
  FlaskConical,
  AlertTriangle,
  Banknote,
  Building2,
  ArrowRight,
  Beaker,
  FileText,
  TrendingDown,
  TrendingUp,
  AlertCircle,
  CheckCircle,
  XCircle,
  Clock,
  DollarSign,
  Users,
  Globe,
  Landmark,
  Zap,
  Shield,
  Heart,
  ExternalLink
} from 'lucide-react';

// Dynamic import for Mermaid to avoid SSR issues
const MermaidDiagram = dynamic(() => import('@/components/MermaidDiagram'), {
  ssr: false,
  loading: () => <div className="h-48 flex items-center justify-center text-gray-500">Loading diagram...</div>
});

const ZoomableDiagram = dynamic(() => import('@/components/ZoomableDiagram'), {
  ssr: false,
  loading: () => (
    <div className="bg-[var(--nc-dark-80)] rounded-lg p-8 animate-pulse flex items-center justify-center min-h-[200px]">
      <span className="text-gray-500">Loading diagram...</span>
    </div>
  ),
});

// Tab configuration
type TabId = 'baseline' | 'ubi' | 'public';

interface TabConfig {
  id: TabId;
  label: string;
  shortLabel: string;
  icon: React.ComponentType<{ className?: string }>;
  color: string;
  bgColor: string;
  borderColor: string;
  hoverBg: string;
}

const tabs: TabConfig[] = [
  {
    id: 'baseline',
    label: 'Do Nothing',
    shortLabel: 'Do Nothing',
    icon: AlertTriangle,
    color: 'text-red-400',
    bgColor: 'bg-red-500/20',
    borderColor: 'border-red-500',
    hoverBg: 'hover:bg-red-500/30',
  },
  {
    id: 'ubi',
    label: 'Tax & Redistribute',
    shortLabel: 'Tax & Redist.',
    icon: Banknote,
    color: 'text-amber-400',
    bgColor: 'bg-amber-500/20',
    borderColor: 'border-amber-500',
    hoverBg: 'hover:bg-amber-500/30',
  },
  {
    id: 'public',
    label: 'Shared Ownership',
    shortLabel: 'Shared Own.',
    icon: Building2,
    color: 'text-green-400',
    bgColor: 'bg-green-500/20',
    borderColor: 'border-green-500',
    hoverBg: 'hover:bg-green-500/30',
  },
];

// Callout component
function Callout({ 
  type, 
  title, 
  children 
}: { 
  type: 'warning' | 'danger' | 'success' | 'info';
  title?: string;
  children: React.ReactNode;
}) {
  const styles = {
    warning: {
      bg: 'bg-amber-500/10',
      border: 'border-amber-500/30',
      icon: AlertCircle,
      iconColor: 'text-amber-400',
    },
    danger: {
      bg: 'bg-red-500/10',
      border: 'border-red-500/30',
      icon: XCircle,
      iconColor: 'text-red-400',
    },
    success: {
      bg: 'bg-green-500/10',
      border: 'border-green-500/30',
      icon: CheckCircle,
      iconColor: 'text-green-400',
    },
    info: {
      bg: 'bg-blue-500/10',
      border: 'border-blue-500/30',
      icon: AlertCircle,
      iconColor: 'text-blue-400',
    },
  };

  const { bg, border, icon: Icon, iconColor } = styles[type];

  return (
    <div className={`${bg} ${border} border rounded-xl p-5`}>
      <div className="flex gap-4">
        <Icon className={`w-6 h-6 ${iconColor} flex-shrink-0 mt-0.5`} />
        <div>
          {title && <h4 className="font-bold text-white mb-2">{title}</h4>}
          <div className="text-gray-300 text-sm leading-relaxed">{children}</div>
        </div>
      </div>
    </div>
  );
}

// Stat box component
function StatBox({ 
  label, 
  value, 
  trend,
  color = 'default'
}: { 
  label: string; 
  value: string; 
  trend?: 'up' | 'down' | 'stable';
  color?: 'default' | 'red' | 'amber' | 'green';
}) {
  const colorStyles = {
    default: 'text-white',
    red: 'text-red-400',
    amber: 'text-amber-400',
    green: 'text-green-400',
  };

  const TrendIcon = trend === 'up' ? TrendingUp : trend === 'down' ? TrendingDown : null;

  return (
    <div className="bg-[var(--nc-dark-80)] rounded-lg p-4">
      <p className="text-gray-500 text-xs uppercase tracking-wider mb-1">{label}</p>
      <div className="flex items-center gap-2">
        <p className={`font-bold text-xl ${colorStyles[color]}`}>{value}</p>
        {TrendIcon && <TrendIcon className={`w-4 h-4 ${colorStyles[color]}`} />}
      </div>
    </div>
  );
}

// Timeline component
function Timeline({ 
  events 
}: { 
  events: { year: string; title: string; description: string; color: 'red' | 'amber' | 'green' | 'gray' }[];
}) {
  const dotColors = {
    red: 'bg-red-500',
    amber: 'bg-amber-500',
    green: 'bg-green-500',
    gray: 'bg-gray-500',
  };

  return (
    <div className="relative">
      <div className="absolute left-3 top-2 bottom-2 w-0.5 bg-gray-700" />
      <div className="space-y-6">
        {events.map((event, idx) => (
          <div key={idx} className="relative pl-10">
            <div className={`absolute left-1.5 top-1.5 w-3 h-3 rounded-full ${dotColors[event.color]} ring-4 ring-[var(--nc-dark)]`} />
            <div>
              <span className="text-gray-500 text-sm font-medium">{event.year}</span>
              <h4 className="text-white font-semibold">{event.title}</h4>
              <p className="text-gray-400 text-sm">{event.description}</p>
            </div>
          </div>
        ))}
      </div>
    </div>
  );
}

// Tab content components
function BaselineTab() {
  const causalChainDiagram = `flowchart LR
    A[🤖 AI Permanently<br/>Replaces 25%<br/>of Workers] --> B[📉 Mass<br/>Layoffs]
    B --> C[💸 Less Consumer<br/>Spending]
    C --> D[🏢 Lower<br/>Demand]
    D --> E[📉 More<br/>Layoffs]
    E --> C
    C --> F[💰 Tax Revenue<br/>Collapses]
    F --> G[🚫 Gov Programs<br/>Fail]
    E --> H[💀 PERMANENT<br/>DEPRESSION]
    G --> H
    
    style A fill:#ee392e,stroke:#fff,color:#fff
    style H fill:#ee392e,stroke:#fff,color:#fff`;

  return (
    <div className="space-y-8">
      {/* What This Future Looks Like */}
      <div className="bg-red-900/30 rounded-xl p-6 border border-red-500/30 mb-8">
        <h3 className="text-xl font-bold text-red-400 mb-4">What This Future Looks Like</h3>
        <div className="space-y-4 text-gray-300 text-sm">
          <p>
            What makes this future terrifying isn&apos;t the final collapse. It&apos;s how normal
            everything still looks while it&apos;s falling apart. There are still roads. Still stores.
            Still courtrooms. But the institutions can&apos;t keep up. The social fabric is tearing,
            and you can feel it in every interaction.
          </p>
          <p>
            That&apos;s what the early stages of a demand spiral look like in human terms. Things hold
            together — barely, barely, barely — and then one bad year, one shock, one crisis,
            and the whole thing comes apart. Because all the buffers are gone. All the institutions
            are hollowed out. There&apos;s nothing left to absorb the hit.
          </p>
        </div>
      </div>

      {/* Premise Section */}
      <div>
        <h3 className="text-2xl font-bold text-white mb-4 flex items-center gap-3">
          <AlertTriangle className="w-7 h-7 text-red-400" />
          The Premise
        </h3>
        <div className="bg-[var(--nc-dark-80)] rounded-xl p-6 space-y-4">
          <ul className="space-y-3 text-gray-300">
            <li className="flex items-start gap-3">
              <span className="text-red-400 mt-1">•</span>
              <span><strong className="text-white">25% of ALL workers PERMANENTLY replaced</strong> over the first 5 years</span>
            </li>
            <li className="flex items-start gap-3">
              <span className="text-red-400 mt-1">•</span>
              <span>Gradual displacement: <strong className="text-white">Year 1: 2% → Year 2: 4% → Year 3: 5% → Year 4: 6% → Year 5: 8%</strong> = 25% total</span>
            </li>
            <li className="flex items-start gap-3">
              <span className="text-red-400 mt-1">•</span>
              <span><strong className="text-red-400">These jobs don't come back.</strong> AI does them better, cheaper, forever.</span>
            </li>
            <li className="flex items-start gap-3">
              <span className="text-red-400 mt-1">•</span>
              <span>Government responds with <strong className="text-white">normal tools</strong>: unemployment benefits, stimulus checks, job retraining programs</span>
            </li>
            <li className="flex items-start gap-3">
              <span className="text-red-400 mt-1">•</span>
              <span><strong className="text-white">No structural changes</strong> to the economy or ownership</span>
            </li>
          </ul>
        </div>
      </div>

      {/* Causal Chain */}
      <div>
        <h3 className="text-2xl font-bold text-white mb-4 flex items-center gap-3">
          <Zap className="w-7 h-7 text-red-400" />
          The Death Spiral
        </h3>
        <div className="bg-[var(--nc-dark-80)] rounded-xl p-6">
          <ZoomableDiagram title="The Death Spiral" chart={causalChainDiagram} />
        </div>
      </div>

      {/* Key Insight */}
      <Callout type="danger" title="The Critical Insight">
        Under normal capitalism, there's <strong>NO recovery path</strong>. Jobs don't come back because AI can do them better and cheaper <em>forever</em>. 
        This isn't a recession. It's a <strong>permanent structural change</strong>. Traditional economic tools assume cyclical downturns. 
        This is something else entirely.<br/><br/>
        <span className="text-gray-400 text-xs italic">Note: Exact figures will come from our 1M household simulation. Current estimates are placeholders.</span>
      </Callout>

      {/* Timeline */}
      <div>
        <h3 className="text-2xl font-bold text-white mb-4 flex items-center gap-3">
          <Clock className="w-7 h-7 text-red-400" />
          Timeline
        </h3>
        <div className="bg-[var(--nc-dark-80)] rounded-xl p-6">
          <Timeline events={[
            { year: 'Year 1-2', title: 'AI Displacement Begins', description: 'First 6% of workers permanently replaced. Economy absorbs initial shock.', color: 'amber' },
            { year: 'Year 3-5', title: 'Displacement Accelerates', description: '25% total workers permanently replaced. Unemployment spikes, consumer spending drops sharply.', color: 'amber' },
            { year: 'Year 5-7', title: 'Demand Spiral Kicks In', description: 'Less spending → lower demand → MORE layoffs beyond initial AI displacement. Self-reinforcing collapse begins.', color: 'red' },
            { year: 'Year 7-10', title: 'Permanent Depression', description: 'Total job loss reaches 40-50%. No recovery mechanism exists. Jobs are gone FOREVER.', color: 'red' },
          ]} />
        </div>
      </div>

      {/* Outcome Stats */}
      <div>
        <h3 className="text-2xl font-bold text-white mb-4 flex items-center gap-3">
          <TrendingDown className="w-7 h-7 text-red-400" />
          Outcome by Year 10
        </h3>
        <div className="grid grid-cols-2 md:grid-cols-4 gap-4">
          <StatBox label="Unemployment" value="40-50%*" trend="up" color="red" />
          <StatBox label="GDP Change" value="-50%" trend="down" color="red" />
          <StatBox label="Government Debt" value="Unserviceable" color="red" />
          <StatBox label="Social Stability" value="Collapse" color="red" />
        </div>
        <p className="text-gray-500 text-xs mt-3 italic">*Placeholder: exact figures will come from 1M household simulation</p>
      </div>

      {/* Chart Placeholder */}
      <div className="bg-[var(--nc-dark-80)] rounded-xl p-6 border-2 border-dashed border-red-500/30">
        <div className="text-center py-12">
          <TrendingDown className="w-12 h-12 text-red-400/50 mx-auto mb-4" />
          <p className="text-gray-500 text-sm">Interactive simulation chart coming soon</p>
          <p className="text-gray-600 text-xs mt-1">Run your own simulation to see these dynamics in action</p>
        </div>
      </div>
    </div>
  );
}

function UBITab() {
  const failureFlowDiagram = `flowchart LR
    A[💰 Tax AI<br/>Companies] --> B[🌍 Foreign Competition<br/>Untaxed]
    A --> C[🧑‍💻 Personal AI<br/>No Company Needed]
    A --> D[🏃 Profit<br/>Shifting]
    B --> E[📉 Can't Compete]
    C --> E
    D --> F[💸 Revenue<br/>Leaks]
    F --> G[📊 $6T Needed<br/>$4.4T Available]
    E --> G
    G --> H{Fill Gap?}
    H -->|Print| I[📈 Inflation<br/>Spiral]
    H -->|Can't| J[💀 UBI<br/>Too Small]
    I --> K[🔥 SYSTEM<br/>FAILS]
    J --> K
    
    style K fill:#ee392e,stroke:#fff,color:#fff
    style G fill:#f59e0b,stroke:#fff,color:#000`;

  return (
    <div className="space-y-8">
      {/* What This Future Looks Like */}
      <div className="bg-amber-900/30 rounded-xl p-6 border border-amber-500/30 mb-8">
        <h3 className="text-xl font-bold text-amber-400 mb-4">What This Future Looks Like</h3>
        <div className="space-y-4 text-gray-300 text-sm">
          <p>
            Healthcare: you wait days for terrible care. Education: barely exists.
            Housing: crumbling. But there are food credits. There IS a hospital to go to.
            Nobody&apos;s starving to death. It&apos;s purgatory.
          </p>
          <p>
            This is what UBI actually delivers. Not a world where people make their old salaries
            and live well. The bare minimum. Because that&apos;s all the government can afford, and
            that&apos;s all the political system will be willing to give. When the economy doesn&apos;t
            need you, the people who run the economy don&apos;t have to listen to you.
          </p>
        </div>
      </div>

      {/* Premise Section */}
      <div>
        <h3 className="text-2xl font-bold text-white mb-4 flex items-center gap-3">
          <Banknote className="w-7 h-7 text-amber-400" />
          The Premise
        </h3>
        <div className="bg-[var(--nc-dark-80)] rounded-xl p-6 space-y-4">
          <ul className="space-y-3 text-gray-300">
            <li className="flex items-start gap-3">
              <span className="text-amber-400 mt-1">•</span>
              <span>Same AI layoffs: <strong className="text-white">25% of ALL workers permanently displaced</strong> over 5 years</span>
            </li>
            <li className="flex items-start gap-3">
              <span className="text-amber-400 mt-1">•</span>
              <span>Government attempts to <strong className="text-white">tax AI company profits</strong> and redistribute via Universal Basic Income</span>
            </li>
            <li className="flex items-start gap-3">
              <span className="text-amber-400 mt-1">•</span>
              <span>Goal: Replace lost income so people can keep consuming</span>
            </li>
            <li className="flex items-start gap-3">
              <span className="text-amber-400 mt-1">•</span>
              <span>Sounds logical... but hits <strong className="text-white">fundamental problems</strong></span>
            </li>
          </ul>
        </div>
      </div>

      {/* The Tax Paradox */}
      <div>
        <h3 className="text-2xl font-bold text-white mb-4 flex items-center gap-3">
          <DollarSign className="w-7 h-7 text-amber-400" />
          The Tax Paradox
        </h3>
        
        <div className="space-y-4">
          {/* Problem 1 */}
          <div className="bg-[var(--nc-dark-80)] rounded-xl p-6">
            <h4 className="text-amber-400 font-bold mb-2 flex items-center gap-2">
              <span className="bg-amber-400 text-black w-6 h-6 rounded-full flex items-center justify-center text-sm font-bold">1</span>
              Shrinking Tax Base
            </h4>
            <p className="text-gray-300 text-sm">
              Workers paid income tax. <strong className="text-white">Fewer workers = less income tax.</strong> The very problem you're trying to solve (mass unemployment) destroys your revenue base.
            </p>
          </div>

          {/* Problem 2 */}
          <div className="bg-[var(--nc-dark-80)] rounded-xl p-6">
            <h4 className="text-amber-400 font-bold mb-2 flex items-center gap-2">
              <span className="bg-amber-400 text-black w-6 h-6 rounded-full flex items-center justify-center text-sm font-bold">2</span>
              Profit Shifting
            </h4>
            <p className="text-gray-300 text-sm">
              AI companies can locate anywhere. <strong className="text-white">Profits flow to lowest-tax jurisdictions.</strong> See: every tech company's Irish subsidiary.
            </p>
          </div>

          {/* Problem 3 */}
          <div className="bg-[var(--nc-dark-80)] rounded-xl p-6">
            <h4 className="text-amber-400 font-bold mb-2 flex items-center gap-2">
              <span className="bg-amber-400 text-black w-6 h-6 rounded-full flex items-center justify-center text-sm font-bold">3</span>
              The tax paradox: you can't capture the value
            </h4>
            <p className="text-gray-300 text-sm mb-3">
              Even if you block companies from moving offshore, you can't escape these problems:
            </p>
            <ul className="space-y-2 text-gray-400 text-sm">
              <li className="flex items-start gap-2">
                <Globe className="w-4 h-4 text-amber-400/70 mt-0.5 flex-shrink-0" />
                <span><strong className="text-white">Foreign competition still exists.</strong> Chinese, EU, and other AI companies won't have these taxes</span>
              </li>
              <li className="flex items-start gap-2">
                <Users className="w-4 h-4 text-amber-400/70 mt-0.5 flex-shrink-0" />
                <span><strong className="text-white">Personal AI makes companies obsolete.</strong> People with AI can do so much they won't need companies at all</span>
              </li>
              <li className="flex items-start gap-2">
                <Zap className="w-4 h-4 text-amber-400/70 mt-0.5 flex-shrink-0" />
                <span><strong className="text-white">Self-employed AI-augmented individuals</strong> competing against heavily-taxed US corporations</span>
              </li>
              <li className="flex items-start gap-2">
                <Landmark className="w-4 h-4 text-amber-400/70 mt-0.5 flex-shrink-0" />
                <span>Companies route through foreign subsidiaries anyway</span>
              </li>
              <li className="flex items-start gap-2">
                <XCircle className="w-4 h-4 text-amber-400/70 mt-0.5 flex-shrink-0" />
                <span>Users access foreign AI services directly (VPNs, etc.)</span>
              </li>
            </ul>
            <p className="text-amber-400 text-sm font-semibold mt-3">
              It's a losing game. The value creation is too distributed and mobile to tax effectively.
            </p>
          </div>

          {/* Problem 4 - The Math */}
          <div className="bg-[var(--nc-dark-80)] rounded-xl p-6 border border-amber-500/30">
            <h4 className="text-amber-400 font-bold mb-4 flex items-center gap-2">
              <span className="bg-amber-400 text-black w-6 h-6 rounded-full flex items-center justify-center text-sm font-bold">4</span>
              The math doesn't work: full salary replacement
            </h4>
            <p className="text-gray-400 text-sm mb-4">
              $1,000/month UBI is a <strong className="text-white">joke</strong> for displaced workers. These aren't minimum wage jobs. 
              the top 25% of workers being replaced average <strong className="text-white">~$130,000/year</strong> in income. 
              To prevent economic collapse, you need to replace their actual income.
            </p>
            <div className="grid md:grid-cols-2 gap-4 text-sm">
              <div className="space-y-2">
                <div className="flex justify-between">
                  <span className="text-gray-400">Displaced workers:</span>
                  <span className="text-white font-mono">46 Million</span>
                </div>
                <div className="flex justify-between">
                  <span className="text-gray-400">Avg. income to replace:</span>
                  <span className="text-white font-mono">$130,000/yr</span>
                </div>
                <div className="flex justify-between border-t border-gray-700 pt-2">
                  <span className="text-gray-400">Annual UBI cost:</span>
                  <span className="text-red-400 font-bold font-mono">$6 TRILLION/year</span>
                </div>
              </div>
              <div className="space-y-2">
                <div className="flex justify-between">
                  <span className="text-gray-400">Current federal revenue:</span>
                  <span className="text-white font-mono">~$4.4T/year</span>
                </div>
                <div className="flex justify-between">
                  <span className="text-gray-400">UBI % of ALL tax revenue:</span>
                  <span className="text-red-400 font-bold font-mono">136%</span>
                </div>
                <div className="flex justify-between border-t border-gray-700 pt-2">
                  <span className="text-gray-400">And that's JUST displaced workers</span>
                  <span className="text-gray-500 font-mono">...</span>
                </div>
              </div>
            </div>
            {/* Corporate Profits Reality Check */}
            <div className="mt-6 p-4 bg-amber-900/20 border border-amber-500/30 rounded-lg">
              <p className="text-amber-400 font-semibold text-sm mb-3">💰 "Just tax corporate profits!" Let's check the math:</p>
              <div className="grid md:grid-cols-2 gap-4 text-sm mb-3">
                <div className="space-y-2">
                  <div className="flex justify-between">
                    <span className="text-gray-400">Current US corporate profits (after tax):</span>
                    <span className="text-white font-mono">~$3.2T/year</span>
                  </div>
                  <div className="flex justify-between">
                    <span className="text-gray-400">Corporate profits (before tax):</span>
                    <span className="text-white font-mono">~$4.2T/year</span>
                  </div>
                </div>
                <div className="space-y-2">
                  <div className="flex justify-between">
                    <span className="text-gray-400">UBI cost to replace incomes:</span>
                    <span className="text-red-400 font-mono">$6T/year</span>
                  </div>
                  <div className="flex justify-between">
                    <span className="text-gray-400">Taxable profit available:</span>
                    <span className="text-amber-400 font-mono">$3.2T/year</span>
                  </div>
                </div>
              </div>
              <p className="text-amber-300 text-xs">
                Even a <strong>100% corporate profit tax</strong> only covers half the UBI cost. And that's assuming profits stay constant...
              </p>
            </div>

            <p className="text-red-400 text-sm font-semibold mt-4 text-center">
              UBI alone would cost 136% of ALL current federal tax revenue, before funding anything else
            </p>
          </div>
        </div>
      </div>

      {/* Why Profits Will Collapse Section */}
      <div>
        <h3 className="text-2xl font-bold text-white mb-4 flex items-center gap-3">
          <TrendingDown className="w-7 h-7 text-red-400" />
          Why Corporate Profits Will CRASH
        </h3>
        <p className="text-gray-400 mb-6">
          Here's the fatal flaw in "just tax AI profits": <strong className="text-amber-400">profits are going to collapse</strong>. 
          Not because AI fails, but because it succeeds. Competition + abundance = no profits to tax.
        </p>
        
        {/* Diagram 1: Competition Death Spiral */}
        <div className="bg-[var(--nc-dark-80)] rounded-xl p-6 mb-6">
          <h4 className="text-amber-400 font-bold mb-4 flex items-center gap-2">
            <span className="bg-amber-400 text-black w-6 h-6 rounded-full flex items-center justify-center text-sm font-bold">1</span>
            The Competition Death Spiral
          </h4>
          <p className="text-gray-400 text-sm mb-4">
            AI dramatically reduces costs. But so does your competitor's AI. The result? A race to the bottom on prices.
          </p>
          <div className="mb-4">
            <ZoomableDiagram title="Competition Death Spiral" chart={`flowchart LR
    A[🤖 AI Cuts<br/>Your Costs 90%] --> B[💡 Company A<br/>Lowers Prices]
    B --> C[📉 Competitors<br/>MUST Match]
    C --> D[🔄 Everyone Has<br/>Same AI]
    D --> E[⚔️ Price War<br/>To Win Customers]
    E --> F[💸 Prices Fall to<br/>Marginal Cost]
    F --> G[📊 Marginal Cost<br/>≈ $0 for AI]
    G --> H[💀 PROFIT<br/>MARGINS → 0]
    
    style A fill:#f59e0b,stroke:#fff,color:#000
    style H fill:#ee392e,stroke:#fff,color:#fff
    style G fill:#ee392e,stroke:#fff,color:#fff`} />
          </div>
          <div className="bg-red-900/20 border border-red-500/30 rounded-lg p-4">
            <p className="text-red-300 text-sm font-semibold mb-2">📚 This isn't theory. It's economic history:</p>
            <ul className="text-gray-400 text-xs space-y-1">
              <li>• <strong className="text-white">Airlines:</strong> Deregulation → brutal competition → industry has destroyed more value than it created</li>
              <li>• <strong className="text-white">Telecom:</strong> Long distance calls went from $1/min to essentially free</li>
              <li>• <strong className="text-white">Retail:</strong> Amazon's "your margin is my opportunity" decimated brick & mortar profits</li>
              <li>• <strong className="text-white">Cloud computing:</strong> AWS, Azure, GCP in constant price war, margins shrinking yearly</li>
            </ul>
          </div>
        </div>

        {/* Diagram 2: Why Companies Can't Pass Taxes */}
        <div className="bg-[var(--nc-dark-80)] rounded-xl p-6 mb-6">
          <h4 className="text-amber-400 font-bold mb-4 flex items-center gap-2">
            <span className="bg-amber-400 text-black w-6 h-6 rounded-full flex items-center justify-center text-sm font-bold">2</span>
            Why You Can't Just Tax What's Left
          </h4>
          <p className="text-gray-400 text-sm mb-4">
            Even if some profits exist, companies can't raise prices to cover taxes. Too many escape routes for customers.
          </p>
          <div className="mb-4">
            <ZoomableDiagram title="Why You Can't Just Tax What's Left" chart={`flowchart TB
    A[🏛️ US Imposes<br/>Heavy AI Tax] --> B[💰 Company Tries<br/>To Raise Prices]
    
    B --> C[🌍 Foreign AI<br/>No US Tax]
    B --> D[🏠 Run AI Locally<br/>Open Source Models]
    B --> E[🤷 Don't Need It<br/>AI Does It Myself]
    B --> F[🌑 Black Market<br/>Underground Services]
    
    C --> G[📉 US Companies<br/>Lose Customers]
    D --> G
    E --> H[📉 Demand<br/>Destruction]
    F --> G
    
    G --> I[💸 LESS Revenue<br/>Not More]
    H --> I
    I --> J[💀 Tax Base<br/>COLLAPSES]
    
    style A fill:#f59e0b,stroke:#fff,color:#000
    style J fill:#ee392e,stroke:#fff,color:#fff
    style I fill:#ee392e,stroke:#fff,color:#fff`} />
          </div>
          <div className="grid md:grid-cols-2 gap-4 text-sm">
            <div className="bg-amber-900/20 border border-amber-500/30 rounded-lg p-3">
              <p className="text-amber-300 font-semibold text-xs mb-2">🌍 Foreign Competition</p>
              <p className="text-gray-400 text-xs">Chinese AI companies, EU startups, offshore services: none pay US taxes. They'll undercut on price.</p>
            </div>
            <div className="bg-amber-900/20 border border-amber-500/30 rounded-lg p-3">
              <p className="text-amber-300 font-semibold text-xs mb-2">🏠 Local AI Revolution</p>
              <p className="text-gray-400 text-xs">Llama, Mistral, and other open models run on your laptop. No company needed. No tax possible.</p>
            </div>
            <div className="bg-amber-900/20 border border-amber-500/30 rounded-lg p-3">
              <p className="text-amber-300 font-semibold text-xs mb-2">🤷 Demand Evaporates</p>
              <p className="text-gray-400 text-xs">Why hire a lawyer when AI does your contracts? Why pay an accountant when AI files your taxes? Whole service categories disappear.</p>
            </div>
            <div className="bg-amber-900/20 border border-amber-500/30 rounded-lg p-3">
              <p className="text-amber-300 font-semibold text-xs mb-2">🌑 Underground Economy</p>
              <p className="text-gray-400 text-xs">Prohibition didn't stop alcohol. High taxes create black markets. AI services will be no different.</p>
            </div>
          </div>
        </div>

        {/* Diagram 3: The Profit Paradox */}
        <div className="bg-[var(--nc-dark-80)] rounded-xl p-6 mb-6 border border-red-500/30">
          <h4 className="text-red-400 font-bold mb-4 flex items-center gap-2">
            <span className="bg-red-400 text-black w-6 h-6 rounded-full flex items-center justify-center text-sm font-bold">3</span>
            The Profit Paradox: Can't Tax What Doesn't Exist
          </h4>
          <p className="text-gray-400 text-sm mb-4">
            This is the core insight: <strong className="text-white">Profits require scarcity. AI creates abundance. You can't have both.</strong>
          </p>
          <div className="mb-4">
            <ZoomableDiagram title="The Profit Paradox" chart={`flowchart LR
    subgraph OLD["Old Economy"]
        A1[🏭 Scarce<br/>Production] --> A2[💰 High<br/>Prices]
        A2 --> A3[📈 Fat<br/>Profits]
        A3 --> A4[🏛️ Tax<br/>Revenue]
    end
    
    subgraph NEW["AI Economy"]
        B1[🤖 Abundant<br/>Production] --> B2[📉 Prices<br/>Collapse]
        B2 --> B3[💸 Razor-Thin<br/>Margins]
        B3 --> B4[❓ What's Left<br/>To Tax?]
    end
    
    OLD --> |"AI<br/>Transition"| NEW
    
    style A3 fill:#00b061,stroke:#fff,color:#fff
    style A4 fill:#00b061,stroke:#fff,color:#fff
    style B3 fill:#ee392e,stroke:#fff,color:#fff
    style B4 fill:#ee392e,stroke:#fff,color:#fff`} />
          </div>
          <div className="bg-red-900/30 border border-red-500/40 rounded-lg p-4">
            <p className="text-red-300 font-bold mb-2">🎯 The Paradox in Plain English:</p>
            <ul className="text-gray-300 text-sm space-y-2">
              <li className="flex items-start gap-2">
                <TrendingUp className="w-4 h-4 text-green-400 mt-1 flex-shrink-0" />
                <span><strong className="text-green-400">Productivity SOARS:</strong> AI makes everything faster, cheaper, better</span>
              </li>
              <li className="flex items-start gap-2">
                <TrendingDown className="w-4 h-4 text-red-400 mt-1 flex-shrink-0" />
                <span><strong className="text-red-400">Profits COLLAPSE:</strong> competition eliminates pricing power</span>
              </li>
              <li className="flex items-start gap-2">
                <AlertTriangle className="w-4 h-4 text-amber-400 mt-1 flex-shrink-0" />
                <span><strong className="text-amber-400">The pie grows</strong> but the corporate slice shrinks to nearly zero</span>
              </li>
              <li className="flex items-start gap-2">
                <XCircle className="w-4 h-4 text-red-400 mt-1 flex-shrink-0" />
                <span><strong className="text-red-400">You can't tax profits that don't exist</strong></span>
              </li>
            </ul>
          </div>
        </div>

        <Callout type="danger" title="The Tax & UBI Fantasy Collapses">
          The "tax AI profits to fund UBI" plan assumes profits will exist to tax. But AI's greatest success, 
          making everything abundant and cheap, is precisely what destroys the profits you were planning to tax. 
          <strong> This is why you need public OWNERSHIP, not just public TAXATION.</strong>
        </Callout>
      </div>

      {/* Failure Flow Diagram */}
      <div>
        <h3 className="text-2xl font-bold text-white mb-4 flex items-center gap-3">
          <AlertCircle className="w-7 h-7 text-amber-400" />
          Failure Modes
        </h3>
        <div className="bg-[var(--nc-dark-80)] rounded-xl p-6">
          <ZoomableDiagram title="UBI Failure Modes" chart={failureFlowDiagram} />
        </div>
      </div>

      {/* Callout */}
      <Callout type="warning" title="The Outcome">
        <p className="mb-2"><strong>Either:</strong> UBI is too small to live on → depression happens anyway</p>
        <p className="mb-2"><strong>Or:</strong> Debt spiral / money printing → hyperinflation → collapse</p>
        <p className="font-semibold text-amber-400">Either way: System fails. UBI addresses symptoms, not the structural problem.</p>
      </Callout>

      {/* Outcome Stats */}
      <div>
        <h3 className="text-2xl font-bold text-white mb-4 flex items-center gap-3">
          <TrendingDown className="w-7 h-7 text-amber-400" />
          Outcome by Year 10
        </h3>
        <div className="grid grid-cols-2 md:grid-cols-4 gap-4">
          <StatBox label="Initial Stabilization" value="Yes, Temporary" color="amber" />
          <StatBox label="Deficit by Year 7" value="40%+ GDP" trend="up" color="red" />
          <StatBox label="UBI Sustainable?" value="No" color="red" />
          <StatBox label="System Failure" value="Year 8" color="red" />
        </div>
      </div>

      {/* The Killer Example */}
      <div className="bg-[var(--nc-dark-80)] rounded-xl p-6 border border-amber-500/30">
        <h3 className="text-2xl font-bold text-white mb-4 flex items-center gap-3">
          <Users className="w-7 h-7 text-amber-400" />
          The accountant and the construction worker
        </h3>
        <div className="space-y-4 text-gray-300">
          <p>
            Let&apos;s say some genius cracks the tax code. Figures out a way to fund full salary
            replacement. You were an accountant making $95,000. Your job got automated. You&apos;re
            now sitting at home collecting $95,000 a year from the government. Watching
            AI-generated TV. Maybe you take up pottery.
          </p>
          <p>
            Meanwhile, your neighbor is a construction worker. Her job hasn&apos;t been automated yet,
            because robots still can&apos;t hang drywall in a crooked 90-year-old house. She&apos;s hauling
            materials in the July heat. Getting up at 5 AM. Wrecking her knees. Making $45,000.
          </p>
          <p className="text-amber-400 font-semibold text-lg">
            In what universe does she accept that?
          </p>
          <p>
            And then there&apos;s the kids. When the accountant&apos;s kids grow up, do THEY also get
            $95,000 a year to sit at home? You&apos;ve just created a hereditary leisure class
            funded by the people who are still actually working. Every solution creates two
            new problems. The whole thing is economic whack-a-mole.
          </p>
        </div>
      </div>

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
            profession hollowed out. The cost went from real money to zero. That&apos;s the preview
            of everything.
          </p>
          <p>
            Marketing, entertainment, legal services, accounting — without human labor, the cost
            to provide these things drops to nearly zero. Prices drop to nearly zero. Profits
            drop to nearly zero.
          </p>
          <p className="text-amber-400 font-semibold text-lg">
            And here&apos;s the question that blows up the entire UBI model: if profits are nearly
            zero, where does the tax revenue come from?
          </p>
        </div>
      </div>

      {/* Chart Placeholder */}
      <div className="bg-[var(--nc-dark-80)] rounded-xl p-6 border-2 border-dashed border-amber-500/30">
        <div className="text-center py-12">
          <TrendingDown className="w-12 h-12 text-amber-400/50 mx-auto mb-4" />
          <p className="text-gray-500 text-sm">Interactive simulation chart coming soon</p>
          <p className="text-gray-600 text-xs mt-1">See how UBI delays but doesn&apos;t prevent collapse</p>
        </div>
      </div>
    </div>
  );
}

function PublicOwnershipTab() {
  const successFlowDiagram = `flowchart LR
    A[🤖 AI Could<br/>Replace 25%] --> B[📈 Productivity<br/>Soars]
    B --> C{Who Owns<br/>the AI?}
    C -->|Public| D[💰 Profits →<br/>Public Treasury]
    D --> E[🎓 Education<br/>🏥 Healthcare<br/>🏠 Housing]
    D --> F[⏰ 25-Hour<br/>Work Week]
    E --> G[🛒 People<br/>Consume MORE]
    F --> G
    G --> H[✅ STABLE<br/>PROSPERITY]
    
    style A fill:#00b061,stroke:#fff,color:#fff
    style H fill:#00b061,stroke:#fff,color:#fff
    style D fill:#00b061,stroke:#fff,color:#fff`;

  return (
    <div className="space-y-8">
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
            This isn&apos;t a fantasy. It&apos;s the logical outcome when the productivity gains from AI
            are shared instead of hoarded. It&apos;s what abundance actually looks like.
          </p>
        </div>
      </div>

      {/* Premise Section */}
      <div>
        <h3 className="text-2xl font-bold text-white mb-4 flex items-center gap-3">
          <Building2 className="w-7 h-7 text-green-400" />
          The Premise
        </h3>
        <div className="bg-[var(--nc-dark-80)] rounded-xl p-6 space-y-4">
          <ul className="space-y-3 text-gray-300">
            <li className="flex items-start gap-3">
              <span className="text-green-400 mt-1">•</span>
              <span>Same AI capabilities: <strong className="text-white">25% of ALL workers could be replaced</strong> over 5 years</span>
            </li>
            <li className="flex items-start gap-3">
              <span className="text-green-400 mt-1">•</span>
              <span><strong className="text-green-400">CRITICAL DIFFERENCE:</strong> Public takes ownership of the &quot;commanding heights&quot;</span>
            </li>
          </ul>
          
          <div className="mt-4 p-4 bg-green-500/10 rounded-lg border border-green-500/30">
            <p className="text-gray-300 text-sm mb-4">
              <strong className="text-green-400">&quot;Commanding heights&quot;</strong> means: We the people take ownership of 
              insolvent critical financial, production, and services corporations, and run them ourselves for the benefit of all.
            </p>
            <h4 className="text-green-400 font-bold mb-3">What Gets Publicly Owned:</h4>
            <div className="grid md:grid-cols-2 gap-3 text-sm">
              <div className="flex items-center gap-2 text-gray-300">
                <Landmark className="w-4 h-4 text-green-400" />
                <span>Banks → public utilities</span>
              </div>
              <div className="flex items-center gap-2 text-gray-300">
                <Zap className="w-4 h-4 text-green-400" />
                <span>AI companies → publicly-owned</span>
              </div>
              <div className="flex items-center gap-2 text-gray-300">
                <Building2 className="w-4 h-4 text-green-400" />
                <span>Data centers, cloud infrastructure</span>
              </div>
              <div className="flex items-center gap-2 text-gray-300">
                <Globe className="w-4 h-4 text-green-400" />
                <span>Major automated industries</span>
              </div>
              <div className="flex items-center gap-2 text-gray-300 md:col-span-2">
                <Shield className="w-4 h-4 text-green-400" />
                <span>Other necessary but insolvent corporations critical to the economy</span>
              </div>
            </div>
          </div>
        </div>
      </div>

      {/* Why It Works */}
      <div>
        <h3 className="text-2xl font-bold text-white mb-4 flex items-center gap-3">
          <TrendingUp className="w-7 h-7 text-green-400" />
          The Flow Reversal: Why This Works
        </h3>
        <div className="bg-[var(--nc-dark-80)] rounded-xl p-6">
          <ZoomableDiagram title="The Flow Reversal" chart={successFlowDiagram} />
        </div>
      </div>

      {/* Key Mechanisms */}
      <div>
        <h3 className="text-2xl font-bold text-white mb-4 flex items-center gap-3">
          <Shield className="w-7 h-7 text-green-400" />
          Key Mechanisms
        </h3>
        
        <div className="grid md:grid-cols-2 gap-4">
          <div className="bg-[var(--nc-dark-80)] rounded-xl p-6">
            <div className="flex items-center gap-3 mb-3">
              <div className="w-10 h-10 rounded-lg bg-green-500/20 flex items-center justify-center">
                <Users className="w-5 h-5 text-green-400" />
              </div>
              <h4 className="text-white font-bold">Automation Benefits Everyone</h4>
            </div>
            <p className="text-gray-400 text-sm">
              When a publicly-owned AI firm automates, the savings go to <strong className="text-white">public programs</strong>, not CEO bonuses. 
              Productivity gains are shared.
            </p>
          </div>

          <div className="bg-[var(--nc-dark-80)] rounded-xl p-6">
            <div className="flex items-center gap-3 mb-3">
              <div className="w-10 h-10 rounded-lg bg-green-500/20 flex items-center justify-center">
                <Clock className="w-5 h-5 text-green-400" />
              </div>
              <h4 className="text-white font-bold">Work Redistribution</h4>
            </div>
            <p className="text-gray-400 text-sm">
              <strong className="text-white">25-hour work weeks</strong> mean jobs for everyone. 
              Instead of 75% employed at 40 hours, everyone works less. Same output, more leisure.
            </p>
          </div>

          <div className="bg-[var(--nc-dark-80)] rounded-xl p-6">
            <div className="flex items-center gap-3 mb-3">
              <div className="w-10 h-10 rounded-lg bg-green-500/20 flex items-center justify-center">
                <DollarSign className="w-5 h-5 text-green-400" />
              </div>
              <h4 className="text-white font-bold">No Tax Collection Problem</h4>
            </div>
            <p className="text-gray-400 text-sm">
              You <strong className="text-white">own the enterprises</strong>, you get the revenue directly. 
              No profit shifting, no tax avoidance, no enforcement nightmare.
            </p>
          </div>

          <div className="bg-[var(--nc-dark-80)] rounded-xl p-6">
            <div className="flex items-center gap-3 mb-3">
              <div className="w-10 h-10 rounded-lg bg-green-500/20 flex items-center justify-center">
                <Heart className="w-5 h-5 text-green-400" />
              </div>
              <h4 className="text-white font-bold">Consumption Maintained</h4>
            </div>
            <p className="text-gray-400 text-sm">
              People have income (from work + public dividend) <strong className="text-white">and time to spend it</strong>. 
              The demand side of the economy stays healthy.
            </p>
          </div>
        </div>
      </div>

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
            public for free. If GPS had been kept private, you&apos;d be paying a monthly subscription
            just to know where you are. Instead, it&apos;s free, and it generated trillions in
            economic value for everyone.
          </p>
          <p>
            <strong className="text-white">The Internet itself.</strong> Started as a publicly
            funded research project.
          </p>
          <p>
            AI is about to become more fundamental than all of them. More fundamental than roads.
            More fundamental than electricity. It&apos;s going to be the thing that does all the work,
            makes all the stuff, provides all the services. It&apos;s going to be the means of making
            a living for the entire human species.
          </p>
          <p className="text-green-400 font-semibold">
            So the question is pretty simple. Are we going to make the same smart choice with AI
            that we made with roads and GPS and the Internet? Or are we going to let five companies
            own the infrastructure of all human civilization and hope they&apos;re feeling generous?
          </p>
        </div>
      </div>

      {/* Timeline */}
      <div>
        <h3 className="text-2xl font-bold text-white mb-4 flex items-center gap-3">
          <Clock className="w-7 h-7 text-green-400" />
          Timeline
        </h3>
        <div className="bg-[var(--nc-dark-80)] rounded-xl p-6">
          <Timeline events={[
            { year: 'Year 0-3', title: 'Transition Begins', description: 'Public ownership legislation passed, banks transition to utilities, AI firms begin nonprofit conversion', color: 'green' },
            { year: 'Year 3-5', title: 'AI Displacement Absorbed', description: 'Workers shift to shorter work weeks instead of unemployment. Public dividend begins.', color: 'green' },
            { year: 'Year 5-10', title: 'New Equilibrium', description: 'More leisure, more consumption, stable growth. GDP per capita rises as productivity benefits all.', color: 'green' },
          ]} />
        </div>
      </div>

      {/* Outcome Stats */}
      <div>
        <h3 className="text-2xl font-bold text-white mb-4 flex items-center gap-3">
          <TrendingUp className="w-7 h-7 text-green-400" />
          Outcome by Year 10
        </h3>
        <div className="grid grid-cols-2 md:grid-cols-5 gap-4">
          <StatBox label="Unemployment" value="4%" trend="stable" color="green" />
          <StatBox label="Work Week" value="25 hrs" color="green" />
          <StatBox label="GDP per Capita" value="+40%" trend="up" color="green" />
          <StatBox label="Public Services" value="Fully Funded" color="green" />
          <StatBox label="Deficit" value="Sustainable" color="green" />
        </div>
      </div>

      {/* Mission for America Callout */}
      <div className="bg-gradient-to-r from-green-500/20 to-blue-500/20 rounded-xl p-6 border border-green-500/30">
        <div className="flex flex-col md:flex-row items-start md:items-center gap-4">
          <div className="flex-1">
            <h4 className="text-white font-bold text-lg mb-2">This is "The Mission for America"</h4>
            <p className="text-gray-300 text-sm">
              This scenario is the policy framework developed by New Consensus.
              Public ownership of key infrastructure has historical precedent and modern applications worldwide.
            </p>
          </div>
          <a 
            href="https://newconsensus.com/mfa"
            target="_blank"
            rel="noopener noreferrer"
            className="btn bg-green-500 hover:bg-green-400 text-black font-bold flex items-center gap-2 flex-shrink-0"
          >
            Learn More
            <ExternalLink className="w-4 h-4" />
          </a>
        </div>
      </div>

      {/* Chart Placeholder */}
      <div className="bg-[var(--nc-dark-80)] rounded-xl p-6 border-2 border-dashed border-green-500/30">
        <div className="text-center py-12">
          <TrendingUp className="w-12 h-12 text-green-400/50 mx-auto mb-4" />
          <p className="text-gray-500 text-sm">Interactive simulation chart coming soon</p>
          <p className="text-gray-600 text-xs mt-1">See how public ownership changes the outcome trajectory</p>
        </div>
      </div>
    </div>
  );
}

// Main page component
export default function ScenariosPage() {
  const [activeTab, setActiveTab] = useState<TabId>('baseline');

  const renderTabContent = () => {
    switch (activeTab) {
      case 'baseline':
        return <BaselineTab />;
      case 'ubi':
        return <UBITab />;
      case 'public':
        return <PublicOwnershipTab />;
    }
  };

  return (
    <div className="min-h-screen bg-[var(--nc-dark)]">
      {/* Hero Section */}
      <div className="bg-[var(--nc-dark)] text-white py-16 md:py-24 relative overflow-hidden border-b border-gray-800">
        {/* Background decorations */}
        <div className="absolute top-0 left-0 w-96 h-96 bg-[var(--nc-blue)] opacity-5 rounded-full blur-3xl -translate-x-1/2 -translate-y-1/2" />
        <div className="absolute bottom-0 right-0 w-96 h-96 bg-[var(--nc-violet)] opacity-5 rounded-full blur-3xl translate-x-1/2 translate-y-1/2" />
        
        <div className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 relative">
          <div className="text-center">
            <div className="inline-flex items-center gap-2 px-4 py-1.5 rounded-full text-sm font-medium mb-6 bg-white/10">
              <FlaskConical className="w-4 h-4" />
              <span>The Three Futures</span>
            </div>
            
            <h1 className="heading-display text-4xl md:text-5xl lg:text-6xl mb-6 text-white">
              Three Futures. <span className="text-[var(--nc-yellow)]">Only One of Them Is Good.</span>
            </h1>

            <p className="text-xl text-gray-300 mb-6 max-w-3xl mx-auto">
              Very soon, AI will be able to do a huge share of all jobs — better and cheaper than humans. What happens next depends on one question: <strong className="text-white">who owns the machines that do the work?</strong>
            </p>

            <div className="inline-flex items-center gap-2 px-5 py-3 rounded-lg bg-amber-500/20 border border-amber-500/30 text-amber-300">
              <AlertCircle className="w-5 h-5" />
              <span className="text-sm font-medium">
                These scenarios model what happens when AI permanently displaces <strong>a large share of all workers</strong>, with additional demand spiral effects
              </span>
            </div>
          </div>
        </div>
      </div>

      {/* Tab Navigation */}
      <div className="sticky top-0 z-20 bg-[var(--nc-dark-80)] border-b border-gray-700 shadow-lg">
        <div className="max-w-6xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="flex">
            {tabs.map((tab) => {
              const Icon = tab.icon;
              const isActive = activeTab === tab.id;
              
              return (
                <button
                  key={tab.id}
                  onClick={() => setActiveTab(tab.id)}
                  className={`
                    flex-1 flex items-center justify-center gap-2 md:gap-3 py-4 md:py-5 px-2 md:px-6
                    font-semibold text-sm md:text-base transition-all duration-200
                    border-b-4 ${isActive ? tab.borderColor : 'border-transparent'}
                    ${isActive ? `${tab.bgColor} ${tab.color}` : 'text-gray-400 hover:text-gray-200 hover:bg-white/5'}
                  `}
                >
                  <Icon className={`w-5 h-5 ${isActive ? tab.color : ''}`} />
                  <span className="hidden sm:inline">{tab.label}</span>
                  <span className="sm:hidden">{tab.shortLabel}</span>
                </button>
              );
            })}
          </div>
        </div>
      </div>

      {/* Tab Content */}
      <div className="max-w-6xl mx-auto px-4 sm:px-6 lg:px-8 py-12">
        {renderTabContent()}
      </div>

      {/* Bottom CTA Section */}
      <div className="bg-[var(--nc-dark-80)] border-t border-gray-700">
        <div className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 py-16 text-center">
          <h2 className="text-2xl md:text-3xl font-bold text-white mb-4">
            These aren&apos;t predictions. They&apos;re <span className="text-[var(--nc-yellow)]">simulations</span>.
          </h2>
          <p className="text-gray-400 max-w-2xl mx-auto mb-8">
            CrashLab models these scenarios with 1 million households, 50,000 firms, and real 
            economic dynamics. The math doesn&apos;t lie. The question is what we do about it.
          </p>
          
          <div className="flex flex-wrap justify-center gap-4">
            <Link 
              href="/simulate" 
              className="btn btn-primary flex items-center gap-2"
            >
              <Beaker className="w-4 h-4" />
              Run Simulations
              <ArrowRight className="w-4 h-4" />
            </Link>
            <Link 
              href="/methodology" 
              className="btn btn-outline-light flex items-center gap-2"
            >
              <FileText className="w-4 h-4" />
              Read the Methodology
            </Link>
            <a 
              href="https://newconsensus.com/mfa"
              target="_blank"
              rel="noopener noreferrer"
              className="btn btn-outline-light flex items-center gap-2"
            >
              <ExternalLink className="w-4 h-4" />
              Mission for America
            </a>
          </div>
        </div>
      </div>
    </div>
  );
}
