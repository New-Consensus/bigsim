'use client';

import Link from 'next/link';
import { InlineMath, BlockMath } from 'react-katex';
import 'katex/dist/katex.min.css';
import { 
  FileText, 
  Network,
  Users,
  Factory,
  Landmark,
  Banknote,
  ShoppingCart,
  Briefcase,
  ArrowRight,
  BookOpen,
  Github,
  ExternalLink,
  Check
} from 'lucide-react';

// Math components
function MathVar({ children }: { children: string }) {
  return <InlineMath math={children} />;
}

function MathBlock({ children }: { children: string }) {
  return (
    <div className="my-4 overflow-x-auto">
      <BlockMath math={children} />
    </div>
  );
}

export default function SpecificationPage() {
  return (
    <div className="min-h-screen bg-[var(--nc-cream)]">
      {/* Hero */}
      <div className="bg-[var(--nc-dark)] text-white py-16 relative overflow-hidden">
        <div className="absolute top-0 right-0 w-96 h-96 bg-[var(--nc-green)] opacity-10 rounded-full blur-3xl translate-x-1/2 -translate-y-1/2" />
        
        <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8 relative">
          <div className="inline-flex items-center gap-2 px-4 py-1.5 rounded-full text-sm font-medium mb-6" style={{ backgroundColor: 'rgba(0, 176, 97, 0.2)' }}>
            <FileText className="w-4 h-4" />
            <span>Complete reference</span>
          </div>
          <h1 className="heading-display text-4xl md:text-5xl mb-6">Model specification</h1>
          <p className="text-xl text-gray-300 max-w-2xl mb-8">
            Every entity, variable, relation, and rule in the CrashLab economic model, documented in logical order.
          </p>
          <div className="flex flex-wrap gap-4">
            <Link 
              href="/diagram" 
              className="btn btn-primary flex items-center gap-2"
            >
              <Network className="w-4 h-4" />
              Visual diagram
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

      <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8 py-12">
        
        {/* Table of Contents */}
        <nav className="bg-white rounded-2xl shadow-lg p-6 mb-12 border border-[var(--color-border)]">
          <h2 className="font-bold text-lg mb-4">Contents</h2>
          <div className="grid md:grid-cols-3 gap-2 text-sm">
            <a href="#entities" className="text-[var(--nc-blue)] hover:underline">1. Entities</a>
            <a href="#variables" className="text-[var(--nc-blue)] hover:underline">2. State variables</a>
            <a href="#parameters" className="text-[var(--nc-blue)] hover:underline">3. Parameters</a>
            <a href="#markets" className="text-[var(--nc-blue)] hover:underline">4. Market rules</a>
            <a href="#behaviors" className="text-[var(--nc-blue)] hover:underline">5. Agent behaviors</a>
            <a href="#flows" className="text-[var(--nc-blue)] hover:underline">6. Money flows</a>
            <a href="#stabilizers" className="text-[var(--nc-blue)] hover:underline">7. Stabilizers</a>
            <a href="#sequence" className="text-[var(--nc-blue)] hover:underline">8. Time sequence</a>
            <a href="#constraints" className="text-[var(--nc-blue)] hover:underline">9. Constraints</a>
          </div>
        </nav>

        <div className="space-y-16">
          
          {/* Section 1: Entities */}
          <section id="entities">
            <h2 className="text-3xl font-bold mb-8 flex items-center gap-3 text-[var(--nc-dark)]">
              <span className="w-10 h-10 rounded-full bg-[var(--nc-blue)] text-white flex items-center justify-center text-lg">1</span>
              Entities
            </h2>
            
            <div className="space-y-6">
              <EntityCard 
                icon={<Users className="w-6 h-6" />}
                name="Household"
                symbol="h ∈ {1, ..., H}"
                count="H = 1,000,000"
                color="blue"
                description="Workers, consumers, and savers. Each household can be employed or unemployed, earns income, consumes goods, and accumulates wealth."
              />
              
              <EntityCard 
                icon={<Factory className="w-6 h-6" />}
                name="Firm"
                symbol="f ∈ {1, ..., F}"
                count="F = 50,000"
                color="green"
                description="Producers and employers. Each firm hires workers, produces goods, sets prices and wages, manages inventory, and can go bankrupt."
              />
              
              <EntityCard 
                icon={<Banknote className="w-6 h-6" />}
                name="Bank"
                symbol="b ∈ {1, ..., B}"
                count="B = 3"
                color="gold"
                description="Credit intermediaries. Banks hold deposits, make loans, and can be recapitalized by government if insolvent."
              />
              
              <EntityCard 
                icon={<Landmark className="w-6 h-6" />}
                name="Government"
                symbol="G"
                count="N = 1"
                color="violet"
                description="Fiscal authority. Collects taxes, provides unemployment benefits, engages in counter-cyclical spending."
              />
            </div>
          </section>

          {/* Section 2: State Variables */}
          <section id="variables">
            <h2 className="text-3xl font-bold mb-8 flex items-center gap-3 text-[var(--nc-dark)]">
              <span className="w-10 h-10 rounded-full bg-[var(--nc-green)] text-white flex items-center justify-center text-lg">2</span>
              State variables
            </h2>
            
            <div className="space-y-8">
              <VariableTable 
                title="Household variables"
                icon={<Users className="w-5 h-5" />}
                color="blue"
                variables={[
                  { symbol: "W_h", name: "Wealth", description: "Accumulated savings", init: "LogNormal(μ=100, σ=0.5)" },
                  { symbol: "w_h", name: "Wage", description: "Current wage (if employed)", init: "Employer's posted wage" },
                  { symbol: "MPC_h", name: "Marginal propensity to consume", description: "Fraction of income spent", init: "Uniform[0.5, 0.95]" },
                  { symbol: "e_h", name: "Employment status", description: "1 if employed, 0 if not", init: "{0, 1}" },
                  { symbol: "emp_h", name: "Employer", description: "Firm ID of employer", init: "Firm ID or null" },
                  { symbol: "tenure_h", name: "Tenure", description: "Months at current job", init: "0" },
                ]}
              />
              
              <VariableTable 
                title="Firm variables"
                icon={<Factory className="w-5 h-5" />}
                color="green"
                variables={[
                  { symbol: "K_f", name: "Capital", description: "Capital stock", init: "1000" },
                  { symbol: "L_f", name: "Labor", description: "Number of employees", init: "H/F = 20" },
                  { symbol: "I_f", name: "Inventory", description: "Goods in stock", init: "2 × expected demand" },
                  { symbol: "p_f", name: "Price", description: "Product price", init: "cost × (1 + μ)" },
                  { symbol: "w^p_f", name: "Posted wage", description: "Wage offered to new hires", init: "Base wage × (1 ± 0.15)" },
                  { symbol: "\\mu_f", name: "Markup", description: "Price markup over cost", init: "Uniform[0.15, 0.25]" },
                  { symbol: "A_f", name: "Productivity", description: "Total factor productivity", init: "1.0" },
                  { symbol: "cash_f", name: "Cash", description: "Cash holdings", init: "1000" },
                  { symbol: "debt_f", name: "Debt", description: "Outstanding loans", init: "0" },
                ]}
              />
              
              <VariableTable 
                title="Bank variables"
                icon={<Banknote className="w-5 h-5" />}
                color="gold"
                variables={[
                  { symbol: "D_b", name: "Deposits", description: "Total deposits held", init: "Sum of household wealth" },
                  { symbol: "L_b", name: "Loans", description: "Outstanding loans", init: "0" },
                  { symbol: "R_b", name: "Reserves", description: "Reserve holdings", init: "10% of deposits" },
                  { symbol: "E_b", name: "Equity", description: "Bank capital", init: "8% of assets" },
                ]}
              />
              
              <VariableTable 
                title="Government variables"
                icon={<Landmark className="w-5 h-5" />}
                color="violet"
                variables={[
                  { symbol: "T", name: "Tax revenue", description: "Total taxes collected", init: "0" },
                  { symbol: "G", name: "Spending", description: "Government expenditure", init: "16% of GDP" },
                  { symbol: "B", name: "Debt", description: "Government debt", init: "0" },
                ]}
              />
            </div>
          </section>

          {/* Section 3: Parameters */}
          <section id="parameters">
            <h2 className="text-3xl font-bold mb-8 flex items-center gap-3 text-[var(--nc-dark)]">
              <span className="w-10 h-10 rounded-full bg-[var(--nc-violet)] text-white flex items-center justify-center text-lg">3</span>
              Parameters
            </h2>
            
            <div className="bg-white rounded-xl border border-[var(--color-border)] overflow-hidden">
              <table className="w-full text-sm">
                <thead className="bg-gray-50">
                  <tr>
                    <th className="px-4 py-3 text-left font-semibold">Parameter</th>
                    <th className="px-4 py-3 text-left font-semibold">Value</th>
                    <th className="px-4 py-3 text-left font-semibold">Description</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-gray-100">
                  <tr><td className="px-4 py-2 font-mono">τ_y</td><td className="px-4 py-2">0.16</td><td className="px-4 py-2">Income tax rate</td></tr>
                  <tr><td className="px-4 py-2 font-mono">τ_π</td><td className="px-4 py-2">0.10</td><td className="px-4 py-2">Corporate tax rate</td></tr>
                  <tr><td className="px-4 py-2 font-mono">r_d</td><td className="px-4 py-2">0.03</td><td className="px-4 py-2">Deposit interest rate (annual)</td></tr>
                  <tr><td className="px-4 py-2 font-mono">r_l</td><td className="px-4 py-2">0.07</td><td className="px-4 py-2">Lending interest rate (annual)</td></tr>
                  <tr><td className="px-4 py-2 font-mono">ρ</td><td className="px-4 py-2">0.10</td><td className="px-4 py-2">Reserve requirement</td></tr>
                  <tr><td className="px-4 py-2 font-mono">κ</td><td className="px-4 py-2">0.08</td><td className="px-4 py-2">Capital requirement</td></tr>
                  <tr><td className="px-4 py-2 font-mono">β</td><td className="px-4 py-2">2.0</td><td className="px-4 py-2">Price sensitivity in demand</td></tr>
                  <tr><td className="px-4 py-2 font-mono">δ</td><td className="px-4 py-2">0.02</td><td className="px-4 py-2">Inventory depreciation rate</td></tr>
                  <tr><td className="px-4 py-2 font-mono">α_p</td><td className="px-4 py-2">0.03</td><td className="px-4 py-2">Price adjustment speed</td></tr>
                  <tr><td className="px-4 py-2 font-mono">α_w</td><td className="px-4 py-2">0.05</td><td className="px-4 py-2">Wage adjustment speed (up)</td></tr>
                  <tr><td className="px-4 py-2 font-mono">α_w^-</td><td className="px-4 py-2">0.015</td><td className="px-4 py-2">Wage adjustment speed (down)</td></tr>
                  <tr><td className="px-4 py-2 font-mono">λ_h</td><td className="px-4 py-2">0.85</td><td className="px-4 py-2">Hiring smoothing</td></tr>
                  <tr><td className="px-4 py-2 font-mono">λ_f</td><td className="px-4 py-2">0.60</td><td className="px-4 py-2">Firing smoothing</td></tr>
                  <tr><td className="px-4 py-2 font-mono">n_search</td><td className="px-4 py-2">3</td><td className="px-4 py-2">Firms sampled in job search</td></tr>
                  <tr><td className="px-4 py-2 font-mono">p_search</td><td className="px-4 py-2">0.10</td><td className="px-4 py-2">On-the-job search probability</td></tr>
                  <tr><td className="px-4 py-2 font-mono">θ_quit</td><td className="px-4 py-2">1.10</td><td className="px-4 py-2">Wage improvement threshold to quit</td></tr>
                  <tr><td className="px-4 py-2 font-mono">UI_rate</td><td className="px-4 py-2">0.50</td><td className="px-4 py-2">Unemployment benefit replacement rate</td></tr>
                </tbody>
              </table>
            </div>
          </section>

          {/* Section 4: Market Rules */}
          <section id="markets">
            <h2 className="text-3xl font-bold mb-8 flex items-center gap-3 text-[var(--nc-dark)]">
              <span className="w-10 h-10 rounded-full bg-[var(--nc-blue)] text-white flex items-center justify-center text-lg">4</span>
              Market rules
            </h2>
            
            <div className="space-y-8">
              <RuleCard 
                title="Labor market"
                icon={<Briefcase className="w-5 h-5" />}
                color="blue"
                rules={[
                  { name: "Job search", rule: "Employed workers (tenure > 3 months) search with probability 0.10, sample 3 random firms" },
                  { name: "Quit decision", rule: "Worker quits if best offer > current wage × 1.10" },
                  { name: "Wage posting", rule: "Firms raise wages if turnover high or applicants low; lower (slowly) if applicants high" },
                  { name: "Hiring", rule: "85% smoothing toward target, max +15%/period" },
                  { name: "Firing", rule: "60% smoothing toward target, max -25%/period (faster to prevent bleeding cash)" },
                  { name: "Target labor", formula: "L^* = E[D] × (1 + buffer) / A" },
                ]}
              />
              
              <RuleCard 
                title="Goods market"
                icon={<ShoppingCart className="w-5 h-5" />}
                color="green"
                rules={[
                  { name: "Demand allocation", formula: "s_f = exp(-β × p_f) / Σ exp(-β × p_j)", description: "Logit demand model" },
                  { name: "Inventory target", rule: "2 months of expected sales" },
                  { name: "Markup adjustment", rule: "+2% if inventory < 1 month, -2% if > 2 months" },
                  { name: "Depreciation", rule: "2% per month inventory spoilage" },
                ]}
              />
              
              <RuleCard 
                title="Credit market"
                icon={<Banknote className="w-5 h-5" />}
                color="gold"
                rules={[
                  { name: "Working capital", rule: "Automatic loan if cash < wage bill, 7% annual interest" },
                  { name: "Investment loan", rule: "Available if profitable and capacity-constrained, 5% interest, 5-year term" },
                  { name: "Collateral", rule: "LTV ≤ 80% of capital stock" },
                  { name: "Bank constraint", rule: "Total loans ≤ (Deposits - Reserves) / Capital ratio" },
                ]}
              />
            </div>
          </section>

          {/* Section 5: Agent Behaviors */}
          <section id="behaviors">
            <h2 className="text-3xl font-bold mb-8 flex items-center gap-3 text-[var(--nc-dark)]">
              <span className="w-10 h-10 rounded-full bg-[var(--nc-green)] text-white flex items-center justify-center text-lg">5</span>
              Agent behaviors
            </h2>
            
            <div className="space-y-8">
              <BehaviorCard 
                title="Household consumption"
                color="blue"
                formula="C_h = MPC_h × Y_h + 0.02 × W_h"
                description="Households consume a fraction of income plus 2% of wealth. The wealth draw prevents indefinite accumulation and ensures spending even when income falls."
              />
              
              <BehaviorCard 
                title="Firm production"
                color="green"
                formula="Y_f = min(A_f × L_f, K_f / κ)"
                description="Leontief (fixed proportions) production. Both labor and capital are essential; no factor substitution in the short run."
              />
              
              <BehaviorCard 
                title="Firm pricing"
                color="green"
                formula="p^*_f = (w_f / A_f) × (1 + μ_f)"
                secondFormula="p_f(t+1) = p_f(t) + 0.03 × (p^*_f - p_f(t))"
                description="Prices are markup over unit labor costs with 3% monthly adjustment speed. This creates price stickiness."
              />
              
              <BehaviorCard 
                title="Wage adjustment"
                color="blue"
                description="Wages adjust asymmetrically: +0.5% max per month when turnover high, -0.15% max when applicants abundant. Downward wage rigidity is a key feature."
              />
              
              <BehaviorCard 
                title="Bank lending"
                color="gold"
                description="Banks lend up to their capital constraint. Interest collected monthly. Non-performing loans written off against equity. Government recapitalizes if equity < 0."
              />
            </div>
          </section>

          {/* Section 6: Money Flows */}
          <section id="flows">
            <h2 className="text-3xl font-bold mb-8 flex items-center gap-3 text-[var(--nc-dark)]">
              <span className="w-10 h-10 rounded-full bg-[var(--nc-gold)] text-[var(--nc-dark)] flex items-center justify-center text-lg">6</span>
              Money flows
            </h2>
            
            <div className="bg-white rounded-xl border border-[var(--color-border)] p-6">
              <p className="text-[var(--nc-dark-70)] mb-6">
                All flows are stock-flow consistent. Every payment has a sender and receiver. Money is never created or destroyed except by bank lending/repayment.
              </p>
              
              <div className="space-y-4">
                <FlowItem from="Firms" to="Households" label="Wages" description="Monthly wage bill payment to all employees" />
                <FlowItem from="Firms" to="Households" label="Dividends" description="Share of profits distributed to shareholders" />
                <FlowItem from="Households" to="Firms" label="Consumption" description="Spending on goods allocated via logit demand" />
                <FlowItem from="Households" to="Government" label="Income tax" description="16% of wage income" />
                <FlowItem from="Firms" to="Government" label="Corporate tax" description="10% of positive profits" />
                <FlowItem from="Government" to="Households" label="UI benefits" description="50% wage replacement for unemployed" />
                <FlowItem from="Government" to="Firms" label="Spending" description="Counter-cyclical government purchases" />
                <FlowItem from="Households" to="Banks" label="Deposits" description="Savings held in bank accounts" />
                <FlowItem from="Banks" to="Firms" label="Loans" description="Working capital and investment credit" />
                <FlowItem from="Firms" to="Banks" label="Interest" description="Monthly interest on outstanding debt" />
                <FlowItem from="Banks" to="Households" label="Interest" description="Interest paid on deposits" />
              </div>
            </div>
          </section>

          {/* Section 7: Stabilizers */}
          <section id="stabilizers">
            <h2 className="text-3xl font-bold mb-8 flex items-center gap-3 text-[var(--nc-dark)]">
              <span className="w-10 h-10 rounded-full bg-[var(--nc-violet)] text-white flex items-center justify-center text-lg">7</span>
              Automatic stabilizers
            </h2>
            
            <div className="grid md:grid-cols-2 gap-6">
              <StabilizerCard 
                name="Unemployment insurance"
                trigger="Worker becomes unemployed"
                action="50% wage replacement for up to 6 months"
                effect="Maintains some spending, slows demand spiral"
              />
              <StabilizerCard 
                name="Progressive taxation"
                trigger="Income falls"
                action="Tax payments fall proportionally"
                effect="Automatic tax cut in downturns"
              />
              <StabilizerCard 
                name="Counter-cyclical spending"
                trigger="Output gap widens"
                action="Government spending increases"
                effect="Replaces lost private demand"
              />
              <StabilizerCard 
                name="Bank recapitalization"
                trigger="Bank equity < 0"
                action="Government injects capital"
                effect="Prevents credit freeze"
              />
            </div>
          </section>

          {/* Section 8: Time Sequence */}
          <section id="sequence">
            <h2 className="text-3xl font-bold mb-8 flex items-center gap-3 text-[var(--nc-dark)]">
              <span className="w-10 h-10 rounded-full bg-[var(--nc-blue)] text-white flex items-center justify-center text-lg">8</span>
              Time sequence
            </h2>
            
            <div className="bg-white rounded-xl border border-[var(--color-border)] p-6">
              <p className="text-[var(--nc-dark-70)] mb-6">
                Each simulated month executes 18 phases in strict order:
              </p>
              
              <div className="grid md:grid-cols-2 gap-4">
                <PhaseList 
                  title="Morning (Production)"
                  phases={[
                    "1. Production planning",
                    "2. Goods production",
                    "3. Inventory update",
                  ]}
                />
                <PhaseList 
                  title="Midday (Labor)"
                  phases={[
                    "4. Labor demand calculation",
                    "5. Wage posting",
                    "6. Job search (employed)",
                    "7. Hiring round",
                    "8. Firing round",
                  ]}
                />
                <PhaseList 
                  title="Afternoon (Payments)"
                  phases={[
                    "9. Wage payment",
                    "10. Tax collection",
                    "11. Dividend distribution",
                    "12. Transfer payments",
                  ]}
                />
                <PhaseList 
                  title="Evening (Markets)"
                  phases={[
                    "13. Consumption decision",
                    "14. Goods market clearing",
                    "15. Revenue collection",
                    "16. Credit operations",
                    "17. Interest payments",
                    "18. End-of-period accounting",
                  ]}
                />
              </div>
            </div>
          </section>

          {/* Section 9: Constraints */}
          <section id="constraints">
            <h2 className="text-3xl font-bold mb-8 flex items-center gap-3 text-[var(--nc-dark)]">
              <span className="w-10 h-10 rounded-full bg-[var(--nc-green)] text-white flex items-center justify-center text-lg">9</span>
              Constraints and invariants
            </h2>
            
            <div className="bg-white rounded-xl border border-[var(--color-border)] p-6 space-y-4">
              <Constraint name="Stock-flow consistency" description="Sum of all money = constant. Every payment debits one account and credits another." />
              <Constraint name="Non-negativity" description="Wealth, cash, inventory, employment ≥ 0" />
              <Constraint name="Bankruptcy" description="Firm exits if cash < 0 and cannot borrow. Assets liquidated, workers unemployed." />
              <Constraint name="Full employment bound" description="Employment ≤ H (cannot employ more than population)" />
              <Constraint name="Reserve requirement" description="Bank reserves ≥ 10% of deposits" />
              <Constraint name="Capital requirement" description="Bank equity ≥ 8% of risk-weighted assets" />
              <Constraint name="LTV limit" description="Firm debt ≤ 80% of capital stock" />
            </div>
          </section>

        </div>

        {/* Links */}
        <div className="mt-16 flex flex-wrap gap-4 justify-center">
          <Link 
            href="/diagram" 
            className="btn btn-primary flex items-center gap-2"
          >
            <Network className="w-4 h-4" />
            Visual diagram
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

// Component definitions

function EntityCard({ icon, name, symbol, count, color, description }: {
  icon: React.ReactNode;
  name: string;
  symbol: string;
  count: string;
  color: 'blue' | 'green' | 'gold' | 'violet';
  description: string;
}) {
  const colors = {
    blue: 'bg-[var(--nc-blue)] text-white',
    green: 'bg-[var(--nc-green)] text-white',
    gold: 'bg-[var(--nc-gold)] text-[var(--nc-dark)]',
    violet: 'bg-[var(--nc-violet)] text-white',
  };
  
  return (
    <div className="bg-white rounded-xl border border-[var(--color-border)] p-6 flex gap-4">
      <div className={`w-12 h-12 rounded-xl ${colors[color]} flex items-center justify-center flex-shrink-0`}>
        {icon}
      </div>
      <div>
        <h3 className="font-bold text-lg text-[var(--nc-dark)]">{name}</h3>
        <p className="text-sm font-mono text-[var(--nc-dark-50)]">{symbol} | {count}</p>
        <p className="text-[var(--nc-dark-70)] mt-2">{description}</p>
      </div>
    </div>
  );
}

function VariableTable({ title, icon, color, variables }: {
  title: string;
  icon: React.ReactNode;
  color: 'blue' | 'green' | 'gold' | 'violet';
  variables: { symbol: string; name: string; description: string; init: string }[];
}) {
  const colors = {
    blue: 'text-[var(--nc-blue)]',
    green: 'text-[var(--nc-green)]',
    gold: 'text-[var(--nc-gold)]',
    violet: 'text-[var(--nc-violet)]',
  };
  
  return (
    <div className="bg-white rounded-xl border border-[var(--color-border)] overflow-hidden">
      <div className={`px-4 py-3 border-b border-[var(--color-border)] flex items-center gap-2 ${colors[color]}`}>
        {icon}
        <h3 className="font-bold">{title}</h3>
      </div>
      <table className="w-full text-sm">
        <thead className="bg-gray-50">
          <tr>
            <th className="px-4 py-2 text-left font-semibold w-24">Symbol</th>
            <th className="px-4 py-2 text-left font-semibold">Name</th>
            <th className="px-4 py-2 text-left font-semibold">Description</th>
            <th className="px-4 py-2 text-left font-semibold">Initial value</th>
          </tr>
        </thead>
        <tbody className="divide-y divide-gray-100">
          {variables.map((v, i) => (
            <tr key={i}>
              <td className="px-4 py-2 font-mono text-xs"><MathVar>{v.symbol}</MathVar></td>
              <td className="px-4 py-2 font-medium">{v.name}</td>
              <td className="px-4 py-2 text-[var(--nc-dark-70)]">{v.description}</td>
              <td className="px-4 py-2 text-[var(--nc-dark-50)] text-xs">{v.init}</td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}

function RuleCard({ title, icon, color, rules }: {
  title: string;
  icon: React.ReactNode;
  color: 'blue' | 'green' | 'gold';
  rules: { name: string; rule?: string; formula?: string; description?: string }[];
}) {
  const colors = {
    blue: 'bg-[var(--nc-blue)]',
    green: 'bg-[var(--nc-green)]',
    gold: 'bg-[var(--nc-gold)]',
  };
  const textColors = {
    blue: 'text-white',
    green: 'text-white',
    gold: 'text-[var(--nc-dark)]',
  };
  
  return (
    <div className="bg-white rounded-xl border border-[var(--color-border)] overflow-hidden">
      <div className={`px-4 py-3 ${colors[color]} ${textColors[color]} flex items-center gap-2`}>
        {icon}
        <h3 className="font-bold">{title}</h3>
      </div>
      <div className="p-4 space-y-3">
        {rules.map((r, i) => (
          <div key={i} className="flex gap-3">
            <Check className="w-4 h-4 text-[var(--nc-green)] mt-1 flex-shrink-0" />
            <div>
              <span className="font-medium">{r.name}:</span>{' '}
              {r.rule && <span className="text-[var(--nc-dark-70)]">{r.rule}</span>}
              {r.formula && <span className="font-mono text-sm"><MathVar>{r.formula}</MathVar></span>}
              {r.description && <span className="text-[var(--nc-dark-50)] text-sm ml-2">({r.description})</span>}
            </div>
          </div>
        ))}
      </div>
    </div>
  );
}

function BehaviorCard({ title, color, formula, secondFormula, description }: {
  title: string;
  color: 'blue' | 'green' | 'gold';
  formula?: string;
  secondFormula?: string;
  description: string;
}) {
  const borderColors = {
    blue: 'border-l-[var(--nc-blue)]',
    green: 'border-l-[var(--nc-green)]',
    gold: 'border-l-[var(--nc-gold)]',
  };
  
  return (
    <div className={`bg-white rounded-xl border border-[var(--color-border)] border-l-4 ${borderColors[color]} p-6`}>
      <h3 className="font-bold text-lg mb-3">{title}</h3>
      {formula && <MathBlock>{formula}</MathBlock>}
      {secondFormula && <MathBlock>{secondFormula}</MathBlock>}
      <p className="text-[var(--nc-dark-70)]">{description}</p>
    </div>
  );
}

function FlowItem({ from, to, label, description }: {
  from: string;
  to: string;
  label: string;
  description: string;
}) {
  return (
    <div className="flex items-center gap-3 text-sm">
      <span className="font-medium w-24">{from}</span>
      <ArrowRight className="w-4 h-4 text-[var(--nc-dark-50)]" />
      <span className="font-medium w-24">{to}</span>
      <span className="font-semibold text-[var(--nc-blue)] w-28">{label}</span>
      <span className="text-[var(--nc-dark-70)]">{description}</span>
    </div>
  );
}

function StabilizerCard({ name, trigger, action, effect }: {
  name: string;
  trigger: string;
  action: string;
  effect: string;
}) {
  return (
    <div className="bg-white rounded-xl border border-[var(--color-border)] p-5">
      <h3 className="font-bold text-[var(--nc-dark)] mb-3">{name}</h3>
      <div className="space-y-2 text-sm">
        <p><span className="font-medium text-[var(--nc-dark-50)]">Trigger:</span> {trigger}</p>
        <p><span className="font-medium text-[var(--nc-dark-50)]">Action:</span> {action}</p>
        <p><span className="font-medium text-[var(--nc-dark-50)]">Effect:</span> {effect}</p>
      </div>
    </div>
  );
}

function PhaseList({ title, phases }: { title: string; phases: string[] }) {
  return (
    <div>
      <h4 className="font-bold text-[var(--nc-dark)] mb-2">{title}</h4>
      <ul className="space-y-1 text-sm">
        {phases.map((p, i) => (
          <li key={i} className="text-[var(--nc-dark-70)]">{p}</li>
        ))}
      </ul>
    </div>
  );
}

function Constraint({ name, description }: { name: string; description: string }) {
  return (
    <div className="flex gap-3">
      <Check className="w-4 h-4 text-[var(--nc-green)] mt-1 flex-shrink-0" />
      <div>
        <span className="font-medium">{name}:</span>{' '}
        <span className="text-[var(--nc-dark-70)]">{description}</span>
      </div>
    </div>
  );
}
