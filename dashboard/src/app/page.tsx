import Link from "next/link";
import {
  ArrowRight,
  Users,
  Factory,
  Landmark,
  Github,
  MessageCircle,
  Lightbulb,
  Search,
  Construction,
} from "lucide-react";

export default function Home() {
  return (
    <div className="min-h-screen bg-[var(--nc-cream)]">
      {/* Hero */}
      <section className="bg-[var(--nc-dark)] text-white py-20">
        <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="inline-flex items-center gap-2 px-4 py-1.5 rounded-full text-sm font-medium mb-6 bg-amber-500/20 border border-amber-500/30 text-amber-300">
            <Construction className="w-4 h-4" />
            <span>Work in Progress — Help Us Build This</span>
          </div>
          <h1 className="heading-display text-4xl md:text-6xl leading-tight mb-6 max-w-4xl">
            What should nations do when AI can replace most jobs?
          </h1>
          <p className="text-xl text-gray-300 max-w-3xl mb-4">
            We&apos;re building a simulation to show how different policy responses might play out.
          </p>
          <p className="text-lg text-gray-400 max-w-3xl mb-8">
            BigSim is an open-source agent-based economic simulator. It models interactions of
            millions of households, firms, banks, and government institutions using behavior
            grounded in observed real-world dynamics rather than frictionless textbook assumptions.
            It can be used to test policy responses to AI job displacement and other shocks.
          </p>
          <div className="flex flex-wrap gap-4">
            <Link
              href="/methodology"
              className="btn btn-primary inline-flex items-center gap-2"
            >
              How It Works
              <ArrowRight className="w-4 h-4" />
            </Link>
            <Link
              href="/registry"
              className="btn btn-outline border-white text-white hover:bg-white hover:text-[var(--nc-dark)] inline-flex items-center gap-2"
            >
              Explore the Registry
              <ArrowRight className="w-4 h-4" />
            </Link>
          </div>
        </div>
      </section>

      {/* Why This Matters */}
      <section className="py-16">
        <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8">
          <h2 className="text-3xl font-bold mb-4 text-[var(--nc-dark)]">Why we&apos;re building this</h2>
          <div className="prose prose-lg max-w-none text-[var(--nc-dark-70)] space-y-4">
            <p>
              Simulations don&apos;t predict the future. They help policymakers, leaders, and social
              movements understand their options better.
            </p>
            <p>
              Provide full salary replacement for all laid-off workers? Tax companies to raise that
              revenue? Can that actually work under capitalism? How would other options work, such
              as a public ownership model? Get a rich picture of how these choices might actually
              work in the real world.
            </p>
            <p>
              We&apos;re simulating the economy with over 400 parameters and 16 interacting entity
              types so we can move beyond slogans to plans grounded in how the economy actually
              behaves — including frictions, stickiness, institutional quirks, and feedback loops
              that standard models often smooth away.
            </p>
          </div>
        </div>
      </section>

      {/* How It Works (brief) */}
      <section className="py-16 bg-white border-y border-[var(--color-border)]">
        <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8">
          <h2 className="text-3xl font-bold mb-8 text-[var(--nc-dark)]">How it works</h2>
          <div className="grid md:grid-cols-3 gap-6">
            <Card
              icon={<Users className="w-5 h-5" />}
              title="Choose your assumptions"
              description="Set up scenarios about what could happen — and how government, corporations, and social movements could respond."
            />
            <Card
              icon={<Factory className="w-5 h-5" />}
              title="Test policy responses"
              description="Try out different interventions and see how they affect the entire economy — employment, wages, housing, debt, and more."
            />
            <Card
              icon={<Landmark className="w-5 h-5" />}
              title="Explore the results"
              description="See how scenarios play out in simulation to better understand possible limitations and opportunities in our future."
            />
          </div>
          <p className="text-[var(--nc-dark-70)] mt-6 text-sm">
            Unlike many macro policy models that rely on representative-agent structures for tractability,
            BigSim tracks every individual. Macro outcomes — unemployment, GDP, inflation, inequality — emerge
            from millions of micro decisions under real-world constraints. Key institutional behavior (including
            central-bank reaction regimes) is configurable, so you can compare historical dynamics with
            counterfactual policy paths.
          </p>
          <div className="mt-6">
            <Link href="/registry" className="text-[var(--nc-blue)] hover:underline inline-flex items-center gap-1 text-sm font-medium">
              Browse the registry <ArrowRight className="w-3.5 h-3.5" />
            </Link>
          </div>
        </div>
      </section>

      {/* Where We Are */}
      <section className="py-16">
        <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8">
          <h2 className="text-3xl font-bold mb-4 text-[var(--nc-dark)]">Where we are now</h2>
          <p className="text-[var(--nc-dark-70)] mb-8 max-w-3xl">
            BigSim is in active development. Here&apos;s what exists and what we&apos;re working on:
          </p>
          <div className="grid md:grid-cols-2 gap-4">
            <StatusItem status="done" text="16 entity types — households, firms, banks, government, markets, and more with real BLS/Census/FDIC data" />
            <StatusItem status="done" text="420+ parameters documented with sources, ranges, and audit status" />
            <StatusItem status="done" text="59 economic flows mapped between entities" />
            <StatusItem status="done" text="52 rules defining agent behavior across 10 simulation phases" />
            <StatusItem status="done" text="89 historical regime events (1986–2024) for calibration" />
            <StatusItem status="done" text="12 counterfactual and AI displacement scenarios" />
            <StatusItem status="done" text="Julia simulation engine — agent-based, monthly time steps" />
            <StatusItem status="wip" text="Declarative rule system — define model behavior in YAML, not code" />
            <StatusItem status="planned" text="Interactive simulator — download and run scenarios on your own hardware" />
          </div>
        </div>
      </section>

      {/* How to Help */}
      <section className="py-16 bg-white border-y border-[var(--color-border)]">
        <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8">
          <h2 className="text-3xl font-bold mb-4 text-[var(--nc-dark)]">How you can help</h2>
          <p className="text-[var(--nc-dark-70)] mb-8 max-w-3xl">
            The hardest part of building an economic simulator isn&apos;t the code — it&apos;s getting the
            parameters and behavioral rules right. We document assumptions with sources so collaborators can
            audit, challenge, and improve them. We need contributors who will hunt inaccurate representations
            of behaviors, flows, policies, and other aspects of the model.
          </p>
          <div className="grid md:grid-cols-3 gap-6">
            <HelpCard
              icon={<Search className="w-5 h-5" />}
              title="Review parameters"
              description="Browse the registry and check if our assumptions match reality. Flag anything that looks wrong."
              link="/registry?type=parameter"
              linkText="Browse Parameters"
            />
            <HelpCard
              icon={<Lightbulb className="w-5 h-5" />}
              title="Suggest improvements"
              description="Missing an entity type? Think a flow is wrong? Have better data sources? Open an issue or join the discussion."
              link="https://github.com/New-Consensus/bigsim/issues"
              linkText="GitHub Issues"
              external
            />
            <HelpCard
              icon={<MessageCircle className="w-5 h-5" />}
              title="Join the community"
              description="Talk with us on Discord. Ask questions, share ideas, or just follow along as we build."
              link="https://discord.gg/rfQJKsy3"
              linkText="Join Discord"
              external
            />
          </div>
        </div>
      </section>

      {/* Built by */}
      <section className="py-16">
        <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8 text-center">
          <p className="text-[var(--nc-dark-70)] mb-4">
            BigSim is a project of{" "}
            <a href="https://newconsensus.com" target="_blank" rel="noopener noreferrer" className="text-[var(--nc-blue)] hover:underline font-medium">
              New Consensus
            </a>
            , part of the{" "}
            <a href="https://newconsensus.com/mfa" target="_blank" rel="noopener noreferrer" className="text-[var(--nc-blue)] hover:underline font-medium">
              Mission for America
            </a>
            .
          </p>
          <div className="flex justify-center gap-4 mt-6">
            <a
              href="https://github.com/New-Consensus/bigsim"
              target="_blank"
              rel="noopener noreferrer"
              className="btn btn-secondary inline-flex items-center gap-2"
            >
              <Github className="w-4 h-4" />
              View on GitHub
            </a>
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
    <div className="bg-[var(--nc-cream)] border border-[var(--color-border)] rounded-xl p-5">
      <div className="w-9 h-9 rounded-lg bg-white text-[var(--nc-blue)] flex items-center justify-center mb-3 border border-[var(--color-border)]">
        {icon}
      </div>
      <h3 className="font-semibold mb-2">{title}</h3>
      <p className="text-sm text-[var(--nc-dark-70)]">{description}</p>
    </div>
  );
}

function StatusItem({ status, text }: { status: "done" | "wip" | "planned"; text: string }) {
  const icons = {
    done: "✅",
    wip: "🔨",
    planned: "📋",
  };
  const colors = {
    done: "bg-green-50 border-green-200",
    wip: "bg-amber-50 border-amber-200",
    planned: "bg-gray-50 border-gray-200",
  };
  return (
    <div className={`rounded-lg border p-4 ${colors[status]}`}>
      <div className="flex items-start gap-3">
        <span className="text-lg">{icons[status]}</span>
        <p className="text-sm text-[var(--nc-dark)]">{text}</p>
      </div>
    </div>
  );
}

function HelpCard({
  icon,
  title,
  description,
  link,
  linkText,
  external,
}: {
  icon: React.ReactNode;
  title: string;
  description: string;
  link: string;
  linkText: string;
  external?: boolean;
}) {
  const LinkComponent = external ? "a" : Link;
  const extraProps = external ? { target: "_blank", rel: "noopener noreferrer" } : {};

  return (
    <div className="bg-[var(--nc-cream)] border border-[var(--color-border)] rounded-xl p-5 flex flex-col">
      <div className="w-9 h-9 rounded-lg bg-white text-[var(--nc-blue)] flex items-center justify-center mb-3 border border-[var(--color-border)]">
        {icon}
      </div>
      <h3 className="font-semibold mb-2">{title}</h3>
      <p className="text-sm text-[var(--nc-dark-70)] mb-4 flex-1">{description}</p>
      <LinkComponent href={link} {...extraProps} className="text-[var(--nc-blue)] hover:underline text-sm font-medium inline-flex items-center gap-1">
        {linkText} <ArrowRight className="w-3.5 h-3.5" />
      </LinkComponent>
    </div>
  );
}
