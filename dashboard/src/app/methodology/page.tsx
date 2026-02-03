'use client';

import Link from 'next/link';
import { InlineMath, BlockMath } from 'react-katex';
import 'katex/dist/katex.min.css';
import { 
  FileText, 
  Github, 
  BookOpen,
  Layers,
  Users,
  Factory,
  Landmark,
  Banknote,
  ShoppingCart,
  Briefcase,
  TrendingUp,
  Shield,
  Settings,
  GitCompare,
  BookMarked,
  ArrowRight,
  ExternalLink,
  Network,
  ListChecks
} from 'lucide-react';

export default function MethodologyPage() {
  return (
    <div className="min-h-screen bg-[var(--nc-cream)]">
      {/* Hero */}
      <div className="bg-[var(--nc-dark)] text-white py-20 relative overflow-hidden">
        <div className="absolute top-0 right-0 w-96 h-96 bg-[var(--nc-violet)] opacity-10 rounded-full blur-3xl translate-x-1/2 -translate-y-1/2" />
        
        <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8 relative">
          <div className="inline-flex items-center gap-2 px-4 py-1.5 rounded-full text-sm font-medium mb-6" style={{ backgroundColor: 'rgba(150, 162, 255, 0.2)' }}>
            <FileText className="w-4 h-4" />
            <span>Technical Documentation</span>
          </div>
          <h1 className="heading-display text-4xl md:text-5xl mb-6">Methodology</h1>
          <p className="text-xl text-gray-300 max-w-2xl mb-8">
            Technical documentation of CrashLab's agent-based macroeconomic model. 
            Full equations, parameters, and design decisions.
          </p>
          <div className="flex flex-wrap gap-4">
            <a 
              href="https://github.com/New-Consensus/crashlab-simulator" 
              target="_blank"
              rel="noopener noreferrer"
              className="btn btn-primary flex items-center gap-2"
            >
              <Github className="w-4 h-4" />
              View Source Code
            </a>
            <Link 
              href="/explained" 
              className="btn btn-outline border-white text-white hover:bg-white hover:text-[var(--nc-dark)] flex items-center gap-2"
            >
              <BookOpen className="w-4 h-4" />
              Plain English Version
            </Link>
          </div>
        </div>
      </div>

      <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8 py-12">
        {/* Table of Contents */}
        <nav className="bg-white rounded-2xl shadow-lg p-8 mb-12 border border-[var(--color-border)]">
          <h2 className="font-bold text-lg mb-6 flex items-center gap-2">
            <BookMarked className="w-5 h-5 text-[var(--nc-blue)]" />
            Contents
          </h2>
          <div className="grid md:grid-cols-2 gap-3 text-sm">
            <TOCLink href="#overview" icon={<Layers className="w-4 h-4" />}>1. Model Overview</TOCLink>
            <TOCLink href="#agents" icon={<Users className="w-4 h-4" />}>2. Agent Specification</TOCLink>
            <TOCLink href="#markets" icon={<ShoppingCart className="w-4 h-4" />}>3. Market Mechanisms</TOCLink>
            <TOCLink href="#dynamics" icon={<TrendingUp className="w-4 h-4" />}>4. Dynamic Processes</TOCLink>
            <TOCLink href="#stabilizers" icon={<Shield className="w-4 h-4" />}>5. Automatic Stabilizers</TOCLink>
            <TOCLink href="#parameters" icon={<Settings className="w-4 h-4" />}>6. Parameter Values</TOCLink>
            <TOCLink href="#comparison" icon={<GitCompare className="w-4 h-4" />}>7. Comparison to DSGE</TOCLink>
            <TOCLink href="#references" icon={<BookOpen className="w-4 h-4" />}>8. References</TOCLink>
            <TOCLink href="/diagram" icon={<Network className="w-4 h-4" />}>Full System Diagram</TOCLink>
            <TOCLink href="/specification" icon={<ListChecks className="w-4 h-4" />}>Detailed Specification</TOCLink>
          </div>
        </nav>

        <div className="space-y-16 prose prose-slate max-w-none">
          
          {/* Section 1: Overview */}
          <Section id="overview" number="1" title="Model overview" icon={<Layers className="w-5 h-5" />}>
            <p>
              CrashLab implements a <strong>stock-flow consistent agent-based macroeconomic model</strong> (SFC-ABM) 
              following the research tradition of Delli Gatti et al. (2011), Caiani et al. (2016), and 
              the "Macroeconomics from the Bottom-up" framework.
            </p>

            <h3>Key Characteristics</h3>
            <ul>
              <li><strong>Heterogeneous agents</strong>: Each household and firm is a distinct entity with individual state variables</li>
              <li><strong>Bounded rationality</strong>: Agents use simple adaptive rules, not rational expectations</li>
              <li><strong>Disequilibrium</strong>: Markets may not clear; quantities adjust alongside prices</li>
              <li><strong>Emergent dynamics</strong>: Macro patterns (business cycles, unemployment) emerge from micro interactions</li>
              <li><strong>Stock-flow consistency</strong>: All financial flows are tracked; one agent's asset is another's liability</li>
            </ul>

            <h3>Model Architecture</h3>
            <CodeBlock language="text">{`
┌─────────────────────────────────────────────────────────────────┐
│                        EconSim Core                             │
├─────────────────────────────────────────────────────────────────┤
│  AGENTS                                                         │
│  • Households (N=1M)    — workers, consumers, savers            │
│  • Firms (N=50K)        — producers, employers, investors       │
│  • Government (N=1)     — fiscal authority                      │
│  • Banks (N=3)          — credit intermediaries                 │
├─────────────────────────────────────────────────────────────────┤
│  MARKETS                                                        │
│  • Labor market         — decentralized matching, wage posting  │
│  • Goods market         — price competition, inventory buffers  │
│  • Credit market        — working capital, investment loans     │
├─────────────────────────────────────────────────────────────────┤
│  TIME STEP: 1 month (18 phases per step)                        │
└─────────────────────────────────────────────────────────────────┘
            `}</CodeBlock>
          </Section>

          {/* Section 2: Agents */}
          <Section id="agents" number="2" title="Agent specification" icon={<Users className="w-5 h-5" />}>
            
            <h3 className="flex items-center gap-2">
              <Users className="w-5 h-5 text-[var(--nc-blue)]" />
              2.1 Households
            </h3>
            <p>Each household <em>h ∈ {'{1, ..., H}'}</em> is characterized by:</p>
            
            <table className="w-full">
              <thead>
                <tr>
                  <th>Variable</th>
                  <th>Description</th>
                  <th>Initialization</th>
                </tr>
              </thead>
              <tbody>
                <tr><td><MathVar>W_h</MathVar></td><td>Wealth (savings)</td><td>LogNormal(μ=100, σ=0.5)</td></tr>
                <tr><td><MathVar>w_h</MathVar></td><td>Wage (if employed)</td><td>Firm's posted wage</td></tr>
                <tr><td><MathVar>MPC_h</MathVar></td><td>Marginal propensity to consume</td><td>Uniform[0.5, 0.95]</td></tr>
                <tr><td><MathVar>e_h</MathVar></td><td>Employment status</td><td>{'{0, 1}'}</td></tr>
                <tr><td><MathVar>emp_h</MathVar></td><td>Employer ID</td><td>Firm ID or null</td></tr>
              </tbody>
            </table>

            <h4>Consumption Decision</h4>
            <p>Household consumption follows a linear rule with wealth draw:</p>
            <MathBlock>{`C_h = MPC_h \\times Y_h + 0.02 \\times W_h`}</MathBlock>
            <p>
              where <MathVar>Y_h</MathVar> is total income (wages + dividends + landlord profits + transfer payments).
              The 2% wealth draw prevents indefinite wealth accumulation.
            </p>

            <h3 className="flex items-center gap-2">
              <Factory className="w-5 h-5 text-[var(--nc-green)]" />
              2.2 Firms
            </h3>
            <p>Each firm <em>f ∈ {'{1, ..., F}'}</em> is characterized by:</p>
            
            <table className="w-full">
              <thead>
                <tr>
                  <th>Variable</th>
                  <th>Description</th>
                  <th>Initialization</th>
                </tr>
              </thead>
              <tbody>
                <tr><td><MathVar>K_f</MathVar></td><td>Capital stock</td><td>1000</td></tr>
                <tr><td><MathVar>L_f</MathVar></td><td>Number of employees</td><td>H/F = 10</td></tr>
                <tr><td><MathVar>I_f</MathVar></td><td>Inventory stock</td><td>2 × expected demand</td></tr>
                <tr><td><MathVar>p_f</MathVar></td><td>Price</td><td><MathVar>{'\\text{cost} \\times (1 + \\mu_f)'}</MathVar></td></tr>
                <tr><td><MathVar>w^p_f</MathVar></td><td>Posted wage</td><td>Base wage × (1 ± 0.15)</td></tr>
                <tr><td><MathVar>\mu_f</MathVar></td><td>Markup</td><td>Uniform[0.15, 0.25]</td></tr>
                <tr><td><MathVar>A_f</MathVar></td><td>Productivity (TFP)</td><td>1.0</td></tr>
                <tr><td><MathVar>cash_f</MathVar></td><td>Cash holdings</td><td>1000</td></tr>
              </tbody>
            </table>

            <h4>Production Function</h4>
            <p>Output follows a Leontief (fixed proportions) technology:</p>
            <MathBlock>{`Y_f = \\min(A_f \\times L_f, K_f / \\kappa)`}</MathBlock>
            <p>
              where <MathVar>\kappa</MathVar> is the capital-labor ratio. The Leontief form implies no factor substitution—both 
              labor and capital are essential, reflecting short-run production constraints.
            </p>

            <h4>Pricing Rule</h4>
            <p>Prices are set as a markup over unit labor costs with sticky adjustment:</p>
            <MathBlock>{`p^*_f = \\frac{w_f}{A_f} \\times (1 + \\mu_f)`}</MathBlock>
            <MathBlock>{`p_f(t+1) = p_f(t) + 0.03 \\times (p^*_f - p_f(t))`}</MathBlock>
            <p>
              The 3% adjustment speed creates price stickiness, preventing deflationary spirals when 
              productivity rises.
            </p>

            <h3 className="flex items-center gap-2">
              <Landmark className="w-5 h-5 text-[var(--nc-violet)]" />
              2.3 Government
            </h3>
            <p>The government sector collects taxes and provides transfers:</p>
            <ul>
              <li>Income tax: <MathVar>\tau_y</MathVar> = 16% of wage income</li>
              <li>Corporate tax: <MathVar>\tau_\pi</MathVar> = 10% of positive profits</li>
              <li>Base spending: <MathVar>G_0</MathVar> = 16% of potential GDP</li>
              <li>Counter-cyclical adjustment based on output gap</li>
            </ul>

            <h3 className="flex items-center gap-2">
              <Banknote className="w-5 h-5 text-[var(--nc-gold)]" />
              2.4 Banking System
            </h3>
            <p>The banking system provides credit under Basel-like constraints:</p>
            <ul>
              <li>Deposit rate: 3% annual</li>
              <li>Lending rate: 7% annual</li>
              <li>Reserve ratio: 10%</li>
              <li>Capital requirement: 8%</li>
              <li>Maximum LTV: 80%</li>
            </ul>
          </Section>

          {/* Section 3: Markets */}
          <Section id="markets" number="3" title="Market mechanisms" icon={<ShoppingCart className="w-5 h-5" />}>
            
            <h3 className="flex items-center gap-2">
              <Briefcase className="w-5 h-5 text-[var(--nc-blue)]" />
              3.1 Labor Market
            </h3>
            <p>
              The labor market follows a <strong>decentralized search and matching</strong> framework 
              inspired by Mortensen-Pissarides (2010 Nobel) and Burdett-Mortensen (1998).
            </p>

            <h4>Job Search (Employed Workers)</h4>
            <CodeBlock language="pseudocode">{`
For each employed worker h with tenure > 3 months:
  With probability 0.10:
    Sample 3 random firms
    best_offer = max(sampled firms' posted wages)
    if best_offer > current_wage × 1.10:
      QUIT current job
      Get hired at best-offer firm
            `}</CodeBlock>

            <h4>Wage Posting (Firms)</h4>
            <p>Firms adjust posted wages based on labor market signals:</p>
            <ul>
              <li>High turnover → raise wage (max +0.5%/month)</li>
              <li>Few applicants → raise wage</li>
              <li>Many applicants → may lower wage (max -0.15%/month, sticky downward)</li>
            </ul>

            <h4>Hiring Decision</h4>
            <p>Target employment based on expected demand with asymmetric adjustment:</p>
            <MathBlock>{`L^*_f = \\frac{E[D_f] \\times (1 + \\text{buffer})}{A_f}`}</MathBlock>
            <ul>
              <li>Hiring: 85% smoothing, max +15%/period</li>
              <li>Firing: 60% smoothing, max -25%/period (faster cuts to prevent bleeding)</li>
            </ul>

            <h3 className="flex items-center gap-2">
              <ShoppingCart className="w-5 h-5 text-[var(--nc-green)]" />
              3.2 Goods Market
            </h3>
            <p>Consumers allocate spending across firms using a logit demand model:</p>
            <MathBlock>{`s_f = \\frac{\\exp(-\\beta \\times p_f)}{\\sum_j \\exp(-\\beta \\times p_j)}`}</MathBlock>
            <p>
              where <MathVar>\beta = 2.0</MathVar> is the price sensitivity parameter. This creates imperfect competition—
              lower prices attract more demand, but firms retain some market power.
            </p>

            <h4>Inventory Management</h4>
            <ul>
              <li>Target coverage: 2 months of expected sales</li>
              <li>Markup adjustment: +2% if inventory {'<'} 1 month, -2% if {'>'} 2 months</li>
              <li>Depreciation: 2%/month spoilage</li>
            </ul>

            <h3 className="flex items-center gap-2">
              <Banknote className="w-5 h-5 text-[var(--nc-gold)]" />
              3.3 Credit Market
            </h3>
            <p>Firms borrow for working capital (wage shortfalls) and investment:</p>
            <ul>
              <li>Working capital: automatic if cash {'<'} wage bill, 7% interest</li>
              <li>Investment loans: if profitable and capacity-constrained, 5% interest, 5-year amortization</li>
              <li>Collateral: LTV ≤ 80% of capital stock</li>
            </ul>
          </Section>

          {/* Section 4: Dynamics */}
          <Section id="dynamics" number="4" title="Dynamic processes" icon={<TrendingUp className="w-5 h-5" />}>
            
            <h3>4.1 Simulation Step Sequence</h3>
            <p>Each monthly step consists of 18 ordered phases:</p>
            
            <div className="overflow-x-auto">
              <table className="w-full text-sm">
                <thead>
                  <tr><th>#</th><th>Phase</th><th>Key Actions</th></tr>
                </thead>
                <tbody>
                  <tr><td className="font-mono">1</td><td>Observation</td><td>Collect last period metrics</td></tr>
                  <tr><td className="font-mono">2</td><td>Banking</td><td>Pay deposit interest (3%)</td></tr>
                  <tr><td className="font-mono">3</td><td>Credit</td><td>Process loan requests/payments</td></tr>
                  <tr><td className="font-mono">4</td><td>Investment</td><td>Firms invest in capital</td></tr>
                  <tr><td className="font-mono">5</td><td>Production</td><td>Output with sticky prices</td></tr>
                  <tr><td className="font-mono">5e</td><td>Job Search</td><td>Workers search, quit if better offer</td></tr>
                  <tr><td className="font-mono">5f</td><td>Wage Posting</td><td>Firms adjust posted wages</td></tr>
                  <tr><td className="font-mono">6</td><td>Wage Dynamics</td><td>Secondary wage adjustment</td></tr>
                  <tr><td className="font-mono">7</td><td>Labor Market</td><td>Hire/fire based on demand forecast</td></tr>
                  <tr><td className="font-mono">8</td><td>Wage Payment</td><td>Firms pay employees</td></tr>
                  <tr><td className="font-mono">9</td><td>Fiscal</td><td>Collect taxes</td></tr>
                  <tr><td className="font-mono">9b</td><td>Housing</td><td>Collect rent, distribute profits</td></tr>
                  <tr><td className="font-mono">10</td><td>Consumption</td><td>Calculate demand</td></tr>
                  <tr><td className="font-mono">11</td><td>Market Clearing</td><td>Execute transactions</td></tr>
                  <tr><td className="font-mono">12</td><td>Inventory</td><td>Update production targets</td></tr>
                  <tr><td className="font-mono">13</td><td>Profit Calc</td><td>Revenue - costs</td></tr>
                  <tr><td className="font-mono">13b</td><td>Dividends</td><td>Dynamic distribution (0-50%)</td></tr>
                  <tr><td className="font-mono">14</td><td>Firm Dynamics</td><td>Bankruptcies, entry</td></tr>
                </tbody>
              </table>
            </div>

            <h3>4.2 Firm Entry and Exit</h3>
            
            <h4>Exit Conditions</h4>
            <p>A firm exits (bankruptcy) if:</p>
            <ul>
              <li>12 consecutive months of losses, AND</li>
              <li>Cash {'<'} 0 or cannot meet wage bill</li>
            </ul>

            <h4>Entry Conditions</h4>
            <p>New firms enter when:</p>
            <ul>
              <li>Active firms {'<'} 150</li>
              <li>Credit available {'>'} $1,000</li>
              <li>Unemployment {'>'} 3%</li>
              <li>AND at least one of:
                <ul>
                  <li>Industry profit rate {'>'} 5% (profit signal)</li>
                  <li>Capacity utilization {'>'} 90% AND inventory {'<'} 1 month (supply shortage)</li>
                  <li>Unemployment {'>'} 10% AND firms {'<'} 80 (crisis entry)</li>
                </ul>
              </li>
            </ul>

            <h3>4.3 Productivity Dynamics</h3>
            <p>Baseline total factor productivity (TFP) growth:</p>
            <MathBlock>{`A(t+1) = A(t) \\times (1 + 0.0005)`}</MathBlock>
            <p>
              This 0.05%/month growth represents ~0.6% annual productivity improvement, 
              consistent with historical averages. TFP is capped at 10× base to prevent runaway growth.
            </p>
          </Section>

          {/* Section 5: Stabilizers */}
          <Section id="stabilizers" number="5" title="Automatic stabilizers" icon={<Shield className="w-5 h-5" />}>
            
            <h3>5.1 Unemployment Insurance Fund</h3>
            <ul>
              <li>Contribution: 2% payroll tax on all wages</li>
              <li>Benefits: 40% of average wage to unemployed</li>
              <li>Government backstop if fund depleted</li>
            </ul>

            <h3>5.2 Counter-cyclical Fiscal Policy</h3>
            <MathBlock>{`G = G_0 \\times (1 + 0.5 \\times \\text{output\\_gap})`}</MathBlock>
            <p>Government spending rises when GDP falls below potential, providing automatic demand support.</p>

            <h3>5.3 Bank Recapitalization</h3>
            <p>The government recapitalizes the banking system when:</p>
            <ul>
              <li>Bank capital {'<'} 0 (emergency)</li>
              <li>Lending capacity {'<'} $5,000 (proactive)</li>
              <li>Capital ratio {'<'} Basel minimum</li>
            </ul>
            <p>This prevents credit crunch death spirals where banks can't lend → firms fail → banks lose more.</p>

            <h3>5.4 Government Employment</h3>
            <p>When unemployment exceeds 10%:</p>
            <ul>
              <li>Government hires 20% of excess unemployed per period</li>
              <li>Wage: 60% of market average (incentivizes private sector)</li>
              <li>Cap: 30% of workforce (prevents crowding out)</li>
            </ul>

            <h3>5.5 Debt Ceiling</h3>
            <p>Tiered fiscal brake to prevent unsustainable debt accumulation:</p>
            <table className="w-full text-sm">
              <thead>
                <tr><th>Debt/GDP</th><th>Action</th></tr>
              </thead>
              <tbody>
                <tr><td>{'>'} 80%</td><td>Spending × 0.97</td></tr>
                <tr><td>{'>'} 100%</td><td>Spending × 0.90</td></tr>
                <tr><td>{'>'} 150%</td><td>Spending × 0.75</td></tr>
                <tr><td>{'>'} 200%</td><td>Spending ≤ Revenue × 1.05</td></tr>
                <tr><td>{'>'} 300%</td><td>Debt restructuring to 250%</td></tr>
              </tbody>
            </table>
          </Section>

          {/* Section 6: Parameters */}
          <Section id="parameters" number="6" title="Parameter values" icon={<Settings className="w-5 h-5" />}>
            <p>Key calibrated parameters (see <code>docs/PARAMETERS.md</code> for complete list):</p>
            
            <h3>Labor Market</h3>
            <table className="w-full text-sm">
              <thead><tr><th>Parameter</th><th>Value</th><th>Source/Rationale</th></tr></thead>
              <tbody>
                <tr><td>Search probability (employed)</td><td>10%/month</td><td>Fallick & Fleischman (2004)</td></tr>
                <tr><td>Quit threshold</td><td>10%</td><td>Calibrated for 2-3% turnover</td></tr>
                <tr><td>Wage adjustment speed</td><td>±0.5%/month</td><td>Sticky wage literature</td></tr>
                <tr><td>Downward stickiness</td><td>3:1 ratio</td><td>Bewley (1999)</td></tr>
              </tbody>
            </table>

            <h3>Fiscal Parameters</h3>
            <table className="w-full text-sm">
              <thead><tr><th>Parameter</th><th>Value</th><th>Source/Rationale</th></tr></thead>
              <tbody>
                <tr><td>Income tax rate</td><td>16%</td><td>US effective average</td></tr>
                <tr><td>Corporate tax rate</td><td>10%</td><td>Lower due to deductions</td></tr>
                <tr><td>Base G/GDP</td><td>16%</td><td>US federal non-defense</td></tr>
                <tr><td>UI replacement rate</td><td>40%</td><td>US average</td></tr>
              </tbody>
            </table>

            <h3>Financial Parameters</h3>
            <table className="w-full text-sm">
              <thead><tr><th>Parameter</th><th>Value</th><th>Source/Rationale</th></tr></thead>
              <tbody>
                <tr><td>Deposit rate</td><td>3%</td><td>Historical average</td></tr>
                <tr><td>Lending rate</td><td>7%</td><td>Prime + spread</td></tr>
                <tr><td>Capital requirement</td><td>8%</td><td>Basel II</td></tr>
                <tr><td>Depreciation</td><td>1%/month</td><td>~11% annual (equipment)</td></tr>
              </tbody>
            </table>
          </Section>

          {/* Section 7: Comparison */}
          <Section id="comparison" number="7" title="Comparison to DSGE Models" icon={<GitCompare className="w-5 h-5" />}>
            <p>
              The dominant framework in mainstream macroeconomics is Dynamic Stochastic General Equilibrium (DSGE). 
              CrashLab's ABM approach differs in several fundamental ways:
            </p>

            <div className="overflow-x-auto">
              <table className="w-full">
                <thead>
                  <tr><th>Aspect</th><th>DSGE</th><th>CrashLab ABM</th></tr>
                </thead>
                <tbody>
                  <tr>
                    <td>Representative agent</td>
                    <td>Single household, single firm</td>
                    <td>1 million households, 50,000 firms, 3 banks, 1 government</td>
                  </tr>
                  <tr>
                    <td>Expectations</td>
                    <td>Rational expectations</td>
                    <td>Adaptive expectations, simple rules</td>
                  </tr>
                  <tr>
                    <td>Equilibrium</td>
                    <td>Always at/near equilibrium</td>
                    <td>Persistent disequilibrium possible</td>
                  </tr>
                  <tr>
                    <td>Market clearing</td>
                    <td>Prices adjust to clear</td>
                    <td>Quantities may ration; queues form</td>
                  </tr>
                  <tr>
                    <td>Aggregation</td>
                    <td>Top-down (macro → micro)</td>
                    <td>Bottom-up (micro → macro)</td>
                  </tr>
                  <tr>
                    <td>Crises</td>
                    <td>Exogenous shocks required</td>
                    <td>Endogenous instability possible</td>
                  </tr>
                </tbody>
              </table>
            </div>

            <h3>Limitations of This Model</h3>
            <ul>
              <li><strong>No international trade</strong>: Closed economy assumption</li>
              <li><strong>Simplified finance</strong>: Single commercial bank, no asset markets</li>
              <li><strong>No expectations heterogeneity</strong>: All agents use similar forecasting rules</li>
              <li><strong>Calibration uncertainty</strong>: Many parameters lack empirical micro-foundations</li>
              <li><strong>Scale effects</strong>: Even 1M households is 1/130th of the US economy</li>
            </ul>
          </Section>

          {/* Section 8: References */}
          <Section id="references" number="8" title="References" icon={<BookOpen className="w-5 h-5" />}>
            <div className="text-sm space-y-4">
              <Reference 
                authors="Bewley, T. F."
                year="1999"
                title="Why Wages Don't Fall During a Recession"
                journal="Harvard University Press"
              />
              <Reference 
                authors="Burdett, K., & Mortensen, D. T."
                year="1998"
                title="Wage differentials, employer size, and unemployment"
                journal="International Economic Review, 39(2), 257-273"
              />
              <Reference 
                authors="Caiani, A., Godin, A., Caverzasi, E., Gallegati, M., Kinsella, S., & Stiglitz, J. E."
                year="2016"
                title="Agent-based stock-flow consistent macroeconomics"
                journal="Journal of Economic Dynamics and Control, 69, 375-408"
              />
              <Reference 
                authors="Delli Gatti, D., Gaffeo, E., Gallegati, M., Giulioni, G., & Palestrini, A."
                year="2008"
                title="Emergent Macroeconomics: An Agent-Based Approach to Business Fluctuations"
                journal="Springer"
              />
              <Reference 
                authors="Dosi, G., Fagiolo, G., Napoletano, M., & Roventini, A."
                year="2013"
                title="Income distribution, credit and fiscal policies in an agent-based Keynesian model"
                journal="Journal of Economic Dynamics and Control, 37(8), 1598-1625"
              />
              <Reference 
                authors="Farmer, J. D., & Foley, D."
                year="2009"
                title="The economy needs agent-based modelling"
                journal="Nature, 460(7256), 685-686"
              />
              <Reference 
                authors="Lengnick, M."
                year="2013"
                title="Agent-based macroeconomics: A baseline model"
                journal="Journal of Economic Behavior & Organization, 86, 102-120"
              />
              <Reference 
                authors="Mortensen, D. T., & Pissarides, C. A."
                year="1994"
                title="Job creation and job destruction in the theory of unemployment"
                journal="Review of Economic Studies, 61(3), 397-415"
              />
              <Reference 
                authors="Tesfatsion, L."
                year="2006"
                title="Agent-based computational economics: A constructive approach to economic theory"
                journal="Handbook of Computational Economics, 2, 831-880"
              />
            </div>
          </Section>

        </div>
      </div>
    </div>
  );
}

function TOCLink({ href, children, icon }: { href: string; children: React.ReactNode; icon: React.ReactNode }) {
  return (
    <a 
      href={href} 
      className="flex items-center gap-2 text-[var(--nc-dark-70)] hover:text-[var(--nc-blue)] transition p-2 rounded-lg hover:bg-[var(--nc-smoke)]"
    >
      <span className="text-[var(--nc-blue)]">{icon}</span>
      {children}
    </a>
  );
}

function Section({ id, number, title, children, icon }: { id: string; number: string; title: string; children: React.ReactNode; icon: React.ReactNode }) {
  return (
    <section id={id} className="scroll-mt-20">
      <h2 className="text-2xl font-bold mb-6 pb-4 border-b-2 border-[var(--color-border)] flex items-center gap-3">
        <span className="w-10 h-10 rounded-xl flex items-center justify-center" style={{ backgroundColor: 'rgba(150, 162, 255, 0.15)', color: '#96a2ff' }}>
          {icon}
        </span>
        <span>{number}. {title}</span>
      </h2>
      {children}
    </section>
  );
}

function CodeBlock({ language, children }: { language: string; children: string }) {
  return (
    <pre className="bg-[var(--nc-dark)] text-gray-100 rounded-xl p-6 overflow-x-auto text-sm my-6 border border-[var(--nc-dark-80)]">
      <code>{children.trim()}</code>
    </pre>
  );
}

function MathBlock({ children }: { children: string }) {
  return (
    <div className="bg-[var(--nc-smoke)] rounded-xl p-4 my-4 text-center overflow-x-auto border border-[var(--color-border)]">
      <BlockMath math={children} />
    </div>
  );
}

function MathVar({ children }: { children: string }) {
  return <InlineMath math={children} />;
}

function Reference({ authors, year, title, journal }: { authors: string; year: string; title: string; journal: string }) {
  return (
    <p className="pl-6 -indent-6 text-[var(--nc-dark-70)]">
      <span className="font-medium text-[var(--nc-dark)]">{authors}</span> ({year}). <em>{title}</em>. {journal}.
    </p>
  );
}
