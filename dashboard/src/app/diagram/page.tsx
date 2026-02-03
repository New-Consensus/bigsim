'use client';

import Link from 'next/link';
import dynamic from 'next/dynamic';
import { 
  Network, 
  BookOpen, 
  FileText,
  Github,
  ExternalLink,
  ZoomIn,
  Download
} from 'lucide-react';

const ZoomableDiagram = dynamic(() => import('@/components/ZoomableDiagram'), {
  ssr: false,
  loading: () => (
    <div className="bg-white rounded-lg p-8 animate-pulse flex items-center justify-center min-h-[600px]">
      <span className="text-gray-500">Loading diagram...</span>
    </div>
  ),
});

export default function DiagramPage() {
  return (
    <div className="min-h-screen bg-[var(--nc-cream)]">
      {/* Hero */}
      <div className="bg-[var(--nc-dark)] text-white py-16 relative overflow-hidden">
        <div className="absolute top-0 right-0 w-96 h-96 bg-[var(--nc-blue)] opacity-10 rounded-full blur-3xl translate-x-1/2 -translate-y-1/2" />
        
        <div className="max-w-6xl mx-auto px-4 sm:px-6 lg:px-8 relative">
          <div className="inline-flex items-center gap-2 px-4 py-1.5 rounded-full text-sm font-medium mb-6" style={{ backgroundColor: 'rgba(150, 162, 255, 0.2)' }}>
            <Network className="w-4 h-4" />
            <span>System architecture</span>
          </div>
          <h1 className="heading-display text-4xl md:text-5xl mb-6">The complete model</h1>
          <p className="text-xl text-gray-300 max-w-2xl mb-8">
            One comprehensive diagram showing all agents, markets, flows, and feedback loops in our economic simulation.
          </p>
          <div className="flex flex-wrap gap-4">
            <Link 
              href="/specification" 
              className="btn btn-primary flex items-center gap-2"
            >
              <FileText className="w-4 h-4" />
              Full specification
            </Link>
            <Link 
              href="/methodology" 
              className="btn btn-outline border-white text-white hover:bg-white hover:text-[var(--nc-dark)] flex items-center gap-2"
            >
              <BookOpen className="w-4 h-4" />
              Methodology
            </Link>
          </div>
        </div>
      </div>

      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-12">
        
        {/* Instructions */}
        <div className="bg-blue-50 border border-blue-200 rounded-xl p-4 mb-8 flex items-center gap-3">
          <ZoomIn className="w-5 h-5 text-blue-600 flex-shrink-0" />
          <p className="text-blue-800 text-sm">
            <strong>Tip:</strong> Click and drag to pan. Use scroll wheel or pinch to zoom. Click the expand button for fullscreen view.
          </p>
        </div>

        {/* Main comprehensive diagram */}
        <div className="bg-white rounded-2xl shadow-lg border border-[var(--color-border)] p-6 mb-12">
          <h2 className="text-2xl font-bold mb-6 text-[var(--nc-dark)]">Complete economic flow</h2>
          <ZoomableDiagram 
            title="CrashLab Economic Model" 
            chart={`
flowchart TB
    subgraph Households["👥 HOUSEHOLDS (1M)"]
        direction TB
        HH_wealth["💰 Wealth/Savings"]
        HH_income["📥 Income<br/>(Wages + Dividends + Benefits)"]
        HH_consumption["🛒 Consumption<br/>MPC × Income + 2% Wealth"]
        HH_labor["👤 Labor Supply"]
        HH_search["🔍 Job Search<br/>(sample 3 firms)"]
    end
    
    subgraph Firms["🏭 FIRMS (50K)"]
        direction TB
        F_production["⚙️ Production<br/>Y = min(A×L, K/κ)"]
        F_inventory["📦 Inventory<br/>(target: 2 months)"]
        F_pricing["💵 Pricing<br/>p = (w/A) × (1+μ)"]
        F_hiring["👔 Hiring/Firing<br/>(asymmetric adjustment)"]
        F_wages["💸 Wage Posting"]
        F_profits["📈 Profits"]
        F_cash["🏦 Cash Holdings"]
    end
    
    subgraph Banks["🏦 BANKS (3)"]
        direction TB
        B_deposits["💳 Deposits<br/>(3% interest)"]
        B_loans["💰 Loans<br/>(7% interest)"]
        B_reserves["🔒 Reserves (10%)"]
        B_capital["📊 Capital (8% req)"]
    end
    
    subgraph Government["🏛️ GOVERNMENT"]
        direction TB
        G_taxes["📋 Tax Collection<br/>16% income + 10% corporate"]
        G_spending["💵 Spending<br/>(counter-cyclical)"]
        G_transfers["🤝 Transfers<br/>(unemployment benefits)"]
    end
    
    subgraph LaborMarket["⚡ LABOR MARKET"]
        LM_matching["Decentralized Matching"]
        LM_wages["Wage Determination"]
    end
    
    subgraph GoodsMarket["🛍️ GOODS MARKET"]
        GM_demand["Logit Demand Allocation"]
        GM_prices["Price Competition"]
    end
    
    subgraph CreditMarket["💳 CREDIT MARKET"]
        CM_working["Working Capital"]
        CM_investment["Investment Loans"]
    end

    %% Household flows
    HH_income --> HH_wealth
    HH_wealth --> HH_consumption
    HH_labor --> LM_matching
    HH_search --> LM_matching
    
    %% Labor market
    LM_matching --> F_hiring
    LM_wages --> F_wages
    F_wages --> HH_income
    
    %% Production & goods market
    F_production --> F_inventory
    F_inventory --> GM_demand
    F_pricing --> GM_prices
    HH_consumption --> GM_demand
    GM_demand --> F_profits
    
    %% Banking
    HH_wealth --> B_deposits
    B_deposits --> B_reserves
    B_loans --> CM_working
    B_loans --> CM_investment
    CM_working --> F_cash
    CM_investment --> F_production
    F_cash --> B_deposits
    
    %% Government
    HH_income -.->|"16%"| G_taxes
    F_profits -.->|"10%"| G_taxes
    G_spending --> GM_demand
    G_transfers --> HH_income
    
    %% Dividends
    F_profits -->|"Dividends"| HH_income

    %% Styling
    style Households fill:#96a2ff,color:#fff
    style Firms fill:#00b061,color:#fff
    style Banks fill:#f9da49,color:#191818
    style Government fill:#7c3aed,color:#fff
    style LaborMarket fill:#3b82f6,color:#fff
    style GoodsMarket fill:#22c55e,color:#fff
    style CreditMarket fill:#f59e0b,color:#fff
            `} 
          />
        </div>

        {/* Feedback loops diagram */}
        <div className="bg-white rounded-2xl shadow-lg border border-[var(--color-border)] p-6 mb-12">
          <h2 className="text-2xl font-bold mb-6 text-[var(--nc-dark)]">Key feedback loops</h2>
          <ZoomableDiagram 
            title="Economic Feedback Loops" 
            chart={`
flowchart LR
    subgraph PositiveLoop["🔄 DEMAND SPIRAL (Positive Feedback)"]
        direction LR
        P1["📉 Job Losses"] --> P2["💸 Less Income"]
        P2 --> P3["🛒 Less Spending"]
        P3 --> P4["📉 Less Revenue"]
        P4 --> P5["🏭 More Layoffs"]
        P5 --> P1
    end
    
    subgraph NegativeLoop["⚖️ STABILIZERS (Negative Feedback)"]
        direction LR
        N1["📉 Job Losses"] --> N2["🤝 UI Benefits Kick In"]
        N2 --> N3["💰 Some Spending Maintained"]
        N3 --> N4["📊 Revenue Partially Stabilized"]
        N4 --> N5["👔 Fewer Additional Layoffs"]
        N5 -.-> N1
    end
    
    subgraph PriceLoop["💵 PRICE ADJUSTMENT"]
        direction LR
        PR1["📦 High Inventory"] --> PR2["💵 Lower Markup"]
        PR2 --> PR3["🛒 More Sales"]
        PR3 --> PR4["📦 Lower Inventory"]
        PR4 --> PR5["💵 Higher Markup"]
        PR5 --> PR1
    end
    
    subgraph WageLoop["💸 WAGE DYNAMICS"]
        direction LR
        W1["📈 High Turnover"] --> W2["💸 Raise Wages"]
        W2 --> W3["👤 More Applicants"]
        W3 --> W4["📉 Lower Turnover"]
        W4 --> W5["💸 Stable Wages"]
        W5 -.-> W1
    end

    style PositiveLoop fill:#fee2e2,stroke:#ef4444
    style NegativeLoop fill:#d1fae5,stroke:#22c55e
    style PriceLoop fill:#fef3c7,stroke:#f59e0b
    style WageLoop fill:#dbeafe,stroke:#3b82f6
            `} 
          />
        </div>

        {/* Time step sequence */}
        <div className="bg-white rounded-2xl shadow-lg border border-[var(--color-border)] p-6 mb-12">
          <h2 className="text-2xl font-bold mb-6 text-[var(--nc-dark)]">Monthly simulation cycle</h2>
          <p className="text-[var(--nc-dark-70)] mb-6">
            Each simulated month consists of 18 ordered phases. The sequence ensures stock-flow consistency: every dollar paid is received, every good sold is bought.
          </p>
          <ZoomableDiagram 
            title="Simulation Step Sequence" 
            chart={`
flowchart LR
    subgraph Morning["🌅 MORNING"]
        M1["1. Production Planning"]
        M2["2. Goods Production"]
        M3["3. Inventory Update"]
    end
    
    subgraph Midday["☀️ MIDDAY"]
        M4["4. Labor Demand Calc"]
        M5["5. Wage Posting"]
        M6["6. Job Search (Employed)"]
        M7["7. Hiring Round"]
        M8["8. Firing Round"]
    end
    
    subgraph Afternoon["🌤️ AFTERNOON"]
        A1["9. Wage Payment"]
        A2["10. Tax Collection"]
        A3["11. Dividend Distribution"]
        A4["12. Transfer Payments"]
    end
    
    subgraph Evening["🌙 EVENING"]
        E1["13. Consumption Decision"]
        E2["14. Goods Market"]
        E3["15. Revenue Collection"]
        E4["16. Credit Operations"]
        E5["17. Interest Payments"]
        E6["18. End-of-Period Accounting"]
    end
    
    Morning --> Midday --> Afternoon --> Evening
    
    style Morning fill:#fef3c7,stroke:#f59e0b
    style Midday fill:#dbeafe,stroke:#3b82f6
    style Afternoon fill:#d1fae5,stroke:#22c55e
    style Evening fill:#ede9fe,stroke:#7c3aed
            `} 
          />
        </div>

        {/* Legend / Key */}
        <div className="bg-white rounded-2xl shadow-lg border border-[var(--color-border)] p-6">
          <h2 className="text-2xl font-bold mb-6 text-[var(--nc-dark)]">Key to diagram elements</h2>
          <div className="grid md:grid-cols-2 lg:grid-cols-4 gap-6">
            <div className="space-y-3">
              <h3 className="font-bold text-[var(--nc-dark)]">Agent types</h3>
              <div className="space-y-2 text-sm">
                <div className="flex items-center gap-2">
                  <div className="w-4 h-4 rounded bg-[#96a2ff]"></div>
                  <span>Households (1M)</span>
                </div>
                <div className="flex items-center gap-2">
                  <div className="w-4 h-4 rounded bg-[#00b061]"></div>
                  <span>Firms (50K)</span>
                </div>
                <div className="flex items-center gap-2">
                  <div className="w-4 h-4 rounded bg-[#f9da49]"></div>
                  <span>Banks (3)</span>
                </div>
                <div className="flex items-center gap-2">
                  <div className="w-4 h-4 rounded bg-[#7c3aed]"></div>
                  <span>Government (1)</span>
                </div>
              </div>
            </div>
            
            <div className="space-y-3">
              <h3 className="font-bold text-[var(--nc-dark)]">Markets</h3>
              <div className="space-y-2 text-sm">
                <div className="flex items-center gap-2">
                  <div className="w-4 h-4 rounded bg-[#3b82f6]"></div>
                  <span>Labor market</span>
                </div>
                <div className="flex items-center gap-2">
                  <div className="w-4 h-4 rounded bg-[#22c55e]"></div>
                  <span>Goods market</span>
                </div>
                <div className="flex items-center gap-2">
                  <div className="w-4 h-4 rounded bg-[#f59e0b]"></div>
                  <span>Credit market</span>
                </div>
              </div>
            </div>
            
            <div className="space-y-3">
              <h3 className="font-bold text-[var(--nc-dark)]">Flow types</h3>
              <div className="space-y-2 text-sm">
                <div className="flex items-center gap-2">
                  <div className="w-8 h-0.5 bg-gray-800"></div>
                  <span>Money/goods flow</span>
                </div>
                <div className="flex items-center gap-2">
                  <div className="w-8 h-0.5 bg-gray-800 border-dashed border-t-2 border-gray-400"></div>
                  <span>Tax flow</span>
                </div>
              </div>
            </div>
            
            <div className="space-y-3">
              <h3 className="font-bold text-[var(--nc-dark)]">Feedback loops</h3>
              <div className="space-y-2 text-sm">
                <div className="flex items-center gap-2">
                  <div className="w-4 h-4 rounded bg-red-100 border border-red-400"></div>
                  <span>Destabilizing (positive)</span>
                </div>
                <div className="flex items-center gap-2">
                  <div className="w-4 h-4 rounded bg-green-100 border border-green-400"></div>
                  <span>Stabilizing (negative)</span>
                </div>
              </div>
            </div>
          </div>
        </div>

        {/* Links to other pages */}
        <div className="mt-12 flex flex-wrap gap-4 justify-center">
          <Link 
            href="/specification" 
            className="btn btn-primary flex items-center gap-2"
          >
            <FileText className="w-4 h-4" />
            Full specification
          </Link>
          <Link 
            href="/methodology" 
            className="btn btn-secondary flex items-center gap-2"
          >
            <BookOpen className="w-4 h-4" />
            Methodology
          </Link>
          <a 
            href="https://github.com/New-Consensus/crashlab-simulator" 
            target="_blank"
            rel="noopener noreferrer"
            className="btn btn-outline flex items-center gap-2"
          >
            <Github className="w-4 h-4" />
            Source code
            <ExternalLink className="w-3 h-3" />
          </a>
        </div>
      </div>
    </div>
  );
}
