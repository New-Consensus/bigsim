'use client';

import { Coins, ArrowLeft } from 'lucide-react';
import Link from 'next/link';

export default function ReplicatorPage() {
  return (
    <div className="min-h-screen bg-[#0a0a0f]">
      {/* Hero */}
      <div className="bg-[var(--nc-dark)] text-white py-12 relative overflow-hidden border-b border-gray-800">
        <div className="absolute top-0 right-0 w-96 h-96 bg-purple-600 opacity-5 rounded-full blur-3xl translate-x-1/2 -translate-y-1/2 pointer-events-none" />
        <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8 relative z-10">
          <Link href="/" className="inline-flex items-center gap-2 text-gray-400 hover:text-white text-sm mb-6 transition">
            <ArrowLeft className="w-4 h-4" />
            Back to CrashLab
          </Link>
          <div className="flex items-center gap-3 mb-4">
            <div className="w-12 h-12 rounded-xl flex items-center justify-center bg-purple-900/30">
              <Coins className="w-6 h-6 text-purple-400" />
            </div>
            <h1 className="heading-display text-3xl md:text-4xl text-white">The Replicator Economy</h1>
          </div>
          <p className="text-lg text-gray-300 max-w-2xl">
            What happens when one company makes everything? Watch money flow through the economy 
            and see why any tax rate below 100% leads to infinite wealth concentration.
          </p>
        </div>
      </div>

      {/* Simulator iframe */}
      <div className="w-full">
        <iframe 
          src="/replicator-sim.html" 
          className="w-full border-0"
          style={{ 
            minHeight: 'calc(100vh - 200px)',
            height: '1200px',
            background: '#0a0a0f'
          }}
          title="Replicator Economy Simulator"
        />
      </div>
    </div>
  );
}
