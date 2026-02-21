import Link from "next/link";
import { ArrowRight, Beaker, FileText, GitBranch, SlidersHorizontal } from "lucide-react";

export default function Home() {
  return (
    <div className="min-h-screen bg-[var(--nc-cream)]">
      <section className="bg-[var(--nc-dark)] text-white py-20">
        <div className="max-w-6xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="inline-flex items-center gap-2 px-4 py-1.5 rounded-full text-sm font-medium mb-6 bg-white/10 border border-white/20">
            <Beaker className="w-4 h-4" />
            <span>Open Economic Simulator</span>
          </div>
          <h1 className="heading-display text-4xl md:text-6xl leading-tight mb-6 max-w-4xl">
            Test policy scenarios in an agent-based macro model
          </h1>
          <p className="text-xl text-gray-300 max-w-3xl mb-8">
            Run the simulator, adjust parameters, and compare outcomes across labor, output,
            inflation, finance, and public balance sheets.
          </p>
          <div className="flex flex-wrap gap-4">
            <Link href="/simulate" className="btn btn-primary inline-flex items-center gap-2">
              Run Simulator
              <ArrowRight className="w-4 h-4" />
            </Link>
            <Link
              href="/methodology"
              className="btn btn-outline border-white text-white hover:bg-white hover:text-[var(--nc-dark)] inline-flex items-center gap-2"
            >
              Methodology
              <FileText className="w-4 h-4" />
            </Link>
          </div>
        </div>
      </section>

      <section className="py-14">
        <div className="max-w-6xl mx-auto px-4 sm:px-6 lg:px-8">
          <h2 className="text-3xl font-bold mb-6 text-[var(--nc-dark)]">What this site is for</h2>
          <div className="grid md:grid-cols-3 gap-5">
            <Card
              icon={<Beaker className="w-5 h-5" />}
              title="Run scenarios"
              description="Execute baseline and policy variants with consistent seeds and run horizons."
            />
            <Card
              icon={<SlidersHorizontal className="w-5 h-5" />}
              title="Tune assumptions"
              description="Adjust household/firm scale and runtime parameters to test mechanism sensitivity."
            />
            <Card
              icon={<GitBranch className="w-5 h-5" />}
              title="Compare outcomes"
              description="Evaluate scenario paths across unemployment, GDP, inflation, debt, and firm dynamics."
            />
          </div>
        </div>
      </section>

      <section className="pb-16">
        <div className="max-w-6xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="bg-white border border-[var(--color-border)] rounded-2xl p-6 md:p-8">
            <h2 className="text-2xl md:text-3xl font-bold text-[var(--nc-dark)] mb-4">
              Scenario families we want to test
            </h2>
            <p className="text-[var(--nc-dark-70)] mb-6">
              The simulator is designed for comparative policy testing, not one-off narrative runs.
              Typical experiment sets include:
            </p>
            <div className="grid md:grid-cols-2 gap-4 text-sm">
              <ScenarioItem
                title="Baseline reference"
                text="Current default policy configuration used as a comparison anchor."
              />
              <ScenarioItem
                title="Stabilizer intensity"
                text="Weaker or stronger automatic stabilizers under equivalent shocks."
              />
              <ScenarioItem
                title="Transfer policy mix"
                text="Different transfer compositions and targeting strategies."
              />
              <ScenarioItem
                title="Ownership/revenue design"
                text="Alternative public revenue channels and distribution architectures."
              />
            </div>
            <div className="mt-6 flex flex-wrap gap-3">
              <Link href="/simulate" className="btn btn-secondary inline-flex items-center gap-2">
                Open simulator
              </Link>
              <Link href="/methodology" className="btn btn-secondary inline-flex items-center gap-2">
                Read methodology
              </Link>
            </div>
          </div>
        </div>
      </section>
    </div>
  );
}

function Card({
  icon,
  title,
  description,
}: {
  icon: React.ReactNode;
  title: string;
  description: string;
}) {
  return (
    <div className="bg-white border border-[var(--color-border)] rounded-xl p-5">
      <div className="w-9 h-9 rounded-lg bg-[var(--nc-smoke)] text-[var(--nc-blue)] flex items-center justify-center mb-3">
        {icon}
      </div>
      <h3 className="font-semibold mb-2">{title}</h3>
      <p className="text-sm text-[var(--nc-dark-70)]">{description}</p>
    </div>
  );
}

function ScenarioItem({ title, text }: { title: string; text: string }) {
  return (
    <div className="rounded-lg border border-[var(--color-border)] bg-[var(--nc-smoke)] p-4">
      <p className="font-medium text-[var(--nc-dark)] mb-1">{title}</p>
      <p className="text-[var(--nc-dark-70)]">{text}</p>
    </div>
  );
}
