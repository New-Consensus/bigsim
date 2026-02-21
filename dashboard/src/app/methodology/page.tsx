import Link from "next/link";
import {
  Beaker,
  BookOpen,
  FileText,
  FlaskConical,
  GitBranch,
  Gauge,
  ShieldCheck,
  SlidersHorizontal,
} from "lucide-react";

export default function MethodologyPage() {
  return (
    <div className="min-h-screen bg-[var(--nc-cream)]">
      <section className="bg-[var(--nc-dark)] text-white py-20">
        <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="inline-flex items-center gap-2 px-4 py-1.5 rounded-full text-sm font-medium mb-6 bg-white/10 border border-white/20">
            <FileText className="w-4 h-4" />
            <span>Methodology</span>
          </div>
          <h1 className="heading-display text-4xl md:text-5xl mb-6">
            How the Simulator Works
          </h1>
          <p className="text-xl text-gray-300 max-w-3xl mb-8">
            This page documents model scope, simulation workflow, and the scenario-testing
            protocol. The goal is to compare policy responses using reproducible runs rather
            than editorial conclusions.
          </p>
          <div className="flex flex-wrap gap-4">
            <Link href="/simulate" className="btn btn-primary flex items-center gap-2">
              <Beaker className="w-4 h-4" />
              Run Simulator
            </Link>
            <a
              href="https://github.com/New-Consensus/crashlab-simulator"
              target="_blank"
              rel="noopener noreferrer"
              className="btn btn-outline border-white text-white hover:bg-white hover:text-[var(--nc-dark)] flex items-center gap-2"
            >
              <BookOpen className="w-4 h-4" />
              Source Code
            </a>
          </div>
        </div>
      </section>

      <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8 py-12">
        <nav className="bg-white rounded-2xl shadow-sm p-6 mb-10 border border-[var(--color-border)]">
          <h2 className="font-semibold text-lg mb-4">On this page</h2>
          <div className="grid sm:grid-cols-2 gap-2 text-sm">
            <Anchor href="#scope">1. Model Scope</Anchor>
            <Anchor href="#workflow">2. Run Workflow</Anchor>
            <Anchor href="#controls">3. What You Can Change</Anchor>
            <Anchor href="#scenarios">4. Scenario Families to Test</Anchor>
            <Anchor href="#reproducibility">5. Reproducibility Protocol</Anchor>
            <Anchor href="#registry">6. Realism Registry</Anchor>
          </div>
        </nav>

        <div className="space-y-12">
          <Section id="scope" title="1. Model Scope" icon={<FlaskConical className="w-5 h-5" />}>
            <p className="text-[var(--nc-dark-70)]">
              The simulator is an agent-based macro model with monthly time steps. It tracks
              households, firms, government, banks, housing, and labor interactions. Aggregate
              outcomes emerge from micro decisions, not from a representative-agent shortcut.
            </p>
            <div className="grid md:grid-cols-2 gap-4 mt-5">
              <InfoCard title="Core entities">
                Households, firms, government, banks, and market subsystems are explicitly
                modeled with state updates each step.
              </InfoCard>
              <InfoCard title="Core outputs">
                Unemployment (U3/U6), GDP path, inflation, debt ratios, firm survival, wages,
                housing metrics, and balance-sheet diagnostics.
              </InfoCard>
            </div>
          </Section>

          <Section id="workflow" title="2. Run Workflow" icon={<Gauge className="w-5 h-5" />}>
            <ol className="list-decimal list-inside space-y-2 text-[var(--nc-dark-70)]">
              <li>Initialize from configured defaults, profiles, or checkpoint state.</li>
              <li>Run monthly step phases (production, labor, fiscal, credit, housing, markets).</li>
              <li>Record per-step metrics and compute run summaries.</li>
              <li>Compare scenario paths using shared seeds and identical horizons.</li>
            </ol>
            <p className="text-sm text-[var(--nc-dark-60)] mt-4">
              Practical rule: compare trajectories, not only end-of-run values.
            </p>
          </Section>

          <Section id="controls" title="3. What You Can Change" icon={<SlidersHorizontal className="w-5 h-5" />}>
            <div className="grid md:grid-cols-2 gap-4">
              <InfoCard title="UI controls">
                Household/firm scale, run length, warmup period, seed, and selected initialization
                overrides on the simulator page.
              </InfoCard>
              <InfoCard title="Runtime overrides">
                Parameter overrides via API/scripts for targeted hypothesis tests.
              </InfoCard>
              <InfoCard title="Profiles and regimes">
                Structured scenario setup through YAML parameter profiles and regime schedules.
              </InfoCard>
              <InfoCard title="Registry links">
                Parameter, rule, entity, flow, invariant, and evidence objects are linked for
                auditability and validation.
              </InfoCard>
            </div>
          </Section>

          <Section id="scenarios" title="4. Scenario Families to Test" icon={<GitBranch className="w-5 h-5" />}>
            <p className="text-[var(--nc-dark-70)] mb-5">
              Use one baseline and compare policy families by changing one block at a time.
            </p>
            <div className="grid md:grid-cols-2 gap-4">
              <ScenarioCard
                title="Baseline Reference"
                hypothesis="Default policy settings provide a stable reference trajectory."
                metrics="U3/U6, GDP path, inflation, active firm count, debt/GDP."
              />
              <ScenarioCard
                title="Stabilizer Strength"
                hypothesis="Stronger automatic stabilizers reduce crash depth at potential fiscal cost."
                metrics="Peak unemployment, recovery speed, fiscal deficit persistence."
              />
              <ScenarioCard
                title="Transfer Mix Design"
                hypothesis="Different transfer compositions change demand support efficiency."
                metrics="Consumption recovery, labor participation, distribution outcomes."
              />
              <ScenarioCard
                title="Ownership & Revenue Design"
                hypothesis="Alternative revenue channels can change long-run distribution and stability."
                metrics="Employment, productivity gains, fiscal sustainability, wealth concentration."
              />
            </div>
          </Section>

          <Section id="reproducibility" title="5. Reproducibility Protocol" icon={<ShieldCheck className="w-5 h-5" />}>
            <ol className="list-decimal list-inside space-y-2 text-[var(--nc-dark-70)]">
              <li>Fix seed list and run duration for all compared scenarios.</li>
              <li>Keep initialization mode and warmup constant across variants.</li>
              <li>Change one policy block per comparison pass.</li>
              <li>Run directionality/invariant checks before interpreting outcomes.</li>
              <li>Record command outputs and scenario config in PR notes.</li>
            </ol>
          </Section>

          <Section id="registry" title="6. Realism Registry" icon={<BookOpen className="w-5 h-5" />}>
            <p className="text-[var(--nc-dark-70)] mb-4">
              The Realism Registry is the model’s audit layer for semantics and validation.
            </p>
            <div className="bg-white rounded-xl border border-[var(--color-border)] p-4 text-sm font-mono overflow-x-auto">
              docs/registry/data/parameters.yaml{"\n"}
              docs/registry/data/rules.yaml{"\n"}
              docs/registry/data/entities.yaml{"\n"}
              docs/registry/data/flows.yaml{"\n"}
              docs/registry/data/invariants.yaml{"\n"}
              docs/registry/data/evidence.yaml
            </div>
            <p className="text-sm text-[var(--nc-dark-60)] mt-4">
              Use the registry tooling and tests to keep code behavior, accounting logic, and
              evidence links synchronized.
            </p>
          </Section>
        </div>
      </div>
    </div>
  );
}

function Anchor({ href, children }: { href: string; children: React.ReactNode }) {
  return (
    <a
      href={href}
      className="text-[var(--nc-dark-70)] hover:text-[var(--nc-blue)] transition rounded-md px-2 py-1 hover:bg-[var(--nc-smoke)]"
    >
      {children}
    </a>
  );
}

function Section({
  id,
  title,
  icon,
  children,
}: {
  id: string;
  title: string;
  icon: React.ReactNode;
  children: React.ReactNode;
}) {
  return (
    <section id={id} className="scroll-mt-24">
      <h2 className="text-2xl font-bold mb-4 flex items-center gap-2">
        <span className="text-[var(--nc-blue)]">{icon}</span>
        {title}
      </h2>
      {children}
    </section>
  );
}

function InfoCard({ title, children }: { title: string; children: React.ReactNode }) {
  return (
    <div className="bg-white rounded-xl border border-[var(--color-border)] p-4">
      <h3 className="font-semibold mb-2">{title}</h3>
      <p className="text-sm text-[var(--nc-dark-70)]">{children}</p>
    </div>
  );
}

function ScenarioCard({
  title,
  hypothesis,
  metrics,
}: {
  title: string;
  hypothesis: string;
  metrics: string;
}) {
  return (
    <div className="bg-white rounded-xl border border-[var(--color-border)] p-4">
      <h3 className="font-semibold mb-2">{title}</h3>
      <p className="text-sm text-[var(--nc-dark-70)] mb-2">
        <span className="font-medium text-[var(--nc-dark)]">Hypothesis:</span> {hypothesis}
      </p>
      <p className="text-sm text-[var(--nc-dark-70)]">
        <span className="font-medium text-[var(--nc-dark)]">Primary metrics:</span> {metrics}
      </p>
    </div>
  );
}
