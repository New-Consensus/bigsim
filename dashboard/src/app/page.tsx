'use client';

import Link from 'next/link';
import { useState, useEffect } from 'react';

export default function LandingPage() {
  return (
    <div className="bg-slate-50">
      {/* Hero Section */}
      <section className="relative bg-gradient-to-br from-slate-900 via-blue-900 to-slate-900 text-white overflow-hidden">
        <div className="absolute inset-0 bg-[url('/grid.svg')] opacity-20"></div>
        <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-24 md:py-32">
          <div className="max-w-3xl">
            <div className="inline-flex items-center gap-2 bg-blue-500/20 text-blue-300 px-4 py-2 rounded-full text-sm mb-6">
              <span className="animate-pulse">●</span>
              A project of New Consensus
            </div>
            <h1 className="text-4xl md:text-6xl font-bold mb-6 leading-tight">
              What happens when AI can do{' '}
              <span className="text-transparent bg-clip-text bg-gradient-to-r from-blue-400 to-cyan-400">
                most jobs
              </span>{' '}
              better than humans?
            </h1>
            <p className="text-xl text-gray-300 mb-8 leading-relaxed">
              CrashLab is an economic simulator that helps policymakers, researchers, 
              and citizens understand AI's impact on the economy—before it's too late to prepare.
            </p>
            <div className="flex flex-wrap gap-4">
              <Link 
                href="/simulate" 
                className="bg-blue-600 hover:bg-blue-700 text-white px-8 py-4 rounded-lg font-semibold text-lg transition transform hover:scale-105"
              >
                🚀 Launch Simulator
              </Link>
              <Link 
                href="/explained" 
                className="bg-white/10 hover:bg-white/20 text-white px-8 py-4 rounded-lg font-semibold text-lg transition border border-white/20"
              >
                📖 Learn How It Works
              </Link>
            </div>
          </div>
        </div>
        {/* Decorative elements */}
        <div className="absolute top-20 right-20 w-72 h-72 bg-blue-500 rounded-full blur-[128px] opacity-30"></div>
        <div className="absolute bottom-20 right-40 w-96 h-96 bg-cyan-500 rounded-full blur-[128px] opacity-20"></div>
      </section>

      {/* Problem Section */}
      <section className="py-20 bg-white">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="max-w-3xl mx-auto text-center mb-16">
            <h2 className="text-3xl md:text-4xl font-bold text-slate-900 mb-6">
              The Demand Spiral Problem
            </h2>
            <p className="text-xl text-slate-600">
              Our economy depends on workers earning wages and spending them. 
              AI threatens to break this fundamental cycle.
            </p>
          </div>

          <div className="grid md:grid-cols-2 gap-12 items-center">
            <div className="space-y-6">
              <FlowStep 
                number={1}
                title="AI Replaces Workers"
                description="Firms adopt AI to reduce labor costs. Fewer workers are needed."
                color="red"
              />
              <FlowStep 
                number={2}
                title="Incomes Collapse"
                description="Displaced workers lose their wages. Unemployment rises."
                color="orange"
              />
              <FlowStep 
                number={3}
                title="Spending Falls"
                description="Without income, households cut consumption dramatically."
                color="yellow"
              />
              <FlowStep 
                number={4}
                title="Demand Collapses"
                description="Businesses see falling revenue. They cut more workers. Repeat."
                color="red"
              />
            </div>
            <div className="bg-slate-100 rounded-2xl p-8">
              <CircularFlowDiagram />
            </div>
          </div>
        </div>
      </section>

      {/* Solution Section */}
      <section className="py-20 bg-slate-900 text-white">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="max-w-3xl mx-auto text-center mb-16">
            <h2 className="text-3xl md:text-4xl font-bold mb-6">
              Simulation Before Reality
            </h2>
            <p className="text-xl text-gray-300">
              CrashLab lets you test economic scenarios and policy interventions 
              in a safe environment—before trying them in the real world.
            </p>
          </div>

          <div className="grid md:grid-cols-3 gap-8">
            <FeatureCard
              icon="🧪"
              title="Test Policies"
              description="What happens with UBI? Job guarantees? Different tax structures? Find out in simulation."
            />
            <FeatureCard
              icon="📊"
              title="Understand Dynamics"
              description="Watch how feedback loops amplify small changes into economic crises—or stability."
            />
            <FeatureCard
              icon="🔬"
              title="Open Science"
              description="All assumptions visible. All code open source. Challenge our model, improve it."
            />
          </div>
        </div>
      </section>

      {/* How It Works Preview */}
      <section className="py-20 bg-white">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="max-w-3xl mx-auto text-center mb-16">
            <h2 className="text-3xl md:text-4xl font-bold text-slate-900 mb-6">
              Agent-Based Economics
            </h2>
            <p className="text-xl text-slate-600">
              Unlike traditional models, CrashLab simulates individual households and firms 
              making decisions—then watches macroeconomic patterns emerge.
            </p>
          </div>

          <div className="grid md:grid-cols-4 gap-6">
            <AgentCard
              icon="👥"
              count="1,000"
              title="Households"
              items={['Earn wages', 'Spend money', 'Save wealth', 'Search for jobs']}
            />
            <AgentCard
              icon="🏭"
              count="100"
              title="Firms"
              items={['Hire workers', 'Produce goods', 'Set prices', 'Can go bankrupt']}
            />
            <AgentCard
              icon="🏛️"
              count="1"
              title="Government"
              items={['Collects taxes', 'Provides safety net', 'Counter-cyclical policy']}
            />
            <AgentCard
              icon="🏦"
              count="1"
              title="Banking System"
              items={['Provides credit', 'Holds deposits', 'Can be recapitalized']}
            />
          </div>
        </div>
      </section>

      {/* Key Finding */}
      <section className="py-20 bg-red-50">
        <div className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 text-center">
          <div className="text-6xl mb-6">⚠️</div>
          <h2 className="text-3xl md:text-4xl font-bold text-slate-900 mb-6">
            Key Finding: The 56% Equilibrium
          </h2>
          <p className="text-xl text-slate-700 mb-8">
            In our baseline simulations without policy intervention, the economy naturally 
            settles into a <strong className="text-red-600">56% unemployment equilibrium</strong> within 10 years.
          </p>
          <p className="text-lg text-slate-600 mb-8">
            This isn't a bug—it's the math of circular flow when demand spirals aren't stopped.
            It's why policy matters.
          </p>
          <Link 
            href="/simulate" 
            className="inline-block bg-red-600 hover:bg-red-700 text-white px-8 py-4 rounded-lg font-semibold text-lg transition"
          >
            Run the Simulation Yourself
          </Link>
        </div>
      </section>

      {/* CTA Section */}
      <section className="py-20 bg-gradient-to-br from-blue-600 to-blue-800 text-white">
        <div className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 text-center">
          <h2 className="text-3xl md:text-4xl font-bold mb-6">
            Ready to Explore?
          </h2>
          <p className="text-xl text-blue-100 mb-8">
            Whether you're a policymaker, researcher, or curious citizen—CrashLab 
            gives you the tools to understand our economic future.
          </p>
          <div className="flex flex-wrap justify-center gap-4">
            <Link 
              href="/simulate" 
              className="bg-white text-blue-700 hover:bg-blue-50 px-8 py-4 rounded-lg font-semibold text-lg transition"
            >
              🚀 Launch Simulator
            </Link>
            <Link 
              href="/methodology" 
              className="bg-blue-700 hover:bg-blue-800 text-white px-8 py-4 rounded-lg font-semibold text-lg transition border border-blue-500"
            >
              📚 Read the Docs
            </Link>
          </div>
        </div>
      </section>
    </div>
  );
}

function FlowStep({ number, title, description, color }: { 
  number: number; 
  title: string; 
  description: string;
  color: string;
}) {
  const colorMap: Record<string, string> = {
    red: 'bg-red-500',
    orange: 'bg-orange-500',
    yellow: 'bg-yellow-500',
  };

  return (
    <div className="flex gap-4 items-start">
      <div className={`${colorMap[color]} text-white w-10 h-10 rounded-full flex items-center justify-center font-bold shrink-0`}>
        {number}
      </div>
      <div>
        <h3 className="font-semibold text-slate-900 text-lg">{title}</h3>
        <p className="text-slate-600">{description}</p>
      </div>
    </div>
  );
}

function CircularFlowDiagram() {
  return (
    <div className="text-center">
      <svg viewBox="0 0 400 300" className="w-full h-auto">
        {/* Households */}
        <rect x="20" y="120" width="100" height="60" rx="8" fill="#3b82f6" />
        <text x="70" y="145" textAnchor="middle" fill="white" fontSize="12" fontWeight="bold">Households</text>
        <text x="70" y="162" textAnchor="middle" fill="white" fontSize="10">Workers</text>
        
        {/* Firms */}
        <rect x="280" y="120" width="100" height="60" rx="8" fill="#10b981" />
        <text x="330" y="145" textAnchor="middle" fill="white" fontSize="12" fontWeight="bold">Firms</text>
        <text x="330" y="162" textAnchor="middle" fill="white" fontSize="10">Producers</text>
        
        {/* Top arrow - Wages */}
        <path d="M 280 130 Q 200 50 120 130" fill="none" stroke="#3b82f6" strokeWidth="3" markerEnd="url(#arrowBlue)"/>
        <text x="200" y="60" textAnchor="middle" fill="#3b82f6" fontSize="11" fontWeight="bold">Wages 💰</text>
        
        {/* Bottom arrow - Spending */}
        <path d="M 120 170 Q 200 250 280 170" fill="none" stroke="#10b981" strokeWidth="3" markerEnd="url(#arrowGreen)"/>
        <text x="200" y="240" textAnchor="middle" fill="#10b981" fontSize="11" fontWeight="bold">Spending 🛒</text>
        
        {/* Arrow markers */}
        <defs>
          <marker id="arrowBlue" markerWidth="10" markerHeight="7" refX="9" refY="3.5" orient="auto">
            <polygon points="0 0, 10 3.5, 0 7" fill="#3b82f6" />
          </marker>
          <marker id="arrowGreen" markerWidth="10" markerHeight="7" refX="9" refY="3.5" orient="auto">
            <polygon points="0 0, 10 3.5, 0 7" fill="#10b981" />
          </marker>
        </defs>
        
        {/* AI Disruption */}
        <text x="330" y="100" textAnchor="middle" fill="#ef4444" fontSize="20">🤖</text>
        <text x="330" y="200" textAnchor="middle" fill="#ef4444" fontSize="9">AI replaces workers</text>
      </svg>
      <p className="text-sm text-slate-500 mt-4">
        The circular flow: workers earn wages and spend them. AI threatens to break this cycle.
      </p>
    </div>
  );
}

function FeatureCard({ icon, title, description }: { icon: string; title: string; description: string }) {
  return (
    <div className="bg-slate-800 rounded-xl p-6 hover:bg-slate-750 transition">
      <div className="text-4xl mb-4">{icon}</div>
      <h3 className="text-xl font-semibold mb-2">{title}</h3>
      <p className="text-gray-400">{description}</p>
    </div>
  );
}

function AgentCard({ icon, count, title, items }: { 
  icon: string; 
  count: string;
  title: string; 
  items: string[];
}) {
  return (
    <div className="bg-slate-50 rounded-xl p-6 border border-slate-200">
      <div className="text-4xl mb-2">{icon}</div>
      <div className="text-3xl font-bold text-slate-900">{count}</div>
      <h3 className="text-lg font-semibold text-slate-700 mb-3">{title}</h3>
      <ul className="text-sm text-slate-600 space-y-1">
        {items.map((item, i) => (
          <li key={i} className="flex items-center gap-2">
            <span className="text-blue-500">•</span>
            {item}
          </li>
        ))}
      </ul>
    </div>
  );
}
